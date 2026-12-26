import QtQuick

// A thick slider from 0 to 1 that fills from the left, with its icon in it: volume and brightness in
// the quick panel. The arrow keys move it; `iconClicked` (or the space bar) is for muting.
Rectangle {
    id: root

    property string icon
    property real value: 0
    property string label: Math.round(value * 100) + "%"
    property string name: ""          // for the screen reader
    property bool iconButton: false
    property bool low: false
    signal moved(real value)
    signal iconClicked()

    function step(by) { moved(Math.max(0, Math.min(1, value + by))); }
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: root.name
    Accessible.description: root.label
    Accessible.onIncreaseAction: step(0.05)
    Accessible.onDecreaseAction: step(-0.05)
    Keys.onRightPressed: step(0.05)
    Keys.onUpPressed: step(0.05)
    Keys.onLeftPressed: step(-0.05)
    Keys.onDownPressed: step(-0.05)
    Keys.onSpacePressed: if (iconButton) iconClicked()
    FocusRing {}

    implicitHeight: low ? 44 : 52
    radius: height / 2
    color: Theme.subtle
    border.width: Theme.contrast ? 1 : 0
    border.color: Theme.line

    Rectangle {     // never smaller than its round ends, with the icon in them
        width: root.height + (root.width - root.height) * Math.max(0, Math.min(1, root.value))
        height: parent.height
        radius: root.radius
        color: Theme.isDark ? Theme.accentSoft : Qt.tint(Theme.accentSoft, Qt.alpha(Theme.accent, 0.12))
    }
    Icon {
        x: (root.height - width) / 2
        path: root.icon; size: 20
        color: Theme.accentDark
    }
    Text {
        anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
        text: root.label
        color: Theme.ink
        font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.DemiBold }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        property bool onIcon: false
        function update(x) { root.moved(Math.max(0, Math.min(1, (x - root.height) / (width - root.height)))); }
        onPressed: e => { onIcon = root.iconButton && e.x < root.height; if (!onIcon) update(e.x); }
        onPositionChanged: e => { if (pressed && !(onIcon && e.x < root.height * 1.3)) { onIcon = false; update(e.x); } }
        onReleased: if (onIcon) root.iconClicked()
        onWheel: e => root.step(e.angleDelta.y > 0 ? 0.05 : -0.05)
    }
}
