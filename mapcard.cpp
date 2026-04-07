#include "mapcard.h"

MapController::MapController(QObject *parent) : QObject(parent)
{
    // Khởi tạo các giá trị ngầm nếu cần
}

double MapController::calculateDistance(double lat1, double lon1, double lat2, double lon2)
{
    QGeoCoordinate coord1(lat1, lon1);
    QGeoCoordinate coord2(lat2, lon2);

    m_distance = coord1.distanceTo(coord2) / 1000.0; // Đổi ra km

    qDebug() << "Distance calculated in C++:" << m_distance << "km";

    // Phát tín hiệu báo cho QML biết khoảng cách đã được cập nhật
    emit distanceChanged();

    return m_distance;
}

void MapController::processRouteData()
{
    // Xử lý dữ liệu bản đồ phức tạp ở đây
    qDebug() << "Processing route data in C++ backend...";
}

double MapController::distance() const
{
    return m_distance;
}
