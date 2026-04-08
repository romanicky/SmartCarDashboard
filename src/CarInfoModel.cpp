#include "CarInfoModel.h"
#include <QDebug>
#include <QtMath>

CarInfoModel::CarInfoModel(QObject *parent)
    : QObject(parent), m_capacityTimer(new QTimer(this))
{
    connect(m_capacityTimer, &QTimer::timeout, this, &CarInfoModel::updateCapacity);
    m_capacityTimer->start(500); // Update every 500ms
}

QString CarInfoModel::vehicleName() const { return m_vehicleName; }
void CarInfoModel::setVehicleName(const QString &name)
{
    if (m_vehicleName == name)
        return;
    m_vehicleName = name;
    emit vehicleNameChanged();
}

int CarInfoModel::speed() const { return m_speed; }
void CarInfoModel::setSpeed(int s)
{
    if (m_speed == s)
        return;
    m_speed = s;
    emit speedChanged();
}

int CarInfoModel::range() const { return m_range; }
void CarInfoModel::setRange(int r)
{
    if (m_range == r)
        return;
    m_range = r;
    emit rangeChanged();
}

double CarInfoModel::average() const { return m_average; }
void CarInfoModel::setAverage(double a)
{
    if (qFuzzyCompare(m_average + 1.0, a + 1.0))
        return;
    m_average = a;
    emit averageChanged();
}

double CarInfoModel::capacity() const { return m_capacity; }
void CarInfoModel::setCapacity(double c)
{
    if (qFuzzyCompare(m_capacity + 1.0, c + 1.0))
        return;
    m_capacity = c;
    emit capacityChanged();
}

QString CarInfoModel::imageSource() const { return m_imageSource; }
void CarInfoModel::setImageSource(const QString &src)
{
    if (m_imageSource == src)
        return;
    m_imageSource = src;
    emit imageSourceChanged();
}

QString CarInfoModel::gear() const { return m_gear; }
void CarInfoModel::setGear(const QString &g)
{
    if (m_gear == g)
        return;
    m_gear = g;
    emit gearChanged();
}

bool CarInfoModel::headlightsOn() const { return m_headlightsOn; }
void CarInfoModel::setHeadlightsOn(bool on)
{
    if (m_headlightsOn == on)
        return;
    m_headlightsOn = on;
    emit headlightsOnChanged();
}

bool CarInfoModel::leftSignal() const { return m_leftSignal; }
void CarInfoModel::setLeftSignal(bool on)
{
    if (m_leftSignal == on)
        return;
    m_leftSignal = on;
    emit leftSignalChanged();
}

bool CarInfoModel::rightSignal() const { return m_rightSignal; }
void CarInfoModel::setRightSignal(bool on)
{
    if (m_rightSignal == on)
        return;
    m_rightSignal = on;
    emit rightSignalChanged();
}

bool CarInfoModel::isCharging() const { return m_isCharging; }
void CarInfoModel::setIsCharging(bool on)
{
    if (m_isCharging == on)
        return;
    m_isCharging = on;
    emit isChargingChanged();
}

void CarInfoModel::updateCapacity()
{
    double newCapacity = m_capacity;

    if (m_isCharging)
    {
        // Charging: increase by 1.0% per 500ms (roughly 12% per minute - 2x faster)
        newCapacity += 1.0;
        qDebug() << "Charging: capacity" << m_capacity << "->" << newCapacity;
    }
    else if (m_speed > 0)
    {
        // Driving: decrease based on speed
        // At 200 km/h, consume capacity at reasonable rate
        // Decreasing ~0.6% per 500ms at max speed (2x faster)
        newCapacity -= (m_speed / 200.0) * 0.6;
        qDebug() << "Driving (speed=" << m_speed << "): capacity" << m_capacity << "->" << newCapacity;
    }

    // Clamp capacity between 0 and 100
    if (newCapacity < 0.0)
        newCapacity = 0.0;
    if (newCapacity > 100.0)
        newCapacity = 100.0;

    // Round to 2 decimal places
    newCapacity = qRound(newCapacity * 100.0) / 100.0;

    if (!qFuzzyCompare(m_capacity + 1.0, newCapacity + 1.0))
    {
        m_capacity = newCapacity;
        emit capacityChanged();
    }
}
