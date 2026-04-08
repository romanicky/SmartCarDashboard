#include "CarDataReceiver.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QDebug>
#include <fcntl.h>
#include <unistd.h>
#include <termios.h>
#include <errno.h>
#include <string.h>

static speed_t baudRateToSpeed(int baudRate)
{
    switch (baudRate)
    {
    case 4800:
        return B4800;
    case 9600:
        return B9600;
    case 19200:
        return B19200;
    case 38400:
        return B38400;
    case 57600:
        return B57600;
    case 115200:
        return B115200;
    default:
        return B9600;
    }
}

CarDataReceiver::CarDataReceiver(CarInfoModel *model, QObject *parent)
    : QObject(parent), m_socket(new QTcpSocket(this)), m_serialFd(-1), m_serialNotifier(nullptr), m_carModel(model)
{
    connect(m_socket, &QTcpSocket::connected, this, &CarDataReceiver::onConnected);
    connect(m_socket, &QTcpSocket::disconnected, this, &CarDataReceiver::onDisconnected);
    connect(m_socket, &QTcpSocket::readyRead, this, &CarDataReceiver::onReadyRead);
    connect(m_socket, &QTcpSocket::errorOccurred, this, &CarDataReceiver::onError);
}

void CarDataReceiver::connectToSimulator(const QString &host, quint16 port)
{
    qDebug() << "Connecting to simulator at" << host << ":" << port;
    m_socket->connectToHost(host, port);
}

void CarDataReceiver::connectToArduino(const QString &portName, int baudRate)
{
    qDebug() << "Connecting to Arduino on" << portName << "@" << baudRate;

    if (m_serialNotifier)
    {
        m_serialNotifier->setEnabled(false);
        delete m_serialNotifier;
        m_serialNotifier = nullptr;
    }
    if (m_serialFd >= 0)
    {
        close(m_serialFd);
        m_serialFd = -1;
    }

    m_serialFd = open(portName.toLocal8Bit().constData(), O_RDONLY | O_NOCTTY | O_NONBLOCK);
    if (m_serialFd < 0)
    {
        qDebug() << "Failed to open serial port" << portName << ":" << strerror(errno);
        return;
    }

    termios options;
    if (tcgetattr(m_serialFd, &options) != 0)
    {
        qDebug() << "tcgetattr failed:" << strerror(errno);
        close(m_serialFd);
        m_serialFd = -1;
        return;
    }

    cfmakeraw(&options);
    speed_t speed = baudRateToSpeed(baudRate);
    cfsetispeed(&options, speed);
    cfsetospeed(&options, speed);

    options.c_cflag |= (CLOCAL | CREAD);
    options.c_cflag &= ~PARENB;
    options.c_cflag &= ~CSTOPB;
    options.c_cflag &= ~CSIZE;
    options.c_cflag |= CS8;
    options.c_iflag &= ~(IXON | IXOFF | IXANY | ICRNL | INLCR | IGNCR);
    options.c_lflag &= ~(ICANON | ECHO | ECHOE | ISIG);
    options.c_oflag &= ~OPOST;

    if (tcsetattr(m_serialFd, TCSANOW, &options) != 0)
    {
        qDebug() << "tcsetattr failed:" << strerror(errno);
        close(m_serialFd);
        m_serialFd = -1;
        return;
    }

    m_serialNotifier = new QSocketNotifier(m_serialFd, QSocketNotifier::Read, this);
    connect(m_serialNotifier, &QSocketNotifier::activated, this, &CarDataReceiver::onSerialReadyRead);

    qDebug() << "Opened Arduino serial port" << portName << "with baud" << baudRate;
}

void CarDataReceiver::onConnected()
{
    qDebug() << "Connected to car simulator!";
}

void CarDataReceiver::onDisconnected()
{
    qDebug() << "Disconnected from car simulator";
}

