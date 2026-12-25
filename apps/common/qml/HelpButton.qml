import QtQuick

// The round "?" button of an app, and F1: opens the help of this app (help/<language>.md)
// at the topic about the page that is open. Offline; texts come from lychee_app.Help.
Rectangle {
    id: root
    objectName: "helpButton"

    property string page: ""      // the page of the app that is open

    function open() { help.showFor(root.page); }

    visible: appHelp.topics.length > 0
    width: 30
    height: 30
    radius: theme.radiusCard
    color: area.containsMouse ? theme.soft : theme.card
    border.color: theme.line
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Help")
    Accessible.onPressAction: root.open()
    Keys.onSpacePressed: root.open()
    Keys.onReturnPressed: root.open()
    Keys.onEnterPressed: root.open()
    FocusRing {}

    Text {
        anchors.centerIn: parent
        text: "?"
        font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.dark
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.open() }
    Shortcut { sequences: [StandardKey.HelpContents]; onActivated: root.open() }

    HelpWindow { id: help }
}
