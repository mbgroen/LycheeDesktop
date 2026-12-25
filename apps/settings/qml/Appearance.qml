import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"
import "../../../shell" as Shell

// The theme of the whole desktop: shell, window frames and apps.
SettingsPage {
    id: page
    property string removing: ""      // the theme you are asked about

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

                Shell.Landscape {   // a small picture of the theme
                    x: 10; y: 10
                    width: parent.width - 20
                    height: 92
                    colors: theme.isDark ? modelData.scene.night : modelData.scene
                    night: theme.isDark
                    detailed: false
                    Corners { radius: 10 }
                }
                Row {
                    x: 14
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 14
                    spacing: 8
                    Rectangle { width: 16; height: 16; radius: 8; color: modelData.accent; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        width: 138; elide: Text.ElideRight
                        text: modelData.name
                        font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold
                        color: chosen ? modelData.accent : theme.ink
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: look.choose(modelData.name) }

                // One of your own: a button to remove it, which asks first
                readonly property bool asking: modelData.own && page.removing === modelData.name
                Rectangle {
                    readonly property string removeName: modelData.name
                    visible: modelData.own && !parent.asking
                    anchors { right: parent.right; top: parent.top; margins: 16 }
                    width: 26; height: 26; radius: 13
                    color: cross.containsMouse ? theme.soft : theme.card
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Remove the theme %1").arg(modelData.name)
                    Accessible.onPressAction: page.removing = modelData.name
                    Keys.onSpacePressed: page.removing = modelData.name
                    Keys.onReturnPressed: page.removing = modelData.name
                    FocusRing {}
                    Icon { anchors.centerIn: parent; size: 13; stroke: 2.4; color: theme.dark; path: "M6 6l12 12M18 6L6 18" }
                    MouseArea { id: cross; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.removing = modelData.name }
                }
                Rectangle {
                    visible: parent.asking
                    anchors.fill: parent; anchors.margins: 2
                    radius: 14
                    color: theme.card
                    MouseArea { anchors.fill: parent }      // not the theme behind it
                    Column {
                        anchors.centerIn: parent
                        spacing: 8
                        Text {
                            width: 166
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                            text: qsTr("Remove “%1”?").arg(modelData.name)
                            font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink
                        }
                        Btn { anchors.horizontalCenter: parent.horizontalCenter; primary: true; label: qsTr("Remove"); onClicked: { page.removing = ""; look.removeTheme(modelData.name); } }
                        Btn { anchors.horizontalCenter: parent.horizontalCenter; label: qsTr("Cancel"); onClicked: page.removing = "" }
                    }
                }
            }
        }
    }
    Item { width: 1; height: 8 }
    Setting {
        visible: !editor.isOpen
        title: qsTr("Make your own theme")
        hint: qsTr("Change the colours of the theme you have now, and keep the result as a theme of your own.")
        Btn { label: qsTr("Change the colours…"); onClicked: editor.start() }
    }
    Loader {        // made when you open it
        objectName: "themeEditor"
        width: parent.width
        active: editor.isOpen
        visible: active
        source: "ThemeEditor.qml"
    }
    Setting {
        title: qsTr("Add a theme")
        hint: qsTr("From a theme file, made by you or by someone else. A theme only holds a name and colours.")
        Btn { label: qsTr("Choose a file…"); onClicked: look.chooseThemeFile() }
    }
    Setting {
        title: qsTr("Save the theme to a file")
        hint: qsTr("The colours you have now, to keep them or to share them with someone.")
        Row {
            spacing: 8
            TextField {
                id: saveName
                width: 170; height: 34
                text: look.suggestedName
                maximumLength: 30
                color: theme.ink
                font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale)
                background: Rectangle { radius: 11; color: theme.field; border.color: saveName.activeFocus ? theme.accent : "transparent" }
                Accessible.name: qsTr("Name of the theme")
                onAccepted: look.saveTheme(text)
                Connections { target: look; function onChanged() { if (!saveName.activeFocus) saveName.text = look.suggestedName } }
            }
            Btn { label: qsTr("Save…"); onClicked: look.saveTheme(saveName.text) }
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
        width: Math.min(parent.width, Math.max(420, implicitWidth))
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
        width: Math.min(parent.width, Math.max(600, implicitWidth))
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
                color: theme.card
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
                Shell.Landscape {   // the landscape of the theme, small
                    anchors.fill: parent; anchors.margins: 3
                    visible: modelData === ""
                    readonly property var scene: (look.themes.find(t => t.name === look.name) ?? look.themes[0]).scene
                    colors: theme.isDark ? scene.night : scene
                    night: theme.isDark
                    detailed: false
                    Text { x: 10; y: 8; text: qsTr("Landscape"); font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink }
                }
                Corners { anchors.margins: 3; radius: 9; color: parent.chosen ? theme.accent : theme.card }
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
