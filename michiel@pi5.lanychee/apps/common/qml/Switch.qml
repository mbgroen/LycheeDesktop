import QtQuick
import "A11y.js" as A11y

// A small on/off switch, like the one in the Lychee shell.
Item {
    id: root

    property bool on: false
    property string name: ""     // for the screen reader; else the title of the setting
    signal clicked()

    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.name: A11y.nameFor(root, root.name)
    Accessible.onToggleAction: root.clicked()
    Accessible.checkable: true
    Accessible.checked: root.on
    Accessible.onPressAction: root.clicked()
    Keys.onSpacePressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
    FocusRing {}

    implicitWidth: 44
    implicitHeight: 26

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.on ? theme.accent : theme.track
        Behavior on color { ColorAnimation { duration: 150 } }

        Rectangle {
            width: parent.height - 4; height: width; radius: width / 2
            y: 2
            x: root.on ? parent.width - width - 2 : 2
            color: "white"
            Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
