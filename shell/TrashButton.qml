import QtQuick
import Quickshell

// The Wastebasket at the end of the Dock (Settings > Appearance turns it on).
// Click: open it in Files. Right click: open or empty it. Drop files on it to
// move them to the Wastebasket.
Item {
    id: root

    property bool menuOpen: false
    signal menuRequested()

    implicitWidth: 50
    implicitHeight: 64

    function open() { Quickshell.execDetached(["nemo", "trash:///"]); }
    Accessible.role: Accessible.Button
    Accessible.name: I18n.tr("Wastebasket")
    Accessible.onPressAction: open()

    readonly property var menuItems: [
        { text: I18n.tr("Open the Wastebasket"), run: () => root.open() },
        { text: I18n.tr("Empty the Wastebasket"), run: () => Trash.empty(), show: Trash.full }
    ].filter(x => x.show !== false)

    Rectangle {
        id: tile
        width: 50; height: 50; radius: Theme.radiusCard
        anchors.horizontalCenter: parent.horizontalCenter
        y: mouse.containsMouse || drop.containsDrag ? 2 : 6
        Behavior on y { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
        color: drop.containsDrag ? Theme.accentSoft : Theme.faint
        border.color: drop.containsDrag ? Theme.accent : "transparent"
        border.width: 2
        Icon { anchors.centerIn: parent; path: Trash.full ? Icons.trashFull : Icons.trash; color: drop.containsDrag ? Theme.accentDark : Theme.ink; size: 24; stroke: 1.9 }
        Rectangle {   // something in it: a small badge
            visible: Trash.full
            anchors { right: parent.right; top: parent.top; margins: -3 }
            width: Math.max(18, badge.implicitWidth + 8); height: 18; radius: Theme.radiusSmall
            color: Theme.accent
            Text {
                id: badge
                anchors.centerIn: parent
                text: Trash.count > 99 ? "99+" : Trash.count
                color: "white"
                font { family: Theme.font; pixelSize: Theme.textSmall; weight: Font.Bold }
            }
        }
    }

    // Label above the tile on hover
    Rectangle {
        visible: mouse.containsMouse && !root.menuOpen
        anchors { horizontalCenter: tile.horizontalCenter; bottom: tile.top; bottomMargin: 8 }
        width: label.implicitWidth + 16; height: 24; radius: Theme.radiusSmall
        color: Theme.glassHover
        border.color: Theme.glassBorder
        Text {
            id: label
            anchors.centerIn: parent
            text: I18n.tr("Wastebasket")
            color: Theme.labelInk
            font { family: Theme.font; pixelSize: Theme.textHint; weight: Font.Medium }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: tile
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: m => { if (m.button === Qt.RightButton) root.menuRequested(); else root.open(); }
    }

    // Files dragged from Files onto the Wastebasket go into it
    DropArea {
        id: drop
        anchors.fill: tile
        keys: ["text/uri-list"]
        onDropped: d => {
            const uris = d.urls.map(u => u.toString()).filter(u => u.startsWith("file:"));
            if (uris.length === 0) return;
            Quickshell.execDetached(["gio", "trash"].concat(uris));
            d.accept(Qt.MoveAction);
            Trash.look();
        }
    }
}
