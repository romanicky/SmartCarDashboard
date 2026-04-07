#ifndef MAPCARD_H
#define MAPCARD_H

#include <QObject>
#include <QGeoCoordinate>
#include <QDebug>

    // Đổi tên class thành MapController để không nhầm với MapCard.qml
    class MapController : public QObject
{
    Q_OBJECT

    // Ví dụ khai báo một biến distance để QML có thể đọc được
    Q_PROPERTY(double distance READ distance NOTIFY distanceChanged)

public:
    explicit MapController(QObject *parent = nullptr);
    ~MapController() override = default;

    // Các hàm tính toán mà QML có thể gọi
    Q_INVOKABLE double calculateDistance(double lat1, double lon1, double lat2, double lon2);
    Q_INVOKABLE void processRouteData(); // Hàm ví dụ

    // Getter cho Property
    double distance() const;

signals:
    // Tín hiệu báo cho QML biết dữ liệu thay đổi
    void distanceChanged();
    void routeCalculated();

private:
    double m_distance = 0.0;
};

#endif // MAPCARD_H
