import QtQuick
import QtQuick.Shapes

// Rounds the corners of the picture it lies on: Qt Quick clips square, so this
// covers the four corners with the colour of what is around the picture.
Shape {
    id: root
    property color color: theme.card
    property real radius: theme.radiusControl
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: -1
        fillColor: root.color
        fillRule: ShapePath.OddEvenFill
        PathSvg {
            path: {
                const w = root.width, h = root.height, r = Math.min(root.radius, w / 2, h / 2);
                return `M-0.5 -0.5H${w + 0.5}V${h + 0.5}H-0.5Z M${r} 0H${w - r}A${r} ${r} 0 0 1 ${w} ${r}V${h - r}A${r} ${r} 0 0 1 ${w - r} ${h}H${r}A${r} ${r} 0 0 1 0 ${h - r}V${r}A${r} ${r} 0 0 1 ${r} 0Z`;
            }
        }
    }
}
