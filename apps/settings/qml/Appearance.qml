import QtQuick

// The theme of the whole desktop: shell, window frames and apps.
SettingsPage {
    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        bottomPadding: 16
        text: qsTr("The theme colours the top bar, the shelf, window frames and apps, and picks a matching wallpaper.")
        font.family: "Inter"; font.pixelSize: 13; color: "#5B6072"
    }
    Flow {
        width: parent.width
        spacing: 14
        Repeater {
            model: look.themes
            delegate: Rectangle {
                required property var modelData
                readonly property bool chosen: look.name === modelData.name
                width: 190
                height: 150
                radius: 16
                color: "white"
                border.width: chosen ? 2 : 1
                border.color: chosen ? modelData.accent : "#E4E6EC"

                Rectangle {   // a small picture of the theme
                    x: 10; y: 10
                    width: parent.width - 20
                    height: 92
                    radius: 10
                    clip: true
                    color: modelData.soft
                    Rectangle { width: parent.width * 1.4; height: 60; radius: 30; x: -20; y: 52; color: modelData.accent; opacity: 0.55 }
                    Rectangle { width: parent.width * 1.2; height: 50; radius: 25; x: parent.width * 0.2; y: 66; color: modelData.hill }
                    Rectangle { width: 70; height: 14; radius: 7; anchors.horizontalCenter: parent.horizontalCenter; y: 8; color: "white"; opacity: 0.9 }
                }
                Row {
                    x: 14
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 14
                    spacing: 8
                    Rectangle { width: 16; height: 16; radius: 8; color: modelData.accent; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        text: modelData.name
                        font.family: "Inter"; font.pixelSize: 14; font.weight: Font.DemiBold
                        color: chosen ? modelData.accent : "#1C2033"
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: look.choose(modelData.name) }
            }
        }
    }
}
