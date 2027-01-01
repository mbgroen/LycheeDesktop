import QtQuick
import Quickshell
import Quickshell.Wayland

// One app in the shelf: its icon, a dot when it is open (a faint one when all its
// windows are minimised), the number of new messages (Badges), and a label when you hover over it.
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

    readonly property bool inFront: windows.some(t => t.activated && !t.minimized)

    readonly property int number: Badges.number(desktopId)
    readonly property string numberWords: Badges.words(desktopId)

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
    Behavior on shift { enabled: !root.dragging; NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
    z: dragging ? 10 : 0

    Item {
        id: tile
        width: 50; height: 50
        anchors.horizontalCenter: parent.horizontalCenter
        y: mouse.containsMouse || root.dragging ? 2 : 6
        Behavior on y { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }

        AppIcon {
            id: icon
            anchors.fill: parent
            size: 50
            desktopId: root.desktopId
            systemIcon: root.systemIcon
            label: root.name
        }
        CountBadge { count: root.number }
    }

    Rectangle {
        width: root.inFront ? 18 : 5; height: 5; radius: 2.5       // a wide one for the window in front
        Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 2 }
        color: root.inFront ? Theme.accentDark : Theme.ink
        opacity: root.allMinimised ? 0.35 : 1
        visible: root.running
    }

    DockLabel { shown: mouse.containsMouse && !root.dragging && !root.menuOpen; above: tile; text: root.name + (root.numberWords ? " · " + root.numberWords : "") }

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
    Accessible.name: numberWords ? name + ", " + numberWords : name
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
