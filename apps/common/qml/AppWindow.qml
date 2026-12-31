pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import QtQuick.Window

// The window of every Lychee app. labwc draws the title bar, with round corners at the top;
// the round corners at the bottom are ours: the window itself is see-through and draws its own
// background. Square when it fills the screen, and with high contrast, where labwc puts a line
// around the window. Something that covers the whole window (a dimmed background) has to use
// `corner` at the bottom too.
//
// Pulling at an edge or corner makes the window larger or smaller. labwc does that just outside
// the window (<resize> in session/labwc/rc.xml); there is no line to aim at, so the window takes
// its own outermost strip too. The top is the title bar, which moves the window.
Window {
    id: root

    readonly property real corner: visibility === Window.Maximized || visibility === Window.FullScreen || theme.highContrast ? 0 : theme.radiusWindow

    color: "transparent"
    // Colours for the standard controls (text fields, spin boxes, scroll bars), light or dark
    palette { window: theme.window; windowText: theme.ink; base: theme.card; text: theme.ink; button: theme.field
              buttonText: theme.ink; highlight: theme.accent; highlightedText: "white"; placeholderText: theme.faint; mid: theme.track }

    // labwc draws the shadow around the window, but not in the two corners that are open: without
    // this they are light squares. The colour is that of the shadow in its themerc. It fades
    // towards the tip, so it is not seen either on a half or a quarter of the screen (no shadow there).
    Repeater {
        model: root.corner > 0 ? 2 : 0
        Shape {
            id: shade
            required property int index
            readonly property real strength: root.active ? 0.15 : 0.07
            x: index * (parent.width - width)
            y: parent.height - height
            width: root.corner; height: root.corner
            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: shade.index ? 0 : shade.width; centerY: 0
                    focalX: centerX; focalY: centerY
                    centerRadius: shade.width * 1.42
                    GradientStop { position: 0.7; color: Qt.rgba(0.11, 0.125, 0.2, shade.strength) }
                    GradientStop { position: 1; color: Qt.rgba(0.11, 0.125, 0.2, shade.strength / 4) }
                }
                PathRectangle { width: shade.width; height: shade.height }
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        color: theme.window
        bottomLeftRadius: root.corner
        bottomRightRadius: root.corner
    }

    component Grip: MouseArea {
        required property int edges
        z: 1000                                 // above the page, below menus and questions
        enabled: root.visibility === Window.Windowed
        visible: enabled
        cursorShape: edges === Qt.BottomEdge ? Qt.SizeVerCursor
                   : edges === (Qt.BottomEdge | Qt.LeftEdge) ? Qt.SizeBDiagCursor
                   : edges === (Qt.BottomEdge | Qt.RightEdge) ? Qt.SizeFDiagCursor : Qt.SizeHorCursor
        onPressed: root.startSystemResize(edges)
    }
    readonly property int gripEdge: 5           // narrower than the margin beside a scroll bar
    readonly property int gripCorner: 16        // in the round corner, where nothing else is
    Grip { edges: Qt.LeftEdge; width: root.gripEdge; height: parent.height - root.gripCorner }
    Grip { edges: Qt.RightEdge; width: root.gripEdge; height: parent.height - root.gripCorner; anchors.right: parent.right }
    Grip { edges: Qt.BottomEdge; height: root.gripEdge; anchors { bottom: parent.bottom; left: parent.left; right: parent.right; leftMargin: root.gripCorner; rightMargin: root.gripCorner } }
    Grip { edges: Qt.BottomEdge | Qt.LeftEdge; width: root.gripCorner; height: root.gripCorner; anchors { bottom: parent.bottom; left: parent.left } }
    Grip { edges: Qt.BottomEdge | Qt.RightEdge; width: root.gripCorner; height: root.gripCorner; anchors { bottom: parent.bottom; right: parent.right } }
}
