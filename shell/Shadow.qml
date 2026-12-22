import QtQuick

// A soft shadow around a rounded panel: put it before the panel, in the same parent.
// Drawn as rings that get fainter, because the Pi has no Qt module for shadows, and
// only around the panel, so glass does not get darker.
Item {
    id: root

    required property Item target
    property int spread: 16          // how far the shadow reaches
    property real strength: Theme.isDark ? 0.34 : 0.17
    readonly property real corner: target.radius ?? 0

    anchors.fill: target
    visible: target.visible && !Theme.contrast
    opacity: target.opacity

    Repeater {
        model: root.spread
        Rectangle {
            required property int index
            readonly property real far: (index + 1) / root.spread
            anchors { fill: parent; margins: -(index + 1); topMargin: -(index + 1) * 0.7; bottomMargin: -(index + 1) * 1.3 }
            radius: root.corner + index + 1
            color: "transparent"
            border.width: 2
            border.color: Qt.rgba(0.11, 0.07, 0.16, root.strength * 0.5 * (1 - far) * (1 - far))
        }
    }
}
