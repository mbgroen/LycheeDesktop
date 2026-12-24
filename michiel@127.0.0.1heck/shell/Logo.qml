import QtQuick
import QtQuick.Shapes

// The Lychee Desktop mark: a lychee with a leaf and a peeled, pearly piece.
// It stays lychee-red in every theme: it is the brand, not the accent.
Item {
    id: root
    property real size: 22
    implicitWidth: size
    implicitHeight: size
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined

    Shape {
        width: 24; height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath { strokeWidth: -1; fillColor: "#4C8A5B"
            PathSvg { path: "M15.5 2.5c-2 0-3.3 1.2-3.5 3 1.9.2 3.4-.9 3.5-3z" } }
        ShapePath { strokeWidth: -1; fillColor: "#B8304F"
            PathAngleArc { centerX: 12; centerY: 14; radiusX: 9; radiusY: 9; startAngle: 0; sweepAngle: 360 } }
        ShapePath { strokeWidth: -1; fillColor: "#8E1F3B"
            PathAngleArc { centerX: 7.5; centerY: 11; radiusX: 0.8; radiusY: 0.8; startAngle: 0; sweepAngle: 360 } }
        ShapePath { strokeWidth: -1; fillColor: "#8E1F3B"
            PathAngleArc { centerX: 9.5; centerY: 8.6; radiusX: 0.8; radiusY: 0.8; startAngle: 0; sweepAngle: 360 } }
        ShapePath { strokeWidth: -1; fillColor: "#8E1F3B"
            PathAngleArc { centerX: 7.8; centerY: 16.5; radiusX: 0.8; radiusY: 0.8; startAngle: 0; sweepAngle: 360 } }
        ShapePath { strokeWidth: -1; fillColor: "#FFF6F2"
            PathAngleArc { centerX: 14.2; centerY: 15; radiusX: 4.6; radiusY: 5.2; startAngle: 0; sweepAngle: 360 } }
        ShapePath { strokeWidth: -1; fillColor: "#FFFFFF"
            PathAngleArc { centerX: 13; centerY: 13.2; radiusX: 1.3; radiusY: 1.8; startAngle: 0; sweepAngle: 360 } }
    }
}
