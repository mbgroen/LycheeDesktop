import QtQuick
import Quickshell
import Quickshell.Wayland

// One app in the shelf: its icon, a dot when it is open (a faint one when all its
// windows are minimised), and a label when you hover over it.
// Click: start the app, or bring its window back; click the window that is in
// front to minimise it. Middle click: always a new window. Right click: a menu
// (the Shelf shows it). Drag: change the order of the Dock (the Shelf moves it).
Item {
    id: root

    property string name
    property string desktopId      // e.g. "chromium" for chromium.desktop
    property string appId: ""      // the window's app id, if it differs from the names below
    property string systemIcon: "" // the app's own icon, for apps Lychee Desktop does not know

    readonly property var ids: Apps.idsFor(desktopId, appId)
    readonly property var windows: ToplevelManager.toplevels.values.filter(t => ids.includes((t.appId || "").toLowerCase()))
    readonly property bool running: windows.length > 0
    readonly property bool allMinimised: running && windows.every(t => t.minimized)

    implicitWidth: 50
    implicitHeight: 64

    property bool draggable: false
    property real shift: 0                 // moved sideways while you drag (this one or another)
    property bool dragging: false
    property bool menuOpen: false
    signal menuRequested()
    signal dragMoved(real dx)
    signal dropped()
    transform: Translate { x: root.shift }
    Behavior on shift { enabled: !root.dragging; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    z: dragging ? 10 : 0

    Item {
        id: tile
        width: 50; height: 50
        anchors.horizontalCenter: parent.horizontalCenter
        y: mouse.containsMouse || root.dragging ? 2 : 6
        Behavior on y { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

        AppIcon {
            id: icon
            anchors.fill: parent
            size: 50
            desktopId: root.desktopId
            systemIcon: root.systemIcon
            label: root.name
        }
        Rectangle {   // soft highlight at the top edge of our own tiles
            visible: icon.known !== null
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
            height: parent.height / 2; radius: 15
            color: Qt.rgba(1, 1, 1, 0.12)
        }
    }

    Rectangle {
        width: 5; height: 5; radius: 2.5
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 2 }
        color: Theme.ink
        opacity: root.allMinimised ? 0.35 : 1
        visible: root.running
    }

    // Label above the tile on hover
    Rectangle {
        visible: mouse.containsMouse && !root.dragging && !root.menuOpen
        anchors { horizontalCenter: tile.horizontalCenter; bottom: tile.top; bottomMargin: 8 }
        width: label.implicitWidth + 16; height: 24; radius: 8
        color: Theme.glassHover              // glass, like the top bar (see Theme.labelInk)
        border.color: Theme.glassBorder
        Text {
            id: label
            anchors.centerIn: parent
            text: root.name
            color: Theme.labelInk
            font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.Medium }
        }
    }

    function launch() {
        const entry = DesktopEntries.byId(root.desktopId) ?? DesktopEntries.heuristicLookup(root.desktopId);
        Apps.launch(entry);
    }
    // Start the app, or bring its windows back; minimise the one that is in front
    function press() {
        if (!running) { launch(); return; }
        const front = windows.find(t => t.activated && !t.minimized);
        if (front) { front.minimized = true; return; }
        for (const t of windows) if (t.minimized) t.minimized = false;
        windows[0].activate();
    }
    Accessible.role: Accessible.Button
    Accessible.name: name
    Accessible.onPressAction: press()
    function closeAll() { for (const t of root.windows) t.close(); }

    // The menu the Dock shows for this app (right click)
    readonly property bool docked: Apps.isDocked(desktopId)
    readonly property var menuItems: [
        { text: docked ? I18n.tr("Remove from the Dock") : I18n.tr("Keep in the Dock"),
          run: () => { if (Apps.isDocked(root.desktopId)) Apps.undock(root.desktopId); else Apps.dock(root.desktopId); } },
        { text: I18n.tr("New window"), run: () => root.launch(), show: running },
        { text: windows.length > 1 ? I18n.tr("Close all windows") : I18n.tr("Close"), run: () => root.closeAll(), show: running }
    ].filter(x => x.show !== false)

    MouseArea {
        id: mouse
        anchors.fill: tile
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: root.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        property real pressX: 0
        property bool moved: false
        function sceneX(m) { return mapToItem(null, m.x, m.y).x; }
        onPressed: m => { pressX = sceneX(m); moved = false; }
        onPositionChanged: m => {
            if (!root.draggable || !(m.buttons & Qt.LeftButton)) return;
            const dx = sceneX(m) - pressX;
            if (!root.dragging && Math.abs(dx) < 8) return;
            moved = true;
            root.dragging = true;
            root.dragMoved(dx);
        }
        onReleased: m => {
            if (root.dragging) { root.dragging = false; root.dropped(); }
        }
        onClicked: m => {
            if (moved) return;                       // that was a drag
            if (m.button === Qt.RightButton) { root.menuRequested(); return; }
            if (m.button === Qt.MiddleButton) root.launch(); else root.press();
        }
    }
}
