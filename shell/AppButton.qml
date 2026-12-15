import QtQuick
import Quickshell
import Quickshell.Wayland

// One app in the shelf: a coloured tile with an icon, a dot when it is open,
// and a label when you hover over it.
Item {
    id: root

    property string name
    property string desktopId      // e.g. "chromium" for chromium.desktop
    property string appId: desktopId  // the window's app id, to show the dot
    property string iconPath
    property color tint

    readonly property bool running: ToplevelManager.toplevels.values.some(t => t.appId.toLowerCase() === appId.toLowerCase())

    implicitWidth: 50
    implicitHeight: 64

    Rectangle {
        id: tile
        width: 50; height: 50; radius: 15
        anchors.horizontalCenter: parent.horizontalCenter
        y: mouse.containsMouse ? 2 : 6
        color: root.tint
        Behavior on y { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 400 } }

        Rectangle {   // soft highlight at the top edge
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
            height: parent.height / 2; radius: parent.radius
            color: Qt.rgba(1, 1, 1, 0.12)
        }

        Icon { anchors.centerIn: parent; path: root.iconPath; color: "white"; size: 24; stroke: 1.9 }
    }

    Rectangle {
        width: 5; height: 5; radius: 2.5
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 2 }
        color: Theme.ink
        visible: root.running
    }

    // Label above the tile on hover
    Rectangle {
        visible: mouse.containsMouse
        anchors { horizontalCenter: tile.horizontalCenter; bottom: tile.top; bottomMargin: 8 }
        width: label.implicitWidth + 16; height: 24; radius: 8
        color: Theme.ink
        Text {
            id: label
            anchors.centerIn: parent
            text: root.name
            color: "white"
            font { family: Theme.font; pixelSize: 12; weight: Font.Medium }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: tile
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            const entry = DesktopEntries.byId(root.desktopId);
            if (entry) entry.execute();
        }
    }
}
