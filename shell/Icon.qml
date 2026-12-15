import QtQuick
import QtQuick.Shapes

// A line icon drawn from an SVG path on a 24×24 grid, in any colour.
Item {
    id: root

    property string path: ""
    property color color: Theme.ink
    property real size: 18
    property real stroke: 1.8

    implicitWidth: size
    implicitHeight: size
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined

    Shape {
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.path }
        }
    }
}
