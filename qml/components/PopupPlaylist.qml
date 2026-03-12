import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../themes"

Popup {
    id: popupPlaylist
    width: musicCard.width
    height: 500
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    property alias playlistModel: gridView.model
    signal itemSelected(int index)

    background: Rectangle {
        color: Theme.colors.card
        radius: 15
        border.color: Qt.rgba(1, 1, 1, 0.1)
    }

    contentItem: ColumnLayout {
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 10

            Text {
                text: "Search"
                color: Theme.colors.textMain
                font.bold: true
            }

            TextField {
                id: searchField
                Layout.fillWidth: true
                placeholderText : "Type song name... "
                color: theme.colors.textMain
                background: Rectangle {
                    color: "transparent"
                    radius: 5
                }
                onTextChanged: {
                    musicPlayer.searchMusic(text)
                }
            }
        }
        Text {
            text: "Albums"
            color: Theme.colors.textMain
            font.pixelSize: 20
            font.bold: true
            Layout.margins: 10
        }

        GridView {
            id: gridView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: 130
            cellHeight: 130
            leftMargin: 20

            delegate: Rectangle {
                width: 130
                height: 130
                color:"transparent"
                radius: 10

                //Hieu ung Hover/Nhan
                Rectangle {
                    anchors.fill: parent
                    color: "white"
                    opacity: mouseArea.containMouse ? 0.1 : 0
                    radius: 10
                }

                Rectangle {
                    width: 120
                    height: 120
                    radius: 12
                    clip: true

                    Image {
                        anchors.fill: parent
                        source:  "qrc:/asset/images/album_cover.png"
                        fillMode: Image.PreserveAspectCrop
                    }
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        popupPlaylist.itemSelected(index)
                        popupPlaylist.close()
                    }
                }

                // Goi C++ lay thumbnail neu chua co
                Component.onCompleted: {
                    if (modelData.thumbnail === "") {
                        musicPlayer.requestThumbnail(index)
                    }
                }
            }
        }
    }
}
