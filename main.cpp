#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QQmlContext>
#include <QCommandLineParser>
#include "src/CarInfoModel.h"
#include "src/CarDataReceiver.h"
#include "musicplayer.h"
#include "mapcard.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    qmlRegisterType<MusicPlayer>("MusicPlayerlib", 1, 0, "MusicPlayer");
    qmlRegisterType<MapController>("MapControllerlib", 1, 0, "MapController");

    QQuickStyle::setStyle("Basic");
    QQmlApplicationEngine engine;

    auto *carInfo = new CarInfoModel(&app);
    carInfo->setVehicleName("Vinfast");
    carInfo->setSpeed(0);
    carInfo->setRange(204);
    carInfo->setAverage(128.0);
    carInfo->setCapacity(100.0);
    carInfo->setImageSource("qrc:/qt/qml/SmartCarDashboard/asset/images/car_left.png");
    engine.rootContext()->setContextProperty("CarInfo", carInfo);

    // Connect to car simulator or Arduino via serial port
    auto *dataReceiver = new CarDataReceiver(carInfo, &app);

    QCommandLineParser parser;
    parser.setApplicationDescription("SmartCarDashboard with Arduino serial input");
    parser.addHelpOption();
    parser.addOption({{"s", "serial"}, "Serial port device name", "port"});
    parser.addOption({{"b", "baud"}, "Serial baud rate", "baud", "9600"});
    parser.addOption({{"t", "tcp"}, "Simulator host:port", "host:port", "127.0.0.1:12346"});
    parser.process(app);

    const QString serialPort = parser.value("serial");
    if (!serialPort.isEmpty())
    {
        const int baudRate = parser.value("baud").toInt();
        dataReceiver->connectToArduino(serialPort, baudRate);
    }
    else
    {
        const QString hostPort = parser.value("tcp");
        const QStringList parts = hostPort.split(':');
        const QString host = parts.value(0, "127.0.0.1");
        const quint16 port = parts.value(1).toUShort();
        dataReceiver->connectToSimulator(host, port);
    }

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []()
        { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);
    engine.loadFromModule("SmartCarDashboard", "Main");
    engine.addImportPath("qrc:/qml");

    return app.exec();
}
