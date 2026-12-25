import QtQuick
import "A11y.js" as A11y

// A simple rounded slider from 0 to 1.
Item {
    id: root

    property real value: 0
    signal moved(real value)

    property Gradient trackGradient: null     // the colours to choose from, instead of a filled track
    property string name: ""     // for the screen reader; else the title of the setting
    function step(by) { moved(Math.max(0, Math.min(1, value + by))); Accessible.announce(Math.round(value * 100) + "%"); }
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: A11y.nameFor(root, root.name)
    Accessible.description: Math.round(value * 100) + "%"
    Accessible.onIncreaseAction: step(0.05)
    Accessible.onDecreaseAction: step(-0.05)
    Keys.onRightPressed: step(0.05)
    Keys.onUpPressed: step(0.05)
    Keys.onLeftPressed: step(-0.05)
    Keys.onDownPressed: step(-0.05)
    FocusRing { radius: theme.radiusControl }

    implicitHeight: 28

    Rectangle {
        id: track
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 8
        radius: 4
        color: theme.track
        gradient: root.trackGradient

        Rectangle {
            visible: !root.trackGradient
            width: Math.max(height, track.width * Math.max(0, Math.min(1, root.value)))
            height: parent.height
            radius: 4
            color: theme.accent
        }
    }

    Rectangle {
        x: (root.width - width) * Math.max(0, Math.min(1, root.value))
        anchors.verticalCenter: parent.verticalCenter
        width: 20; height: 20; radius: theme.radiusControl
        color: "white"
        border.color: theme.track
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
