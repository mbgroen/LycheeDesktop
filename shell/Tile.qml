import QtQuick

// A big switch in the quick panel: icon, title and a short status line.
Rectangle {
    id: root

    property string icon
    property string title
    property string subtitle
    property bool on: false
    property bool expandable: false   // shows an arrow: clicking the arrow opens more
    signal toggled()
    signal expand()

    implicitHeight: 64
    radius: 16
    color: on ? Theme.accent : (mouse.containsMouse ? "#ECEEF3" : "#F3F4F8")
    Behavior on color { ColorAnimation { duration: 150 } }

    Rectangle {
        x: 12; anchors.verticalCenter: parent.verticalCenter
        width: 36; height: 36; radius: 18
        color: root.on ? Qt.rgba(1, 1, 1, 0.2) : "white"
        Icon { anchors.centerIn: parent; path: root.icon; size: 18; color: root.on ? "white" : Theme.ink }
    }

    Column {
        x: 58; anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - (root.expandable ? 36 : 12)
        Text {
            width: parent.width; elide: Text.ElideRight
            text: root.title
            color: root.on ? "white" : Theme.ink
            font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold }
        }
        Text {
            width: parent.width; elide: Text.ElideRight
            text: root.subtitle
            color: root.on ? Qt.rgba(1, 1, 1, 0.85) : Theme.inkMuted
            font { family: Theme.font; pixelSize: 12 }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }

    // The arrow has its own click area on top.
    Rectangle {
        visible: root.expandable
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        width: 28; height: 40; radius: 10
        color: arrow.containsMouse ? Qt.rgba(0, 0, 0, 0.08) : "transparent"
        Icon { anchors.centerIn: parent; path: Icons.chevron; size: 16; color: root.on ? "white" : Theme.ink }
        MouseArea {
            id: arrow
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expand()
        }
    }
}
