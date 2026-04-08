#ifndef CARDATARECEIVER_H
#define CARDATARECEIVER_H

#include <QObject>
#include <QTcpSocket>
#include <QSocketNotifier>
#include "CarInfoModel.h"

class CarDataReceiver : public QObject
{
    Q_OBJECT

public:
    explicit CarDataReceiver(CarInfoModel *model, QObject *parent = nullptr);
    void connectToSimulator(const QString &host = "127.0.0.1", quint16 port = 12346);
    void connectToArduino(const QString &portName, int baudRate = 9600);

private slots:
    void onConnected();
    void onDisconnected();
    void onReadyRead();
    void onSerialReadyRead();
    void onError(QAbstractSocket::SocketError error);

private:
    QTcpSocket *m_socket;
    int m_serialFd;
    QSocketNotifier *m_serialNotifier;
    CarInfoModel *m_carModel;
    QByteArray m_buffer;
};

#endif // CARDATARECEIVER_H
