import QtQuick

// A simple rounded slider from 0 to 1.
Item {
    id: root

    property real value: 0
    signal moved(real value)

    implicitHeight: 28

    Rectangle {
        id: track
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 8
        radius: 4
        color: Theme.track

        Rectangle {
            width: Math.max(height, track.width * Math.max(0, Math.min(1, root.value)))
            height: parent.height
            radius: 4
            color: Theme.accent
        }
    }

    Rectangle {
        x: (root.width - width) * Math.max(0, Math.min(1, root.value))
        anchors.verticalCenter: parent.verticalCenter
        width: 20; height: 20; radius: 10
        color: "white"
        border.color: Theme.track
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function update(x) { root.moved(Math.max(0, Math.min(1, x / width))); }
        onPressed: e => update(e.x)
        onPositionChanged: e => { if (pressed) update(e.x); }
        onWheel: e => root.moved(Math.max(0, Math.min(1, root.value + (e.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
