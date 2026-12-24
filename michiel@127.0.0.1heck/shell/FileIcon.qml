import QtQuick
import QtQuick.Shapes

// The icon of something on the desktop, in the colours of the theme: a folder,
// the Wastebasket (empty or with something in it), or a sheet of paper with a sign for the kind of file.
Item {
    id: root

    property string kind: "file"     // "folder", "trash" or "file"
    property string glyph: ""        // an Icons.* path, for a file
    property bool full: false        // the Wastebasket: something is in it
    property color tint: Theme.accent
    property real size: 48
    width: size
    height: size

    readonly property color light: Theme.mix(tint, "#FFFFFF", 0.42)
    readonly property color middle: Theme.mix(tint, "#FFFFFF", 0.16)
    readonly property color line: Theme.contrast ? Theme.ink : "transparent"

    component Part: ShapePath {
        property color from
        property color to
        strokeWidth: Theme.contrast ? 1.5 : -1
        strokeColor: root.line
        fillGradient: LinearGradient {
            x1: 0; y1: 4; x2: 0; y2: 44
            GradientStop { position: 0; color: from }
            GradientStop { position: 1; color: to }
        }
    }

    Shape {
        width: 48; height: 48
        scale: root.size / 48
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        visible: root.kind === "folder"
        Part {   // the back, with the tab
            from: root.tint; to: Theme.mix(root.tint, "#000000", 0.15)
            PathSvg { path: "M4 12a4 4 0 0 1 4-4h10.5a4 4 0 0 1 2.9 1.2L24 12h16a4 4 0 0 1 4 4v20a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4z" }
        }
        Part {   // the front
            from: root.light; to: root.middle
            PathSvg { path: "M4 21a4 4 0 0 1 4-4h32a4 4 0 0 1 4 4v16a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4z" }
        }
    }

    Shape {
        width: 48; height: 48
        scale: root.size / 48
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        visible: root.kind === "trash" && root.full
        // Crumpled paper sticking out: the lid is off
        ShapePath {
            fillColor: "#FFFFFF"; strokeColor: root.tint; strokeWidth: 1.4; joinStyle: ShapePath.RoundJoin
            PathSvg { path: "M12 18L9 10l6-4 6 3 1 9z" }
        }
        ShapePath {
            fillColor: "#F1F1F6"; strokeColor: root.tint; strokeWidth: 1.4; joinStyle: ShapePath.RoundJoin
            PathSvg { path: "M26 18l1-9 6-3 6 6-3 7z" }
        }
        ShapePath {
            fillColor: "#FFFFFF"; strokeColor: root.tint; strokeWidth: 1.4; joinStyle: ShapePath.RoundJoin
            PathSvg { path: "M18 18l0-9 7-5 6 6-2 8z" }
        }
    }

    Shape {
        width: 48; height: 48
        scale: root.size / 48
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        visible: root.kind === "trash"
        Part {   // the bin
            from: root.light; to: root.middle
            PathSvg { path: "M9.5 15h29l-2.3 25a4 4 0 0 1-4 3.6H15.8a4 4 0 0 1-4-3.6z" }
        }
        Part {   // the lid; when full only the rim, so the paper shows
            from: root.tint; to: root.tint
            PathSvg { path: root.full ? "M9 14h30a2.5 2.5 0 0 1 0 5H9a2.5 2.5 0 0 1 0-5z"
                                     : "M19 5h10a2.5 2.5 0 0 1 2.5 2.5V9H39a2.5 2.5 0 0 1 0 6H9a2.5 2.5 0 0 1 0-6h7.5V7.5A2.5 2.5 0 0 1 19 5z" }
        }
        ShapePath {
            strokeColor: Qt.rgba(1, 1, 1, 0.85); strokeWidth: 2.6; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathSvg { path: "M19.5 22l.7 14M28.5 22l-.7 14" }
        }
    }

    Shape {
        width: 48; height: 48
        scale: root.size / 48
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        visible: root.kind === "file"
        Part {   // the sheet
            from: "#FFFFFF"; to: "#F1F1F6"
            PathSvg { path: "M12 4h16l11 11v25a4 4 0 0 1-4 4H12a4 4 0 0 1-4-4V8a4 4 0 0 1 4-4z" }
        }
        Part {   // the folded corner
            from: root.light; to: root.light
            PathSvg { path: "M28 4l11 11h-8a3 3 0 0 1-3-3z" }
        }
    }
    Icon {
        visible: root.kind === "file"
        anchors { verticalCenter: undefined }
        x: root.size * 0.5 - width / 2 - root.size * 0.01
        y: root.size * 0.36
        path: root.glyph === Icons.note ? "M5 7h14M5 12h14M5 17h8" : root.glyph     // text: a few lines
        size: root.size * 0.44
        stroke: 2
        color: root.tint
    }
}
