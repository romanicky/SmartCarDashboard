import QtQuick 2.15
import QtQuick.Layouts 1.15
import QtQuick.Controls 2.15
import "qml/themes"
import "qml/components"

Window {
    width: 1280
    height: 720
    color: Theme.colors.background
    visible: true

    property bool showRunningView: CarInfo.gear === "D"
    property bool showPlaylist: false

    // Timer to update theme based on current time (check every minute)
    Timer {
        interval: 1000 // Check every second
        running: true
        repeat: true
        onTriggered: Theme.updateThemeBasedOnTime()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 15
        anchors.margins: 20

        // Top bar
        TopBar {}

        // Main content
        GridLayout {
            columns: 3
            rows: 2
            Layout.fillWidth: true
            Layout.fillHeight: true
            columnSpacing: 15
            rowSpacing: 15

            Loader {
                Layout.rowSpan: 2
                Layout.preferredWidth: 300
                Layout.fillHeight: true
                sourceComponent: showRunningView ? runningViewComponent : carInfoComponent
            }

            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                sourceComponent: CarInfo.gear === "R" ? cameraComponent : mapComponent

                Component {
                    id: mapComponent
                    MapCard {}
                }

                Component {
                    id: cameraComponent
                    CameraCard {}
                }
            }

            WeatherCard {
                Layout.preferredWidth: 250
                Layout.fillHeight: true
            }

            MusicCard {
                id: musicCard
                Layout.columnSpan: 2
                Layout.fillWidth: true
                Layout.preferredHeight: 150
                onTogglePlaylist: {
                    showPlaylist = !showPlaylist;
                }
            }
        }

        // Bottom bar
        BottomBar {}
    }

    // Playlist overlay
    Playlist {
        id: playlist
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: showPlaylist ? 20 : -height - 20
        width: parent.width - 40
        z: 100
        musicPlayer: musicCard.musicPlayerInstance

        onClosePlaylist: {
            showPlaylist = false;
        }
    }

    Component {
        id: runningViewComponent
        CarRunningCard {}
    }

    Component {
        id: carInfoComponent
        CarInfoCard {}
    }

    Component.onCompleted: {
        // Initialize theme based on current time
        Theme.updateThemeBasedOnTime();
    }
}