void CarDataReceiver::onReadyRead()
{
    if (sender() == m_socket)
        m_buffer.append(m_socket->readAll());
    else
        return;

    // Process complete lines (JSON messages end with \n)
    while (m_buffer.contains('\n'))
    {
        int newlineIndex = m_buffer.indexOf('\n');
        QByteArray line = m_buffer.left(newlineIndex);
        m_buffer.remove(0, newlineIndex + 1);

        // Parse JSON
        QJsonDocument doc = QJsonDocument::fromJson(line);
        if (!doc.isNull() && doc.isObject())
        {
            QJsonObject obj = doc.object();

            // Update model with received data
            if (obj.contains("speed"))
            {
                m_carModel->setSpeed(obj["speed"].toInt());
                qDebug() << "Speed:" << obj["speed"].toInt();
            }
            if (obj.contains("leftSignal"))
            {
                m_carModel->setLeftSignal(obj["leftSignal"].toBool());
                qDebug() << "Left signal:" << obj["leftSignal"].toBool();
            }
            if (obj.contains("rightSignal"))
            {
                m_carModel->setRightSignal(obj["rightSignal"].toBool());
                qDebug() << "Right signal:" << obj["rightSignal"].toBool();
            }
            if (obj.contains("gear"))
            {
                m_carModel->setGear(obj["gear"].toString());
                qDebug() << "Gear:" << obj["gear"].toString();
            }
            if (obj.contains("headlightsOn"))
            {
                m_carModel->setHeadlightsOn(obj["headlightsOn"].toBool());
                qDebug() << "Headlights On:" << obj["headlightsOn"].toBool();
            }
            if (obj.contains("isCharging"))
            {
                m_carModel->setIsCharging(obj["isCharging"].toBool());
                qDebug() << "Is Charging:" << obj["isCharging"].toBool();
            }
        }
    }
}

void CarDataReceiver::onSerialReadyRead()
{
    if (m_serialFd < 0)
        return;

    char buffer[1024];
    ssize_t bytesRead = ::read(m_serialFd, buffer, sizeof(buffer));
    if (bytesRead > 0)
        m_buffer.append(buffer, static_cast<int>(bytesRead));

    // Process complete lines (JSON messages end with \n)
    while (m_buffer.contains('\n'))
    {
        int newlineIndex = m_buffer.indexOf('\n');
        QByteArray line = m_buffer.left(newlineIndex);
        m_buffer.remove(0, newlineIndex + 1);

        qDebug() << "Serial RX:" << line;

        // Parse JSON
        QJsonDocument doc = QJsonDocument::fromJson(line);
        if (!doc.isNull() && doc.isObject())
        {
            QJsonObject obj = doc.object();

            if (obj.contains("speed"))
            {
                m_carModel->setSpeed(obj["speed"].toInt());
                qDebug() << "Speed:" << obj["speed"].toInt();
            }
            if (obj.contains("leftSignal"))
            {
                m_carModel->setLeftSignal(obj["leftSignal"].toBool());
                qDebug() << "Left signal:" << obj["leftSignal"].toBool();
            }
            if (obj.contains("rightSignal"))
            {
                m_carModel->setRightSignal(obj["rightSignal"].toBool());
                qDebug() << "Right signal:" << obj["rightSignal"].toBool();
            }
            if (obj.contains("gear"))
            {
                m_carModel->setGear(obj["gear"].toString());
                qDebug() << "Gear:" << obj["gear"].toString();
            }
            if (obj.contains("headlightsOn"))
            {
                m_carModel->setHeadlightsOn(obj["headlightsOn"].toBool());
                qDebug() << "Headlights On:" << obj["headlightsOn"].toBool();
            }
            if (obj.contains("isCharging"))
            {
                m_carModel->setIsCharging(obj["isCharging"].toBool());
                qDebug() << "Is Charging:" << obj["isCharging"].toBool();
            }
        }
    }
}

void CarDataReceiver::onError(QAbstractSocket::SocketError error)
{
    Q_UNUSED(error)
    qDebug() << "Socket error:" << m_socket->errorString();
}
