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
    readonly property bool hovered: mouse.containsMouse

    implicitHeight: 34
    implicitWidth: row.implicitWidth + padding * 2
    radius: height / 2
    color: mouse.containsMouse && clickable ? Qt.rgba(1, 1, 1, 0.95) : Theme.glass
    border.color: Theme.glassBorder
    border.width: 1

    Behavior on color { ColorAnimation { duration: 120 } }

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
