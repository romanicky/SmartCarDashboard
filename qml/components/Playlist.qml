import QtQuick 2.15
import QtQuick.Layouts 1.15
import QtQuick.Controls 2.15
import "../themes"

Rectangle {
    id: playlistPanel
    width: parent.width
    height: 500
    color: Theme.colors.card
    radius: 15

    property bool isExpanded: false
    property var musicPlayer: null

    signal songSelected(int index)
    signal closePlaylist

    // Slide animation
    Behavior on y {
        NumberAnimation {
            duration: 300
            easing.type: Easing.InOutQuad
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 15

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                text: "Playlist (" + (musicPlayer ? musicPlayer.playlistCount : 0) + " songs)"
                color: Theme.colors.textMain
                font.pixelSize: 24
                font.bold: true
                Layout.fillWidth: true
            }

            ToolButton {
                icon.source: "../../asset/icons/expand_music.svg"
                icon.color: Theme.colors.textMain
                icon.width: 20
                icon.height: 20
                background: Rectangle {
                    color: Theme.colors.buttonBackground
                    radius: 6
                }
                rotation: 180
                onClicked: playlistPanel.closePlaylist()
            }
        }

        // Song list
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            ListView {
                id: songListView
                anchors.fill: parent
                spacing: 5
                model: musicPlayer ? musicPlayer.playlistCount : 0

                delegate: Rectangle {
                    width: songListView.width
                    height: 80
                    color: mouseArea.containsMouse ? Theme.colors.buttonBackground : "transparent"
                    radius: 10

                    property int songIndex: index
                    property bool isCurrentTrack: musicPlayer && musicPlayer.currentTrackIndex === index

                    MouseArea {
                        id: mouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (musicPlayer) {
                                musicPlayer.playTrackAtIndex(songIndex);
                                playlistPanel.songSelected(songIndex);
                                playlistPanel.closePlaylist();
                            }
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 15

                        // Track number or playing indicator
                        Rectangle {
                            Layout.preferredWidth: 50
                            Layout.preferredHeight: 50
                            radius: 8
                            color: isCurrentTrack ? Theme.colors.accent : Theme.colors.buttonBackground

                            Text {
                                anchors.centerIn: parent
                                text: isCurrentTrack ? "♫" : (songIndex + 1)
                                color: Theme.colors.textMain
                                font.pixelSize: isCurrentTrack ? 24 : 18
                                font.bold: isCurrentTrack
                            }
                        }

                        // Thumbnail placeholder (you can enhance this to load actual thumbnails)
                        Rectangle {
                            Layout.preferredWidth: 60
                            Layout.preferredHeight: 60
                            radius: 8
                            color: Theme.colors.background

                            Image {
                                anchors.fill: parent
                                anchors.margins: 2
                                source: (musicPlayer && songIndex === musicPlayer.currentTrackIndex && musicPlayer.thumbailSource) ? musicPlayer.thumbailSource : "qrc:/qt/qml/SmartCarDashboard/asset/images/album_cover.png"
                                fillMode: Image.PreserveAspectCrop
                                smooth: true
                            }
                        }

                        // Song title
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 5

                            Text {
                                text: {
                                    var fallbackTitle = musicPlayer ? (musicPlayer.getTrackTitle(songIndex) || "Unknown") : "Unknown";
                                    if (musicPlayer && songIndex === musicPlayer.currentTrackIndex) {
                                        return musicPlayer.musicTitle || fallbackTitle;
                                    }
                                    return fallbackTitle;
                                }
                                color: isCurrentTrack ? Theme.colors.accent : Theme.colors.textMain
                                font.pixelSize: 18
                                font.bold: isCurrentTrack
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Text {
                                text: {
                                    if (musicPlayer && songIndex === musicPlayer.currentTrackIndex && musicPlayer.singerName) {
                                        return musicPlayer.singerName;
                                    }
                                    return musicPlayer ? (musicPlayer.getTrackArtist(songIndex) || "Unknown Artist") : "Unknown Artist";
                                }
                                color: Theme.colors.textSecondary
                                font.pixelSize: 14
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        // Duration (placeholder - you can add actual duration if needed)
                        Text {
                            visible: isCurrentTrack
                            text: "Now Playing"
                            color: Theme.colors.accent
                            font.pixelSize: 14
                            font.italic: true
                        }
                    }
                }
            }
        }
    }
}
