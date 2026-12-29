import QtQuick
import "../../../shell" as Shell

// A band of the theme's landscape with round corners, behind something (the title of the
// help, what plays in Music). `from` is how far down the drawing (of 900 high) it starts.
// Not with high contrast: there what lies on it keeps its plain background.
Item {
    id: root

    property real from: 220
    property real radius: theme.radiusCard
    property color around: theme.card     // what it lies on, for the round corners
    property real veil: 0                 // how much of the card colour lies over it, for reading

    visible: !theme.highContrast
    // The round corners do not follow a later change of the size: draw them again
    onWidthChanged: redraw.restart()
    onHeightChanged: redraw.restart()
    Timer { id: redraw; interval: 0; onTriggered: { corners.active = false; corners.active = true; } }

    Item {
        anchors.fill: parent
        clip: true
        Shell.Landscape {
            width: parent.width
            height: width * 0.625
            y: -root.from * width / 1440
            colors: theme.scene
            night: theme.isDark
            detailed: false
        }
    }
    Rectangle { anchors.fill: parent; color: theme.card; opacity: root.veil }
    Loader {
        id: corners
        anchors.fill: parent
        sourceComponent: Component { Corners { radius: root.radius; color: root.around } }
    }
}
