import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "desktop-layout.js" as Layout

// The desktop icons: everything placed in the desktop folder appears here,
// in columns from the top-left; when they do not fit, the desktop scrolls sideways.
// An icon can be dragged to any place; from then on every icon stays where it is,
// until "Put the icons back in columns" in the right-click menu.
// A folder opens in Files (Nemo), an app launcher (.desktop) starts its app,
// another file opens with its default app (xdg-open).
// A single click selects, a double click or Enter opens, Escape deselects,
// F2 renames, Delete moves to the Wastebasket. A right click opens a menu
// (new folder or text file; open, rename, Wastebasket). Files can be dragged
// onto the desktop, and icons dragged off it.
PanelWindow {
    id: root

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "lychee-desktop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    // { kind: "folder" | "app" | "file", name, label, icon } for every entry in the desktop folder.
    // name is the file name; label and icon only for an app launcher (its Name= and Icon=).
    property var files: []
    readonly property var entries: (Apps.desktopTrash ? [trashEntry] : []).concat(files)
    // Forget a selection of things that are gone
    onEntriesChanged: {
        const names = entries.map(e => e.name);
        if (picked.some(n => !names.includes(n))) picked = picked.filter(n => names.includes(n));
    }
    // The names of the selected entries. Click selects one, Ctrl+click adds or removes one,
    // Shift+click selects everything from the last click, dragging over the empty desktop
    // draws a box around the ones to select, Ctrl+A selects all.
    property var picked: []
    property string lastPicked: ""     // where Shift+click counts from
    function isPicked(name) { return picked.includes(name); }
    function pickOnly(name) { picked = name ? [name] : []; lastPicked = name; }
    function pickToggle(name) {
        picked = isPicked(name) ? picked.filter(n => n !== name) : picked.concat([name]);
        lastPicked = name;
    }
    function pickRange(name) {
        const names = entries.map(e => e.name);
        const a = names.indexOf(lastPicked), b = names.indexOf(name);
        if (a < 0 || b < 0) { pickOnly(name); return; }
        picked = names.slice(Math.min(a, b), Math.max(a, b) + 1);
    }
    readonly property var pickedEntries: entries.filter(e => picked.includes(e.name))
    // Only real files and folders can be moved, renamed or thrown away (not the Wastebasket)
    readonly property var pickedFiles: pickedEntries.filter(e => e.kind !== "trash")

    // The Wastebasket as an icon, first on the desktop (Settings > Appearance).
    // Its name has a / in it, which no file name can have.
    readonly property var trashEntry: ({ kind: "trash", name: "/trash", label: I18n.tr("Wastebasket"), icon: "" })
    // The desktop folder has a name in the language of the OS (~/Bureaublad in Dutch),
    // so it comes from xdg-user-dir; until the first listing, the English name.
    property string desktopDir: Theme.home + "/Desktop"
    property string lastListing: ""

    // Room the top bar and the shelf need, so no icon hides behind them
    readonly property int topRoom: 64
    readonly property int bottomRoom: 130

    // ---- Where the icons are ----
    // ~/.config/lychee/desktop-icons.json: the place of every icon, by name. No file, or an
    // empty one: the columns. The places are only changed by dragging, so a smaller
    // screen moves the icons for as long as it is there (desktop-layout.js).
    property var saved: ({})
    property bool savedRead: false
    readonly property bool placed: Object.keys(saved).length > 0
    property var wanted: null        // where the next new icon goes: { x, y }
    readonly property var names: entries.map(e => e.name)
    readonly property var spots: flick.width > 200 && flick.height > 200
        ? Layout.place(names, saved, flick.width, flick.height, wanted) : ({})
    onSpotsChanged: Qt.callLater(keepNewcomers)

    FileView {
        id: placesFile
        path: Theme.home + "/.config/lychee/desktop-icons.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            let read = {};
            try { read = JSON.parse(text()) || {}; } catch (e) {}
            root.saved = read;
            root.savedRead = true;
        }
        onLoadFailed: { root.saved = ({}); root.savedRead = true; }
    }
    function keep(places) {
        saved = places;
        placesFile.setText(JSON.stringify(places, null, 2) + "\n");
    }
    // Once the icons have places of their own, a new one keeps the place it gets
    function keepNewcomers() {
        if (!visible || !placed || !savedRead || lastListing === "") return;
        const fresh = names.filter(n => !saved[n] && spots[n]);
        if (fresh.length === 0) return;
        const places = Object.assign({}, saved);
        const width = Layout.areaWidth(names.length, flick.width, flick.height);
        for (const n of fresh) places[n] = Layout.encode(spots[n].x, spots[n].y, width, flick.height);
        keep(places);
        wanted = null;
    }
    // A new or dropped file appears at this point of the desktop (only with free places)
    function want(x, y) {
        if (!placed) return;
        wanted = { x: x + flick.contentX - Layout.ICON_W / 2, y: y - topRoom - 30 };
        forgetWanted.restart();
    }
    Timer { id: forgetWanted; interval: 10000; onTriggered: root.wanted = null }

    // The icons being dragged, and where the pointer holds the one that was pressed
    property var dragging: []
    property var held: ({ name: "", x: 0, y: 0 })
    // Dropped on the desktop again at (x, y): the icons move there
    function moveIcons(x, y) {
        const from = spots[held.name];
        if (!from || dragging.length === 0) return;
        const places = Layout.move(names, saved, spots, dragging,
            x + flick.contentX - held.x - from.x, y - topRoom - held.y - from.y, flick.width, flick.height);
        for (const n in places)    // forget what is not on the desktop any more
            if (n !== "/trash" && !names.includes(n)) delete places[n];
        keep(places);
    }

    // Quickshell cannot list a directory itself, so ask the shell.
    // The first line is the desktop folder, then one line per entry, fields split by a tab:
    //   d <name>                    a folder (also a link to one)
    //   a <name> <Name=> <Icon=>    an app launcher, with its name in the OS language when it has one
    //   f <name>                    any other file
    // The glob skips hidden files and broken links, and sorts like the OS language does.
    // xdg-user-dir answers $HOME when no desktop folder is set: then use ~/Desktop,
    // so the home folder never fills the desktop.
    Process {
        id: lister
        command: ["sh", "-c",
            'd=$(xdg-user-dir DESKTOP 2>/dev/null); '
            + '{ [ -z "$d" ] || [ "$d" = "$HOME" ]; } && d="$HOME/Desktop"; '
            + 'echo "$d"; '
            + 'for f in "$d"/*; do '
            + '  [ -e "$f" ] || continue; n=${f##*/}; '
            + '  if [ -d "$f" ]; then printf "d\\t%s\\n" "$n"; '
            + '  elif [ "${n%.desktop}" != "$n" ]; then '
            + '    l=$(sed -n "s/^Name\\[$1\\]=//p" "$f" | head -n1); '
            + '    [ -n "$l" ] || l=$(sed -n "s/^Name=//p" "$f" | head -n1); '
            + '    i=$(sed -n "s/^Icon=//p" "$f" | head -n1); '
            + '    printf "a\\t%s\\t%s\\t%s\\n" "$n" "$l" "$i"; '
            + '  else printf "f\\t%s\\n" "$n"; fi; '
            + 'done',
            "sh", I18n.language]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text === root.lastListing) return;   // nothing changed: keep the icons as they are
                root.lastListing = text;
                const lines = text.split("\n");
                root.desktopDir = lines.shift() || (Theme.home + "/Desktop");
                const kinds = { d: "folder", a: "app", f: "file" };
                const list = [];
                for (const line of lines) {
                    const [k, name, label, icon] = line.split("\t");
                    if (!kinds[k] || !name) continue;
                    list.push({ kind: kinds[k], name, label: label || name.replace(/\.desktop$/, ""), icon: icon || "" });
                }
                // A new icon goes where it was asked for, not to the place
                // something else with that name had before
                if (root.wanted) {
                    const before = root.files.map(f => f.name);
                    const places = Object.assign({}, root.saved);
                    for (const f of list) if (!before.includes(f.name)) delete places[f.name];
                    root.saved = places;
                }
                root.files = list;
            }
        }
    }
    Component.onCompleted: lister.running = true

    // Look again every few seconds, so a file saved to or removed from the desktop shows up
    Timer {
        interval: 3000
        repeat: true
        running: root.visible
        onTriggered: if (!lister.running) lister.running = true
    }

    function open(entry) {
        const path = root.desktopDir + "/" + entry.name;
        if (entry.kind === "trash") Quickshell.execDetached(["nemo", "trash:///"]);
        else if (entry.kind === "folder") Quickshell.execDetached(["nemo", path]);
        else if (entry.kind === "app") Quickshell.execDetached(["gio", "launch", path]);
        else Quickshell.execDetached(["xdg-open", path]);
    }
    function look() { lookSoon.restart(); }
    // A file of the desktop as a file:// link, the way Files and other apps read dragged files
    function uriFor(name) {
        return "file://" + encodeURI(root.desktopDir + "/" + name).replace(/#/g, "%23").replace(/\?/g, "%3F");
    }
    Timer { id: lookSoon; interval: 300; onTriggered: if (!lister.running) lister.running = true }

    // ---- Changing what is on the desktop ----
    // Names and paths always go to the shell as arguments, never inside the command.

    // The name being renamed in place; "" is none
    property string renaming: ""

    // A new folder or text file with a free name ("New folder", "New folder 2" …),
    // which is then selected and renamed in place
    Process {
        id: creator
        stdout: StdioCollector {
            onStreamFinished: {
                const name = text.trim();
                if (!name) return;
                root.pickOnly(name);
                root.renaming = name;
                root.look();
            }
        }
    }
    function create(folder) {
        const base = folder ? I18n.tr("New folder") : I18n.tr("New text file");
        creator.command = ["sh", "-c",
            'n="$2$3"; i=2; while [ -e "$0/$n" ] || [ -L "$0/$n" ]; do n="$2 $i$3"; i=$((i+1)); done; '
            + 'if [ "$1" = folder ]; then mkdir -- "$0/$n"; else : > "$0/$n"; fi && echo "$n"',
            root.desktopDir, folder ? "folder" : "file", base, folder ? "" : ".txt"];
        creator.running = true;
    }

    // Rename in place; never over something that is already there (mv -n)
    function rename(oldName, newName) {
        root.renaming = "";
        desk.forceActiveFocus();
        newName = newName.trim();
        if (!newName || newName === oldName || newName.includes("/") || newName === "." || newName === "..") return;
        Quickshell.execDetached(["sh", "-c", '[ -e "$0/$2" ] || mv -n -- "$0/$1" "$0/$2"', root.desktopDir, oldName, newName]);
        // The new name takes over the place of the old one
        if (saved[oldName] && !names.includes(newName))
            keep(Object.assign({}, saved, { [newName]: saved[oldName] }));
        root.pickOnly(newName);
        root.look();
    }

    // Move files and folders of the desktop to the Wastebasket (never the Wastebasket itself)
    function toTrash(list) {
        const paths = list.filter(e => e.kind !== "trash").map(e => root.desktopDir + "/" + e.name);
        if (paths.length === 0) return;
        Quickshell.execDetached(["gio", "trash", "--"].concat(paths));
        root.pickOnly("");
        root.look();
        Trash.look();
    }

    // Files dropped on the desktop: moved here from the same disk, copied from another
    // one (a USB stick), or copied when the source asks for a copy (Ctrl).
    // A name that is already on the desktop gets a number ("photo 2.jpg"); nothing is overwritten.
    // Things that are already in the target stay where they are; a folder never goes into itself.
    // target is the desktop folder, or a folder on the desktop that things are dropped on.
    function receive(paths, copy, target) {
        Quickshell.execDetached(["sh", "-c",
            'd="$0"; mode="$1"; shift 2; '
            + 'for s in "$@"; do '
            + '  [ -e "$s" ] || continue; [ "$s" = "$d" ] && continue; [ "$(dirname -- "$s")" = "$d" ] && continue; '
            + '  case "$d/" in "$s"/*) continue ;; esac; '
            + '  b=${s##*/}; stem=$b; ext=; '
            + '  case "$b" in ?*.*) [ -d "$s" ] || { stem=${b%.*}; ext=.${b##*.}; } ;; esac; '
            + '  n=$b; i=2; while [ -e "$d/$n" ] || [ -L "$d/$n" ]; do n="$stem $i$ext"; i=$((i+1)); done; '
            + '  if [ "$mode" = move ] && [ "$(stat -c %d -- "$s")" = "$(stat -c %d -- "$d")" ]; '
            + '  then mv -n -- "$s" "$d/$n"; else cp -a -- "$s" "$d/$n"; fi; '
            + 'done',
            target || root.desktopDir, copy ? "copy" : "move", "--"].concat(paths));
        root.look();
    }

    // The right-click menu: for an icon, or for the empty desktop
    // A right click on a selected icon is for the whole selection; on another icon, for that one.
    property var menuTargets: []      // the entries the menu is for; empty is the desktop itself
    property point menuAt: Qt.point(0, 0)
    property bool menuOpen: false
    function openMenu(entry, x, y) {
        root.renaming = "";
        if (entry && !root.isPicked(entry.name)) root.pickOnly(entry.name);
        if (!entry) root.pickOnly("");
        root.menuTargets = entry ? root.pickedEntries : [];
        root.menuAt = Qt.point(x, y);
        root.menuOpen = true;
    }
    readonly property var menuItems: {
        const t = menuTargets;
        if (t.length === 1 && t[0].kind === "trash") return [
            { text: I18n.tr("Open the Wastebasket"), run: () => root.open(t[0]) },
            { text: I18n.tr("Empty the Wastebasket"), run: () => Trash.empty() }
        ];
        if (t.length > 0) return [
            { text: I18n.tr("Open"), run: () => t.forEach(e => root.open(e)) },
            { text: I18n.tr("Rename"), run: () => root.renaming = t[0].name, show: t.length === 1 },
            { text: I18n.tr("Move to the Wastebasket"), run: () => root.toTrash(t), show: t.some(e => e.kind !== "trash") }
        ].filter(x => x.show !== false);
        return desktopItems;
    }
    readonly property var desktopItems: [
        { text: I18n.tr("New folder"), run: () => { root.want(root.menuAt.x, root.menuAt.y); root.create(true); } },
        { text: I18n.tr("New text file"), run: () => { root.want(root.menuAt.x, root.menuAt.y); root.create(false); } },
        { text: I18n.tr("Open the desktop folder"), run: () => Quickshell.execDetached(["nemo", root.desktopDir]) },
        { text: I18n.tr("Put the icons back in columns"), run: () => root.keep({}), show: root.placed }
    ].filter(x => x.show !== false)

    // An Icons.* path that fits the kind of file, by its extension
    readonly property var fileIcons: ({
        camera: ["png", "jpg", "jpeg", "gif", "webp", "bmp", "svg", "tif", "tiff", "heic"],
        play: ["mp4", "mkv", "webm", "avi", "mov", "m4v", "mpg", "mpeg"],
        headphones: ["mp3", "ogg", "oga", "flac", "wav", "m4a", "aac", "opus"],
        code: ["py", "sh", "js", "ts", "c", "h", "cpp", "hpp", "rs", "go", "java", "qml", "html", "css", "json", "xml", "yaml", "yml", "toml", "ino"],
        download: ["zip", "tar", "gz", "tgz", "xz", "bz2", "7z", "rar", "deb", "img", "iso"]
    })
    function iconFor(entry) {
        if (entry.kind === "trash") return Icons.trash;
        if (entry.kind === "folder") return Icons.folder;
        const dot = entry.name.lastIndexOf(".");
        const ext = dot > 0 ? entry.name.slice(dot + 1).toLowerCase() : "";
        for (const icon in fileIcons)
            if (fileIcons[icon].includes(ext)) return Icons[icon];
        return Icons.note;
    }

    // Keys only reach an item that has focus, not the window itself
    Item {
        id: desk
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: { if (root.menuOpen) root.menuOpen = false; else root.pickOnly(""); }
        Keys.onReturnPressed: root.pickedEntries.forEach(e => root.open(e))
        Keys.onPressed: event => {
            if (event.key === Qt.Key_A && (event.modifiers & Qt.ControlModifier)) {
                root.picked = root.entries.map(e => e.name);
                event.accepted = true;
            } else if (event.key === Qt.Key_F2 && root.pickedFiles.length === 1) {
                root.renaming = root.pickedFiles[0].name;
                event.accepted = true;
            } else if (event.key === Qt.Key_Delete && root.pickedFiles.length > 0) {
                root.toTrash(root.pickedFiles);
                event.accepted = true;
            }
        }

        // Clicking the empty desktop deselects; a right click opens the desktop's menu
        function backgroundClick(m, area) {
            root.renaming = "";
            if (m.button === Qt.RightButton) {
                const p = area.mapToItem(desk, m.x, m.y);
                root.openMenu(null, p.x, p.y);
            } else {
                root.menuOpen = false;
                if (!(m.modifiers & Qt.ControlModifier)) root.pickOnly("");
            }
        }
        MouseArea {
            id: background
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: m => desk.backgroundClick(m, background)
        }

        // Files dragged from Files (or anywhere else) onto the desktop
        DropArea {
            id: dropZone
            anchors.fill: parent
            keys: ["text/uri-list", "application/x-lychee-desktop"]
            onDropped: d => {
                if (d.formats.includes("application/x-lychee-desktop")) {   // an icon of the desktop itself
                    root.moveIcons(d.x, d.y);
                    d.accept(Qt.MoveAction);
                    return;
                }
                const paths = d.urls.map(u => u.toString()).filter(u => u.startsWith("file://"))
                                    .map(u => decodeURIComponent(u.slice(7)));
                if (paths.length === 0) return;
                root.want(d.x, d.y);
                const copy = d.proposedAction === Qt.CopyAction;
                root.receive(paths, copy);
                d.accept(copy ? Qt.CopyAction : Qt.MoveAction);
            }
        }
        // A soft frame while something is dragged over the desktop
        Rectangle {
            anchors { fill: parent; topMargin: root.topRoom - 12; bottomMargin: root.bottomRoom - 12; leftMargin: 12; rightMargin: 12 }
            visible: dropZone.containsDrag && root.dragging.length === 0
            radius: Theme.radiusPanel
            color: "transparent"
            border.color: Theme.accent
            border.width: 2
        }

        // The right-click menu, in the style of the Dock's menu; it stays on the screen
        Shadow { target: menu; z: 10 }
        Rectangle {
            id: menu
            z: 10
            visible: root.menuOpen
            x: Math.max(8, Math.min(desk.width - width - 8, root.menuAt.x))
            y: Math.max(8, Math.min(desk.height - height - 8, root.menuAt.y))
            // As wide as the longest line (measured, since the rows take their width from the menu)
            width: Math.max(180, root.menuItems.reduce((w, it) => Math.max(w, menuFont.advanceWidth(it.text)), 0) + 36)
            FontMetrics {
                id: menuFont
                font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.Medium }
            }
            height: menuColumn.implicitHeight + 12
            radius: Theme.radiusCard
            color: Theme.glassHover
            border.color: Theme.glassBorder

            Column {
                id: menuColumn
                x: 6; y: 6
                width: parent.width - 12
                Repeater {
                    model: root.menuOpen ? root.menuItems : []
                    Rectangle {
                        required property var modelData
                        width: menuColumn.width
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
                            onClicked: {
                                const run = parent.modelData.run;
                                root.menuOpen = false;
                                run();
                            }
                        }
                    }
                }
            }
        }

        Flickable {
            id: flick
            anchors { fill: parent; topMargin: root.topRoom; bottomMargin: root.bottomRoom }
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            // Dragging over the desktop draws the selection box, so the desktop
            // scrolls sideways with the mouse wheel instead of by dragging
            interactive: false
            contentWidth: Object.values(root.spots).reduce((w, p) => Math.max(w, p.x + Layout.ICON_W + Layout.LEFT), width)
            contentHeight: height
            clip: true

            WheelHandler {
                enabled: flick.contentWidth > flick.width
                onWheel: e => {
                    const delta = e.angleDelta.y !== 0 ? e.angleDelta.y : e.angleDelta.x;
                    flick.contentX = Math.max(0, Math.min(flick.contentWidth - flick.width, flick.contentX - delta));
                }
            }

            // Clicking between the icons works like the empty desktop;
            // dragging there draws a box and selects the icons it touches (with Ctrl: adds them)
            MouseArea {
                id: between
                width: Math.max(flick.width, flick.contentWidth)
                height: flick.height
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                property point start
                property bool boxing: false
                property bool wasBoxing: false
                property var before: []
                onPressed: m => {
                    start = Qt.point(m.x, m.y);
                    boxing = false;
                    wasBoxing = false;
                    before = (m.modifiers & Qt.ControlModifier) ? root.picked : [];
                }
                onPositionChanged: m => {
                    if (!(m.buttons & Qt.LeftButton)) return;
                    if (!boxing && Math.abs(m.x - start.x) + Math.abs(m.y - start.y) < 6) return;
                    boxing = true;
                    root.menuOpen = false;
                    root.renaming = "";
                    box.x = Math.min(start.x, m.x); box.y = Math.min(start.y, m.y);
                    box.width = Math.abs(m.x - start.x); box.height = Math.abs(m.y - start.y);
                    const inBox = [];
                    for (let i = 0; i < icons.count; i++) {
                        const it = icons.itemAt(i);
                        if (it && it.x < box.x + box.width && it.x + it.width > box.x
                               && it.y < box.y + box.height && it.y + it.height > box.y)
                            inBox.push(it.modelData.name);
                    }
                    root.picked = before.concat(inBox.filter(n => !before.includes(n)));
                }
                onReleased: { wasBoxing = boxing; boxing = false; }
                onClicked: m => { if (!wasBoxing) desk.backgroundClick(m, between); }
            }
            Rectangle {
                id: box
                z: 5
                visible: between.boxing
                radius: 4
                color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                border.color: Theme.accent
            }

            Item {
                Repeater {
                    id: icons
                    model: root.entries

                    // An Item, not a Column: the click area and the drag fill the whole icon
                    Item {
                        id: item
                        required property var modelData
                        readonly property bool isSelected: root.isPicked(modelData.name)
                        readonly property bool canTake: modelData.kind === "trash" || modelData.kind === "folder"
                        readonly property bool isRenaming: root.renaming === modelData.name
                        readonly property var spot: root.spots[modelData.name]
                        x: spot ? spot.x : 0
                        y: spot ? spot.y : 0
                        visible: !!spot
                        width: 88
                        height: 92

                        Rectangle {
                            width: 88
                            height: 60
                            radius: Theme.radiusControl
                            color: item.isSelected || itemDrop.containsDrag ? Theme.accentSoft
                                 : (mouse.containsMouse ? Theme.glass : "transparent")
                            border.color: itemDrop.containsDrag ? Theme.accent : "transparent"
                            border.width: 2
                            Behavior on color { ColorAnimation { duration: Theme.fast } }

                            // An app launcher shows the app's own icon, like in the shelf
                            AppIcon {
                                anchors.centerIn: parent
                                visible: item.modelData.kind === "app"
                                desktopId: item.modelData.name.replace(/\.desktop$/, "")
                                systemIcon: item.modelData.icon
                                label: item.modelData.label
                                size: 44
                            }
                            FileIcon {
                                anchors.centerIn: parent
                                visible: item.modelData.kind !== "app"
                                kind: item.modelData.kind === "trash" || item.modelData.kind === "folder" ? item.modelData.kind : "file"
                                glyph: root.iconFor(item.modelData)
                                full: Trash.full
                                size: 48
                            }
                        }

                        // The name sits on a small glass label, so it stays readable on any wallpaper.
                        // It may reach a little into the space between the icons, so a word
                        // like "Wastebasket" fits whole.
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 64
                            width: item.isRenaming ? parent.width : Math.min(parent.width + 16, label.contentWidth + 12)
                            height: label.implicitHeight + 4
                            radius: 6
                            color: item.isRenaming ? Theme.card : (item.isSelected ? Theme.accentSoft : Theme.glass)
                            border.color: item.isRenaming ? Theme.accent : "transparent"

                            // Renaming in place: Enter keeps the new name, Escape or clicking away keeps the old one.
                            // The name is selected without its extension, so typing keeps ".txt".
                            TextInput {
                                id: nameField
                                visible: item.isRenaming
                                anchors { fill: parent; leftMargin: 6; rightMargin: 6 }
                                verticalAlignment: TextInput.AlignVCenter
                                horizontalAlignment: TextInput.AlignHCenter
                                clip: true
                                font: label.font
                                color: Theme.ink
                                selectionColor: Theme.accent
                                selectedTextColor: "white"
                                function begin() {
                                    text = item.modelData.name;
                                    const dot = item.modelData.kind === "folder" ? -1 : text.lastIndexOf(".");
                                    select(0, dot > 0 ? dot : text.length);
                                    forceActiveFocus();
                                }
                                onVisibleChanged: if (visible) begin()
                                // A new folder or file is renamed before its icon exists:
                                // then the field starts when the icon appears, ready for typing
                                Component.onCompleted: if (visible) Qt.callLater(begin)
                                Keys.onReturnPressed: root.rename(item.modelData.name, text)
                                Keys.onEnterPressed: root.rename(item.modelData.name, text)
                                Keys.onEscapePressed: { root.renaming = ""; desk.forceActiveFocus(); }
                                onActiveFocusChanged: if (!activeFocus && item.isRenaming) root.renaming = ""
                            }

                            Text {
                                id: label
                                visible: !item.isRenaming
                                anchors.centerIn: parent
                                width: Math.min(implicitWidth, item.width + 6)
                                horizontalAlignment: Text.AlignHCenter
                                // A long name gets a second line, when there is room for it
                                wrapMode: Text.Wrap
                                maximumLineCount: Theme.textScale > 1.15 ? 1 : 2
                                elide: Text.ElideRight
                                text: item.modelData.label
                                font { family: Theme.font; pixelSize: Theme.textHint }
                                color: item.isSelected ? Theme.accentDark : Theme.ink
                            }
                        }

                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            enabled: !item.isRenaming
                            // Dragging an icon takes the file along (with the rest of the selection):
                            // to Files, to another app, to a folder or the Wastebasket on the desktop or in the Dock
                            drag.target: dragProxy
                            // Pressing an icon that is not selected selects it, so a drag takes that one
                            onPressed: m => {
                                if (m.button === Qt.LeftButton) {
                                    root.held = { name: item.modelData.name, x: m.x, y: m.y };
                                    // The picture that goes along with the pointer
                                    dragProxy.Drag.hotSpot = Qt.point(m.x, m.y);
                                    item.grabToImage(r => dragProxy.Drag.imageSource = r.url);
                                }
                                if (m.button === Qt.LeftButton && !(m.modifiers & (Qt.ControlModifier | Qt.ShiftModifier))
                                        && !item.isSelected)
                                    root.pickOnly(item.modelData.name);
                            }
                            onClicked: m => {
                                if (m.button === Qt.RightButton) {
                                    const p = mouse.mapToItem(desk, m.x, m.y);
                                    root.openMenu(item.modelData, p.x, p.y);
                                } else {
                                    root.menuOpen = false;
                                    root.renaming = "";
                                    if (m.modifiers & Qt.ControlModifier) root.pickToggle(item.modelData.name);
                                    else if (m.modifiers & Qt.ShiftModifier) root.pickRange(item.modelData.name);
                                    else root.pickOnly(item.modelData.name);
                                }
                            }
                            onDoubleClicked: m => { if (m.button === Qt.LeftButton) root.open(item.modelData); }
                        }

                        // What is dragged: the file itself, as a link other apps understand,
                        // and a mark that tells the desktop it is one of its own icons
                        Item {
                            id: dragProxy
                            width: 1; height: 1
                            Drag.active: mouse.drag.active
                            Drag.dragType: Drag.Automatic
                            Drag.supportedActions: Qt.MoveAction | Qt.CopyAction
                            readonly property var taken: item.isSelected ? root.picked : [item.modelData.name]
                            readonly property var takenFiles: taken.filter(n => n !== "/trash")
                            Drag.mimeData: takenFiles.length === 0 ? ({ "application/x-lychee-desktop": "1" })
                                : ({ "application/x-lychee-desktop": "1",
                                     "text/uri-list": takenFiles.map(n => root.uriFor(n) + "\r\n").join("") })
                            Drag.onDragStarted: root.dragging = taken
                            Drag.onDragFinished: {
                                dragProxy.x = 0; dragProxy.y = 0;
                                root.dragging = [];
                                root.look(); Trash.look();
                            }
                        }

                        // Files dropped on the Wastebasket go into it; on a folder, into that folder
                        DropArea {
                            id: itemDrop
                            anchors.fill: parent
                            // Not one that is being dragged itself: that one just moves
                            enabled: item.canTake && !root.dragging.includes(item.modelData.name)
                            keys: ["text/uri-list"]
                            onDropped: d => {
                                const paths = d.urls.map(u => u.toString()).filter(u => u.startsWith("file://"))
                                                    .map(u => decodeURIComponent(u.slice(7)));
                                if (paths.length === 0) return;
                                if (item.modelData.kind === "trash") {
                                    Quickshell.execDetached(["gio", "trash", "--"].concat(paths));
                                    root.pickOnly("");
                                    root.look();
                                    Trash.look();
                                    d.accept(Qt.MoveAction);
                                } else {
                                    const copy = d.proposedAction === Qt.CopyAction;
                                    root.receive(paths, copy, root.desktopDir + "/" + item.modelData.name);
                                    d.accept(copy ? Qt.CopyAction : Qt.MoveAction);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
