import QtQuick 2.15
import QtQuick.Layouts 1.15
import QtQuick.Controls 2.15
import QtLocation
import QtPositioning
import MapControllerlib 1.0
import "../themes"

Rectangle {
    id: mapCard
    color: Theme.colors.card
    border.color: Theme.colors.cardBorder
    border.width: 1
    radius: 15
    clip: true
    focus: true
    Component.onCompleted: {
        mapCard.forceActiveFocus();
        requestRoute();
    }
    // Map properties - Các thuộc tính cấu hình bản đồ
    property double latitude_1: 10.8231         // Hồ Chí Mình
    property double longitude_1: 106.6297
    property double latitude_2: 21.0285         //Hà Nội
    property double longitude_2: 105.8542
    property int zoomLevel: 18
    property string mapPluginName: "osm"   // use OSM plugin to avoid HERE dependency
    property bool useGPS: true // Flag để bật/tắt GPS nếu cần
    property var routePath: []  //Mảng chứa toạ độ đường đi
    property int currentPathIndex: 0
    property double currentSegmentDistance: 0.0 //Khoảng cách đã đi dược trong đoạn đường hiện tại
    property double carSpeedKmh: CarInfo.speed // tốc độ xe di chuyển (km/h) - liên kết với tốc độ thực tế
    property var carCoordinate: QtPositioning.coordinate(latitude_1, longitude_1)
    property double rerouteThreshold: 50.0 // Quá 50m tính lại đường
    property double carHeading: 0 //Hướng mũi xe

    //Điều khiển thủ công xe di chuyển khi bấm tạm dừng
    Keys.onPressed: event => {
        if (moveTimer.running)
            return; // Run when stop

        var manualSpeedStep = 10.0;
        if (event.key === Qt.Key_Up) {
            mapCard.moveManual(manualSpeedStep, 0);
            event.accepted = true;
        } else if (event.key === Qt.Key_Down) {
            mapCard.moveManual(-manualSpeedStep, 0);
            event.accepted = true;
        } else if (event.key === Qt.Key_Left) {
            mapCard.moveManual(0, -15);
            event.accepted = true;
        } else if (event.key === Qt.Key_Right) {
            mapCard.moveManual(0, 15);
            event.accepted = true;
        }
    }
    // Hàm di chuyển xe theo tọa độ và góc xoay thủ công
    function moveManual(distanceMeters, angleOffset) {
        carHeading = (carHeading + angleOffset + 360) % 360;
        carCoordinate = carCoordinate.atDistanceAndAzimuth(distanceMeters, carHeading);
        map.center = carCoordinate;
    }
    // Thành phần lấy dữ liệu GPS thực tế từ thiết bị
    PositionSource {
        id: src
        updateInterval: 1000 // Cập nhật mỗi 1 giây
        active: true         // Bật định vị ngay khi mở app

        onPositionChanged: {
            // Khi GPS có tọa độ mới, cập nhật ngay vào carCoordinate
            var coord = src.position.coordinate;
            if (coord.isValid) {
                console.log("GPS updated: " + coord.latitude + ", " + coord.longitude);
                carCoordinate = coord;
            }
        }
    }
    // Đối tượng điều khiển bản đồ kết nối với backend C++
    MapController {
        id: mapController

        onDistanceChanged: {
            console.log("Khoảng cách mới được C++ cập nhật là: " + mapController.distance + " km");
        }
    }
    // Nút bấm ví dụ để tính khoảng cách thông qua C++
    Button {
        text: "Tính khoảng cách "
        onClicked: {
            var d = mapController.calculateDistance(latitude_1, longitude_1, latitude_2, longitude_2);
            console.log("Kết quả trả về liên: " + d);
        }
    }
    // Cấu hình các tiêu chí tìm đường (theo xe hơi, nhanh nhất)
    RouteQuery {
        id: routeQuery
        travelModes: RouteQuery.CarTravel
        routeOptimizations: RouteQuery.FastestRoute
    }
    // Model quản lý dữ liệu đường đi sau khi tìm kiếm
    RouteModel {
        id: routeModel
        plugin: mapPlugin
        query: routeQuery
        onStatusChanged: {
            if (status === RouteModel.Ready) {
                console.log("Đã tìm thấy đường đi");
                if (count > 0) {
                    routePath = get(0).path;
                    currentPathIndex = 0;
                    currentSegmentDistance = 0;
                    moveTimer.start();
                }
            } else if (status === RouteModel.Error) {
                console.log("Lỗi tìm đường: " + errorString);
            }
        }
    }

    Plugin {
        id: mapPlugin
        name: mapCard.mapPluginName
        PluginParameter {
            name: "osm.mapping.providersvisible"
            value: false
        }
        PluginParameter {
            name: "osm.useragent"
            value: "MyQMLMapAPP"
        }

        PluginParameter {
            name: "osm.mapping.custom.host"
            value: "https://tile.thunderforest.com/cycle/%z/%x/%y.png?apikey=e76c09457f834eada374e0a91306295f"
        }
    }

    Map {
        id: map
        anchors.fill: parent
        plugin: mapPlugin
        center: carCoordinate
        zoomLevel: mapCard.zoomLevel
        bearing: mapCard.carHeading
        copyrightsVisible: false
        activeMapType: supportedMapTypes[supportedMapTypes.length - 1]

        // Xử lý cử chỉ phóng to/thu nhỏ bằng hai ngón tay
        PinchHandler {
            target: null
            onActiveChanged: if (active)
                map.zoomLevel = Math.max(map.minimumZoomLevel, Math.min(map.maximumZoomLevel, map.zoomLevel + centroid.scale - 1))
        }
        // Xử lý cử chỉ kéo/di chuyển bản đồ
        DragHandler {
            target: null
            onTranslationChanged: map.pan(-translation.x, -translation.y)
        }
        // Hiển thị đường đi (màu xanh) lên bản đồ
        MapItemView {
            model: routeModel
            delegate: MapRoute {
                route: routeData
                line.color: "blue"
                line.width: 6
                smooth: true
            }
        }
        // Biểu tượng chiếc xe (Marker)
        MapQuickItem {
            id: carMarker
            coordinate: mapCard.carCoordinate
            anchorPoint.x: sourceItem.width / 2
            anchorPoint.y: sourceItem.height / 2
            z: 10
            sourceItem: Rectangle {
                width: 20
                height: 29
                color: "red"
                border.color: "white"
                border.width: 2
                radius: 5

                Rectangle {
                    width: 10
                    height: 5
                    color: "white"
                    anchors.top: parent.top
                    anchors.topMargin: 4
                    anchors.horizontalCenter: parent.horizontalCenter
                    radius: 2
                }
            }
        }
        // Timer điều khiển việc mô phỏng xe chạy dọc theo lộ trình
        Timer {
            id: moveTimer
            interval: 50
            running: false
            repeat: true
            onTriggered: {
                if (currentPathIndex >= routePath.length - 2 && currentSegmentDistance >= getSegmentLength(currentPathIndex)) {
                    running = false;
                    console.log("Xe đã đến đích!");
                    return;
                }
                var targetDistancePerTick = (carSpeedKmh * 1000.0 / 3600.0) * (interval / 1000.0);
                moveAlongRoute(targetDistancePerTick);
            }
        }
        // Cụm nút bấm Zoom In/Out
        Column {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 8

            RoundButton {
                text: "+"
                width: 36
                height: 36
                onClicked: map.zoomLevel = Math.min(map.maximumZoomLevel, map.zoomLevel + 1)
            }

            RoundButton {
                text: "−"
                width: 36
                height: 36
                onClicked: map.zoomLevel = Math.max(map.minimumZoomLevel, map.zoomLevel - 1)
            }
        }
        // Nút Bắt đầu/Tạm dừng mô phỏng hành trình
        Button {
            id: playPauseButton
            width: 60
            height: 45
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottomMargin: 20

            visible: routePath.length > 0

            text: moveTimer.running ? "Tạm Dừng" : "Bắt Đầu"
            contentItem: Text {
                text: playPauseButton.text
                font.pixelSize: 11
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: moveTimer.running ? "darkred" : "darkgreen"
            }
            onClicked: {
                if (moveTimer.running) {
                    moveTimer.stop();
                    mapCard.forceActiveFocus();
                } else {
                    var isOffRoute = mapCard.checkOffRoute();
                    if (!isOffRoute) {
                        moveTimer.start();
                    }
                }
            }
        }
        // Thành phần mẫu để tạo các Marker đánh dấu vị trí tùy ý
        Component {
            id: locationMarkerComp
            MapQuickItem {
                property var markerCoord
                coordinate: markerCoord
                anchorPoint.x: image.width / 2
                anchorPoint.y: image.height
                sourceItem: Image {
                    id: image
                    width: 25
                    height: 25
                    source: "https://www.pngarts.com/files/3/Map-Marker-Pin-PNG-Image-Background.png"
                }
            }
        }
    }
    // Vùng cảm ứng bao phủ toàn bộ thẻ để xử lý focus và truyền sự kiện
    MouseArea {
        anchors.fill: parent
        // Quan trọng: Cho phép các sự kiện chuột đi xuyên qua xuống lớp Map bên dưới
        propagateComposedEvents: true

        onPressed: mouse => {
            // Khi người dùng chạm vào MapCard, ép nó lấy Focus để bắt sự kiện bàn phím
            mapCard.forceActiveFocus();

            // "Nói" với hệ thống là tôi chưa xử lý xong đâu,
            // hãy chuyển sự kiện này xuống cho Map hoặc các Handler khác bên dưới
            mouse.accepted = false;
        }
    }
    // Hàm di chuyển tâm bản đồ đến vị trí mong muốn
    function setCenterPosition(lati, longi) {
        var newCoord_1 = QtPositioning.coordinate(lati, longi);
        map.center = newCoord_1;
        // Cập nhật lại biến nội bộ để đồng bộ
        latitude_1 = lati;
        longitude_1 = longi;
    }
    // Hàm tạo Marker đánh dấu điểm 1
    function setLocationMarking_1(lati, longi) {
        // Sửa tên component và tên thuộc tính
        var item = locationMarkerComp.createObject(map, {
            markerCoord: QtPositioning.coordinate(lati, longi)
        });
        map.addMapItem(item);
    }
    // Hàm tạo Marker đánh dấu điểm 2
    function setLocationMarking_2(lati, longi) {
        var item = locationMarkerComp.createObject(map, {
            markerCoord: QtPositioning.coordinate(lati, longi)
        });
        map.addMapItem(item);
    }
    // Hàm gửi yêu cầu tìm đường đến server
    function requestRoute(isReroute = false) {
        console.log("Đang tìm đường từ vị trí xe: " + carCoordinate);
        routeQuery.clearWaypoints();
        routeQuery.addWaypoint(carCoordinate);
        if (!isReroute) {
            routeQuery.addWaypoint(QtPositioning.coordinate(16.0544, 108.2022));
            routeQuery.addWaypoint(QtPositioning.coordinate(18.6733, 105.6813));
        }
        routeQuery.addWaypoint(QtPositioning.coordinate(latitude_2, longitude_2));
        routeModel.update();
    }
    // Kiểm tra nếu xe đi lệch khỏi lộ trình đã định
    function checkOffRoute() {
        if (routePath.length === 0)
            return false;
        var nextPoint = routePath[currentPathIndex];
        var distance = carCoordinate.distanceTo(nextPoint);
        if (distance > rerouteThreshold) {
            console.log("Bạn cách đường đi " + Math.round(distance) + "m. Đang tính lại lộ trình ...");
            requestRoute(true);
            return true;
        }
        return false;
    }
    // Lấy chiều dài của một đoạn thẳng (giữa 2 điểm) trong lộ trình
    function getSegmentLength(index) {
        if (index < 0 || index >= routePath.length - 1)
            return 0;
        return routePath[index].distanceTo(routePath[index + 1]);
    }
    // Cập nhật vị trí tọa độ của xe dựa trên tỷ lệ quãng đường đã đi trong đoạn
    function updateCarPosition() {
        if (routePath.length === 0)
            return;
        var startCoord = routePath[currentPathIndex];
        var endCoord = routePath[currentPathIndex + 1];
        carHeading = startCoord.azimuthTo(endCoord);
        var segmentLength = getSegmentLength(currentPathIndex);
        if (segmentLength > 0) {
            var ratio = currentSegmentDistance / segmentLength;
            var lat = startCoord.latitude + (endCoord.latitude - startCoord.latitude) * ratio;
            var lon = startCoord.longitude + (endCoord.longitude - startCoord.longitude) * ratio;
            carCoordinate = QtPositioning.coordinate(lat, lon);
        } else {
            carCoordinate = startCoord;
        }
        map.center = carCoordinate;
    }
    // Hàm xử lý logic di chuyển xe dọc theo mảng tọa độ routePat
    function moveAlongRoute(distanceToAdd) {
        if (routePath.length === 0)
            return;
        currentSegmentDistance += distanceToAdd;
        // Xử lý khi Tiến tới (cộng dồn)
        while (currentSegmentDistance >= getSegmentLength(currentPathIndex) && currentPathIndex < routePath.length - 2) {
            currentSegmentDistance -= getSegmentLength(currentPathIndex);
            currentPathIndex++;
        }
        // Xử lý khi Lùi lại (trừ dần)
        while (currentSegmentDistance < 0 && currentPathIndex > 0) {
            currentPathIndex--;
            currentSegmentDistance += getSegmentLength(currentPathIndex);
        }

        // Chặn giới hạn không cho chạy quá đích hoặc quá điểm xuất phát
        if (currentPathIndex >= routePath.length - 2 && currentSegmentDistance >= getSegmentLength(currentPathIndex)) {
            currentSegmentDistance = getSegmentLength(currentPathIndex);
        }
        if (currentSegmentDistance < 0) {
            currentSegmentDistance = 0;
        }
        updateCarPosition(); // Cập nhật hình ảnh xe trên bản đồ
    }
}
