import QtQuick
import "../../common/qml"

// The theme of the whole desktop: shell, window frames and apps.
SettingsPage {
    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        bottomPadding: 16
        text: qsTr("The theme colours the top bar, the Dock, window frames and apps, and picks a matching wallpaper.")
        font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.muted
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
                color: theme.card
                border.width: chosen ? 2 : 1
                border.color: chosen ? modelData.accent : theme.line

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
                        font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold
                        color: chosen ? modelData.accent : theme.ink
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: look.choose(modelData.name) }
            }
        }
    }

    Text {
        topPadding: 28; bottomPadding: 4
        text: qsTr("Light or dark")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        bottomPadding: 14
        text: qsTr("Dark mode gives the desktop, window frames and apps dark colours, and the landscape a night sky. Automatic is dark from 20:00 to 7:00.")
        font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.muted
    }
    Seg {
        width: Math.min(parent.width, 420)
        options: [{ value: "light", label: qsTr("Light") }, { value: "dark", label: qsTr("Dark") }, { value: "auto", label: qsTr("Automatic") }]
        value: look.mode
        onPicked: (value) => look.setMode(value)
    }

    Text {
        topPadding: 28; bottomPadding: 4
        text: qsTr("Text size")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        bottomPadding: 14
        text: qsTr("For the desktop, window titles and apps. To make everything larger, buttons too, change the size in Screens.")
        font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.muted
    }
    Seg {
        width: Math.min(parent.width, 600)
        options: [{ value: "0.9", label: qsTr("Small") }, { value: "1", label: qsTr("Normal") },
                  { value: "1.15", label: qsTr("Large") }, { value: "1.3", label: qsTr("Extra large") }, { value: "1.5", label: qsTr("Largest") }]
        value: look.textSize
        onPicked: (value) => look.setTextSize(value)
    }
    Text {   // a line to see the size at once
        topPadding: 12
        text: qsTr("This is how text looks.")
        font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.ink
    }

    Text {
        topPadding: 28; bottomPadding: 4
        text: qsTr("Background")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        bottomPadding: 14
        text: qsTr("The landscape of the theme, or a picture. Put your own pictures in the Pictures folder.")
        font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.muted
    }
    Flow {
        width: parent.width
        spacing: 12
        Repeater {
            model: [""].concat(look.pictures())
            delegate: Rectangle {
                required property string modelData
                readonly property bool chosen: look.wallpaper === modelData
                width: 160; height: 100; radius: 12
                color: theme.soft
                border.width: chosen ? 3 : 1
                border.color: chosen ? theme.accent : theme.line
                clip: true
                Image {
                    anchors.fill: parent; anchors.margins: 3
                    visible: modelData !== ""
                    source: modelData ? "file://" + modelData : ""
                    sourceSize.width: 320
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                Item {   // the landscape of the theme, small
                    anchors.fill: parent; anchors.margins: 3
                    visible: modelData === ""
                    clip: true
                    Rectangle { width: parent.width * 1.4; height: 50; radius: 25; x: -20; y: 50; color: theme.accent; opacity: 0.55 }
                    Rectangle { width: parent.width * 1.2; height: 40; radius: 20; x: parent.width * 0.2; y: 64; color: theme.deep }
                    Text { x: 10; y: 8; text: qsTr("Landscape"); font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); font.weight: Font.DemiBold; color: theme.dark }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: look.setWallpaper(modelData) }
            }
        }
    }

    Text {
        topPadding: 28; bottomPadding: 4
        text: qsTr("Dock")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        bottomPadding: 12
        text: qsTr("Right-click an app in the Dock to keep it there or to take it out, and drag an app to give it another place. In Compass you can also put an app in the Dock.")
        font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.muted
    }
    Btn {
        label: qsTr("Put back the standard apps")
        onClicked: look.resetDock()
    }

    Text {
        topPadding: 28; bottomPadding: 4
        text: qsTr("Wastebasket")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Setting {
        title: qsTr("In Files")
        hint: qsTr("In the list on the left of Files. Files that are open show it the next time you open them.")
        Switch {
            on: look.trashInFiles
            onClicked: look.setTrashInFiles(!look.trashInFiles)
        }
    }
    Setting {
        title: qsTr("In the Dock")
        hint: qsTr("At the end of the Dock: click to open it, right-click to empty it, or drop files on it.")
        Switch {
            on: look.trashInDock
            onClicked: look.setTrashInDock(!look.trashInDock)
        }
    }
    Setting {
        title: qsTr("On the desktop")
        hint: qsTr("As an icon on the desktop: double-click to open it, right-click to empty it, or drop files on it.")
        Switch {
            on: look.trashOnDesktop
            onClicked: look.setTrashOnDesktop(!look.trashOnDesktop)
        }
    }
}
