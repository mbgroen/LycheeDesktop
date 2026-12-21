import QtQuick

// A small on/off switch.
Item {
    id: root

    property bool on: false
    property bool busy: false     // dimmed while something is being switched
    signal clicked()

    property string name: ""      // for the screen reader

    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.name: root.name
    Accessible.onToggleAction: if (!root.busy) root.clicked()
    Accessible.checkable: true
    Accessible.checked: root.on
    Accessible.onPressAction: if (!root.busy) root.clicked()
    Keys.onSpacePressed: if (!root.busy) root.clicked()
    Keys.onReturnPressed: if (!root.busy) root.clicked()
    FocusRing {}

    implicitWidth: 40
    implicitHeight: 24
    opacity: busy ? 0.5 : 1

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.on ? Theme.accent : Theme.track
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
        enabled: !root.busy
        onClicked: root.clicked()
    }
}
