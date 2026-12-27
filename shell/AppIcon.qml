import QtQuick
import Quickshell
import Quickshell.Widgets

// The icon of an app: our own coloured tile for apps Lychee Desktop knows,
// otherwise the app's own icon, otherwise a coloured tile with its first letter.
Item {
    id: root

    property string desktopId
    property string systemIcon   // the icon name from the app's .desktop file
    property string label
    property real size: 34
    property string glyph: ""    // an Icons.* path, for actions without an app
    property string tint: ""     // the colour of the tile with that glyph; "": the soft theme colour

    readonly property var known: Apps.info(desktopId)
    readonly property string systemPath: {
        if (known || glyph || !systemIcon) return "";
        const themed = Quickshell.iconPath(systemIcon, true);
        const file = Apps.iconFiles[systemIcon];
        return themed || (file ? "file://" + file : "");
    }

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        id: tile
        anchors.fill: parent
        visible: root.known !== null || root.glyph !== "" || root.systemPath === ""
        radius: root.size * 0.3
        // Our own tiles go from a little lighter to a little darker, as if light falls on them
        readonly property color tint: root.known ? Apps.tintFor(root.desktopId) : (root.tint || (root.glyph ? Theme.accentSoft : Apps.spareTint(root.desktopId || root.label)))
        readonly property bool shaded: (root.known !== null || root.tint !== "" || root.glyph === "") && !Theme.contrast
        gradient: Gradient {
            GradientStop { position: 0; color: tile.shaded ? Theme.mix(tile.tint, "#FFFFFF", 0.20) : tile.tint }
            GradientStop { position: 1; color: tile.shaded ? Theme.mix(tile.tint, "#000000", 0.10) : tile.tint }
        }

        Icon {
            anchors.centerIn: parent
            visible: root.known !== null || root.glyph !== ""
            path: root.known ? root.known.icon : root.glyph
            color: root.known || root.tint ? "white" : Theme.accentDark
            size: root.size * 0.52
        }
        Text {
            anchors.centerIn: parent
            visible: root.known === null && root.glyph === ""
            text: (root.label || "?").charAt(0).toUpperCase()
            color: "white"
            font { family: Theme.font; pixelSize: root.size * 0.45; weight: Font.Bold }
        }
    }

    IconImage {
        anchors.fill: parent
        visible: root.systemPath !== ""
        source: root.systemPath
        implicitSize: root.size
    }
}
