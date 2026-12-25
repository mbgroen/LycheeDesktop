import QtQuick

// A rounded, semi-transparent "glass" pill. Children are laid out in a row.
Rectangle {
    id: root

    default property alias content: row.data
    property int padding: 14
    signal clicked()
    signal wheeled(real steps, real x, real y)   // mouse wheel; x/y in the pill
    readonly property real mouseX: mouse.mouseX
    readonly property real mouseY: mouse.mouseY
    property bool clickable: false
    property string name: ""                     // for the screen reader
    Accessible.role: clickable ? Accessible.Button : Accessible.Grouping
    Accessible.name: name
    Accessible.onPressAction: if (clickable) root.clicked()
    readonly property bool hovered: mouse.containsMouse

    implicitHeight: 34
    implicitWidth: row.implicitWidth + padding * 2
    radius: height / 2
    color: mouse.containsMouse && clickable ? Theme.glassHover : Theme.glass
    border.color: Theme.glassBorder
    border.width: 1

    Behavior on color { ColorAnimation { duration: Theme.fast } }

    Shadow { target: root; z: -1; spread: 7; strength: Theme.isDark ? 0.3 : 0.12 }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 10
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.clickable
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
        onWheel: wheel => root.wheeled(wheel.angleDelta.y / 120, wheel.x, wheel.y)
    }
}
