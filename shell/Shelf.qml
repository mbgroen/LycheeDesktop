import QtQuick
import Quickshell
import Quickshell.Wayland

// The Dock at the bottom: the search button (Compass), the apps you keep there and the other open apps.
// Right click an app for its menu; drag an app to give it another place.
PanelWindow {
    id: root

    WlrLayershell.namespace: "lychee-shelf"
    anchors.bottom: true
    // The window is larger than the Dock, for the shadow around it
    readonly property int below: 14
    readonly property int beside: 24
    implicitWidth: shelf.width + 2 * beside
    implicitHeight: below + shelf.height + (menu.visible ? menu.height + 16 : 34)   // room for the hover label or the menu
    exclusiveZone: shelf.height + 2 * below
    color: "transparent"

    // Only the shelf itself catches the mouse, not the empty space above it.
    mask: Region { item: shelf; regions: [ Region { item: menu.visible ? menu : null } ] }
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None      // the keyboard stays in your window

    // The app ids of open windows that no pinned app matches, one per app
    readonly property var pinnedIds: {
        let out = [];
        for (const id of Apps.docked) out = out.concat(Apps.idsFor(id, ""));
        return out;
    }

    // Dragging an app to another place in the Dock: the others make room
    readonly property real step: 60          // a button and the space after it
    property int dragFrom: -1
    property real dragDx: 0
    readonly property int dragTo: dragFrom < 0 ? -1 : Math.max(0, Math.min(Apps.docked.length - 1, dragFrom + Math.round(dragDx / step)))
    function shiftFor(i) {
        if (dragFrom < 0) return 0;
        if (i === dragFrom) return dragDx;
        if (dragFrom < dragTo && i > dragFrom && i <= dragTo) return -step;
        if (dragFrom > dragTo && i >= dragTo && i < dragFrom) return step;
        return 0;
    }
    function drop(id) {
        const from = dragFrom, to = dragTo;
        dragFrom = -1; dragDx = 0;
        if (to !== from && to >= 0) Apps.moveTo(id, to);
    }

    // The menu of an app (right click)
    property var menuButton: null
    function openMenu(button) {
        menuButton = button;
        button.menuOpen = true;
        menuClose.interval = 2500;
        menuClose.restart();
    }
    function closeMenu() {
        if (menuButton) menuButton.menuOpen = false;
        menuButton = null;
    }
    Timer { id: menuClose; onTriggered: root.closeMenu() }
    readonly property var others: {
        const out = [], seen = [];
        for (const t of ToplevelManager.toplevels.values) {
            const key = (t.appId || "").toLowerCase();
            if (!key || pinnedIds.includes(key) || seen.includes(key)) continue;
            seen.push(key); out.push(t.appId);
        }
        return out;
    }

    Component.onCompleted: { ShellState.shelfWidth = Qt.binding(() => shelf.width); ShellState.shelfHeight = Qt.binding(() => shelf.height); }

    Shadow { target: shelf }
    Rectangle {
        id: shelf
        anchors { bottom: parent.bottom; bottomMargin: root.below; horizontalCenter: parent.horizontalCenter }
        width: content.implicitWidth + 30
        height: 74
        radius: height / 2
        color: Theme.glass
        border.color: Theme.glassBorder

        Row {
            id: content
            anchors.centerIn: parent
            spacing: 10

            // Opens Compass, where you can type at once
            Item {
                id: search
                width: 54; height: 64
                Accessible.role: Accessible.Button
                Accessible.name: I18n.tr("Search or browse apps")
                Accessible.onPressAction: ShellState.toggleCompass()
                Rectangle {
                    id: round
                    width: 54; height: 54; radius: height / 2
                    y: searchMouse.containsMouse ? 1 : 5
                    Behavior on y { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
                    color: searchMouse.containsMouse ? Theme.accentDeep : Theme.accent
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; path: Icons.search; size: 24; stroke: 2; color: "white" }
                }
                DockLabel { shown: searchMouse.containsMouse; above: round; text: I18n.tr("Search or browse apps") }
                MouseArea { id: searchMouse; anchors.fill: round; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleCompass() }
            }

            Rectangle { width: 1; height: 40; color: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.15); anchors.verticalCenter: parent.verticalCenter }

            Repeater {
                model: Apps.docked
                AppButton {
                    id: docButton
                    required property string modelData
                    required property int index
                    desktopId: modelData
                    name: Apps.info(modelData)?.name ?? DesktopEntries.byId(modelData)?.name ?? modelData
                    systemIcon: DesktopEntries.byId(modelData)?.icon ?? ""
                    draggable: true
                    shift: root.shiftFor(index)
                    onMenuRequested: root.openMenu(docButton)
                    onDragMoved: dx => { root.closeMenu(); root.dragFrom = index; root.dragDx = dx; }
                    onDropped: root.drop(modelData)
                }
            }

            // Apps that are open but not pinned, after a line
            Rectangle {
                visible: root.others.length > 0
                width: 1; height: 40; color: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.15); anchors.verticalCenter: parent.verticalCenter
            }
            Repeater {
                model: root.others
                AppButton {
                    id: openButton
                    required property string modelData
                    readonly property var entry: DesktopEntries.heuristicLookup(modelData)
                    readonly property var window: ToplevelManager.toplevels.values.find(t => t.appId === modelData)
                    appId: modelData
                    desktopId: entry ? entry.id : modelData
                    name: Apps.info(desktopId)?.name ?? (entry ? entry.name : (window ? window.title : modelData))
                    systemIcon: entry ? entry.icon : ""
                    onMenuRequested: root.openMenu(openButton)
                }
            }

            // The Wastebasket, when Settings puts it in the Dock
            Rectangle {
                visible: Apps.dockTrash
                width: 1; height: 40; color: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.15); anchors.verticalCenter: parent.verticalCenter
            }
            TrashButton {
                id: trashButton
                visible: Apps.dockTrash
                onMenuRequested: root.openMenu(trashButton)
            }
        }
    }

    // The menu above an app (keep it in the Dock or take it out, a new window,
    // close) or above the Wastebasket: the button gives its menuItems
    Shadow { target: menu; spread: 10 }
    Rectangle {
        id: menu
        visible: root.menuButton !== null
        readonly property var b: root.menuButton
        x: !b ? 0 : Math.max(0, Math.min(root.width - width, b.mapToItem(root.contentItem, b.width / 2, 0).x - width / 2))
        anchors { bottom: shelf.top; bottomMargin: 8 }
        // As wide as the longest line (measured, since the rows take their width from the menu)
        width: Math.max(180, (b ? b.menuItems : []).reduce((w, it) => Math.max(w, menuFont.advanceWidth(it.text)), 0) + 36)
        FontMetrics {
            id: menuFont
            font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.Medium }
        }
        height: items.implicitHeight + 12
        radius: Theme.radiusCard
        color: Theme.glassHover
        border.color: Theme.glassBorder

        HoverHandler { onHoveredChanged: { menuClose.interval = 700; if (hovered) menuClose.stop(); else menuClose.restart(); } }

        Column {
            id: items
            x: 6; y: 6
            width: parent.width - 12
            Repeater {
                model: menu.b ? menu.b.menuItems : []
                Rectangle {
                    required property var modelData
                    width: items.width
                    implicitWidth: itemText.implicitWidth + 24
                    height: 32
                    radius: Theme.radiusSmall
                    color: itemMouse.containsMouse ? Theme.accentSoft : "transparent"
                    Text {
                        id: itemText
                        x: 12; anchors.verticalCenter: parent.verticalCenter
                        text: parent.modelData.text
                        color: itemMouse.containsMouse ? Theme.accentDark : Theme.ink
                        font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.Medium }
                    }
                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { const f = parent.modelData.run; root.closeMenu(); f(); }
                    }
                }
            }
        }
    }
}
