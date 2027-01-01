import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Window
import "../../common/qml"
import "Icons.js" as Icons

// Photos: the parts of the library and the albums on the left, the photos on the right. One photo
// (Viewer) and editing (Editor) lie over it. Texts use qsTr(); the translations are in ../i18n and
// ../../common/i18n.
AppWindow {
    id: win

    width: 1120
    height: 740
    minimumWidth: 820
    minimumHeight: 540
    visible: true
    title: qsTr("Photos")

    readonly property var icons: Icons
    property string page: photos.page               // also import and folders, which are no list of photos
    readonly property bool listing: page !== "import" && page !== "folders"
    readonly property var album: page.startsWith("album:") ? photos.albums.find(a => a.id === page.slice(6)) ?? null : null
    property int before: Window.Windowed

    function choose(key) {
        page = key;
        field.text = "";
        searchSoon.stop();
        if (listing) { photos.show(key); grid.toTop(); }
        if (key === "import") bring.look();
    }
    function look(i) { viewer.show(i); viewer.forceActiveFocus(); }
    function edit(path) { editing.start(path); }
    function wholeScreen() {
        if (visibility === Window.FullScreen) visibility = before; else { before = visibility; visibility = Window.FullScreen; }
        viewer.forceActiveFocus();
    }
    function askTrash(i) {
        const n = i >= 0 ? 1 : photos.chosen;
        if (!n) return;
        ask.ask({ title: n === 1 ? qsTr("Delete this?") : qsTr("Delete these %1?").arg(n), text: qsTr("It goes to the Wastebasket, so you can get it back."), button: qsTr("Delete"), done: () => photos.trash(i) });
    }

    function undoTrash() {
        photos.undoTrash();
        if (viewer.open) viewer.forceActiveFocus(); else grid.forceActiveFocus();
    }
    // Ctrl+Z, from wherever in the window; a text field keeps it for itself
    function undoKey(e) { if (e.matches(StandardKey.Undo) && photos.canUndo) { undoTrash(); e.accepted = true; } }

    Component.onCompleted: { if (firstPhoto >= 0) look(firstPhoto); else grid.forceActiveFocus(); }
    onClosing: close => { if (editing.open && editor.different && !editor.busy) { close.accepted = false; editing.leave(); } }

    Connections { target: photos; function onSaid(t) { toast.say(t); } function onFailed(t) { toast.say(t, true); } function onChanged() { if (win.listing) win.page = photos.page; }
        function onDeleted(t, bad, undo) { toast.say(t, bad, undo ? { label: qsTr("Undo"), run: () => win.undoTrash() } : null); }
    }
    Connections { target: bring; function onSaid(t) { toast.say(t); } function onFailed(t) { toast.say(t, true); } function onDone() { win.choose("all"); } }
    Shortcut { sequence: "Ctrl+F"; enabled: win.listing && !viewer.open; onActivated: field.forceActiveFocus() }

    Item {
        id: library
        anchors.fill: parent
        visible: !viewer.open
        enabled: !ask.visible
        Keys.onPressed: e => win.undoKey(e)

        // ---- the list on the left -------------------------------------------------------
        Flickable {
            id: side
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; leftMargin: 14; topMargin: 14; bottomMargin: 18 }
            width: Math.min(300, Math.round(220 * Math.max(1, theme.textScale)))
            contentHeight: sideCol.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Basic.ScrollBar.vertical: ScrollLine { flick: side; gap: 2 }
            Column {
                id: sideCol
                width: parent.width
                spacing: 2

                component Entry: Rectangle {
                    id: entry
                    property string key
                    property string label
                    property string icon
                    readonly property bool there: win.page === key
                    objectName: "page-" + key
                    width: sideCol.width
                    height: theme.heightControl
                    radius: theme.radiusControl
                    activeFocusOnTab: true
                    onActiveFocusChanged: if (activeFocus) {
                        if (y < side.contentY) side.contentY = y;
                        else if (y + height > side.contentY + side.height) side.contentY = y + height - side.height;
                    }
                    Accessible.role: Accessible.PageTab
                    Accessible.name: entry.label
                    Accessible.selected: there
                    Accessible.onPressAction: win.choose(entry.key)
                    Keys.onSpacePressed: win.choose(entry.key)
                    Keys.onReturnPressed: win.choose(entry.key)
                    FocusRing { anchors.margins: 0 }
                    color: there ? theme.soft : area.containsMouse ? theme.field : "transparent"
                    Icon { id: mark; x: 12; anchors.verticalCenter: parent.verticalCenter; path: entry.icon; size: 17; color: entry.there ? theme.dark : theme.muted }
                    Text {
                        anchors { left: mark.right; leftMargin: 11; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideRight
                        text: entry.label
                        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: entry.there ? Font.DemiBold : Font.Normal
                        color: entry.there ? theme.dark : theme.ink
                    }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.choose(entry.key) }
                }
                component Group: Text {
                    width: sideCol.width
                    leftPadding: 12; topPadding: 16; bottomPadding: 6
                    font.family: "Inter"; font.pixelSize: theme.textSmall; font.weight: Font.DemiBold; font.letterSpacing: 0.6
                    color: theme.muted
                }

                Entry { key: "all"; label: qsTr("All photos"); icon: win.icons.photos }
                Entry { key: "favourites"; label: qsTr("Favourites"); icon: win.icons.heart }
                Entry { key: "videos"; label: qsTr("Videos"); icon: win.icons.video }
                Group { text: qsTr("Albums").toUpperCase() }
                Repeater {
                    model: photos.albums
                    Entry { required property var modelData; key: "album:" + modelData.id; label: modelData.name; icon: win.icons.album }
                }
                Rectangle {
                    id: fresh
                    objectName: "newAlbum"
                    function go() { ask.ask({ title: qsTr("New album"), button: qsTr("Make"), name: "", done: name => { photos.newAlbum(name, -2); win.page = photos.page; } }); }
                    width: sideCol.width; height: theme.heightControl; radius: theme.radiusControl
                    color: freshArea.containsMouse ? theme.field : "transparent"
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("New album…")
                    Accessible.onPressAction: go()
                    Keys.onSpacePressed: go()
                    Keys.onReturnPressed: go()
                    FocusRing { anchors.margins: 0 }
                    Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; path: win.icons.plus; size: 17; color: theme.muted }
                    Text { x: 40; width: parent.width - 50; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: qsTr("New album…"); font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted }
                    MouseArea { id: freshArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: fresh.go() }
                }
                Group { text: qsTr("Library").toUpperCase() }
                Entry { key: "import"; label: qsTr("Import"); icon: win.icons.bring }
                Entry { key: "folders"; label: qsTr("Folders"); icon: win.icons.folder }
            }
        }

        // ---- the chosen page --------------------------------------------------------------
        Rectangle {
            id: main
            anchors { left: side.right; leftMargin: 18; right: parent.right; top: parent.top; bottom: parent.bottom; rightMargin: 18; topMargin: 8; bottomMargin: 18 }
            radius: theme.radiusPanel
            color: theme.card
            border.color: theme.line
            clip: true

            Item {
                id: head
                x: 24; y: 16
                width: parent.width - 46; height: theme.heightControl
                Text {
                    id: title
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, parent.width - help.width - (search.visible ? 172 : 0) - (ours.visible ? ours.width + 12 : 0) - 24)
                    elide: Text.ElideRight
                    text: win.album ? win.album.name : ({ all: qsTr("All photos"), favourites: qsTr("Favourites"), videos: qsTr("Videos"), "import": qsTr("Import"), folders: qsTr("Folders") })[win.page] ?? qsTr("Opened photos")
                    font.family: "Inter"; font.pixelSize: theme.textTitle; font.weight: Font.Bold; color: theme.ink
                    Accessible.role: Accessible.Heading; Accessible.name: text
                }
                Row {
                    id: ours
                    visible: win.album !== null
                    anchors { left: title.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    RoundBtn {
                        objectName: "renameAlbum"; label: qsTr("Rename the album"); icon: win.icons.pencil
                        onClicked: { const a = win.album; ask.ask({ title: qsTr("Rename the album"), button: qsTr("Rename"), name: a.name, done: name => photos.renameAlbum(a.id, name) }); }
                    }
                    RoundBtn {
                        objectName: "deleteAlbum"; label: qsTr("Delete the album"); icon: win.icons.trash
                        onClicked: { const a = win.album; ask.ask({ title: qsTr("Delete the album %1?").arg(a.name), text: qsTr("The photos stay in the library."), button: qsTr("Delete"), done: () => { photos.deleteAlbum(a.id); win.choose("all"); } }); }
                    }
                }
                HelpButton { id: help; anchors { right: parent.right; verticalCenter: parent.verticalCenter } page: win.listing ? "library" : win.page }
                Rectangle {
                    id: search
                    visible: win.listing && win.page !== "outside"
                    anchors { right: help.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    width: Math.max(150, Math.min(300, parent.width - title.implicitWidth - help.width - (ours.visible ? ours.width : 0) - 60))
                    height: theme.heightControl; radius: theme.radiusControl
                    color: theme.field
                    border.color: field.activeFocus ? theme.accent : "transparent"; border.width: 1.5
                    FocusRing { control: field; anchors.fill: parent; radius: parent.radius + 3 }
                    Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 16; color: theme.muted; path: win.icons.search }
                    TextInput {
                        id: field
                        objectName: "search"
                        EditMenu { area: search }
                        anchors { left: parent.left; leftMargin: 36; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
                        selectionColor: theme.soft; selectedTextColor: theme.ink
                        clip: true
                        activeFocusOnTab: true
                        Accessible.role: Accessible.EditableText
                        Accessible.name: hint.text
                        onTextChanged: searchSoon.restart()
                        Keys.onEscapePressed: text = ""
                        Keys.onDownPressed: grid.forceActiveFocus()
                        Text { id: hint; visible: field.text === ""; text: qsTr("Name, album or date"); width: field.width; elide: Text.ElideRight; color: theme.muted; font: field.font }
                    }
                    Timer { id: searchSoon; interval: 200; onTriggered: { if (win.listing) { photos.search(field.text); grid.toTop(); } } }
                }
            }

            Item {
                anchors { left: parent.left; leftMargin: 24; right: parent.right; rightMargin: 8; top: head.bottom; topMargin: 12; bottom: parent.bottom; bottomMargin: 14 }
                PhotoGrid {
                    id: grid
                    anchors { fill: parent; bottomMargin: chosenBar.visible ? chosenBar.height + 10 : 0 }
                    visible: win.listing && photos.count > 0
                    onOpened: i => win.look(i)
                    onMenu: (i, at, x, y, keys) => photoMenu.show(i, at, x, y, false, keys)
                }
                ImportPage { anchors { fill: parent; rightMargin: 16 } visible: win.page === "import" }
                FoldersPage { anchors { fill: parent; rightMargin: 16 } visible: win.page === "folders" }

                Column {            // nothing to show
                    objectName: "nothing"
                    visible: win.listing && photos.count === 0
                    anchors.centerIn: parent
                    width: Math.min(420, parent.width - 40)
                    spacing: 14
                    IconTile { anchors.horizontalCenter: parent.horizontalCenter; size: 64; tint: "#D9822F"; path: win.page === "favourites" ? win.icons.heart : win.album ? win.icons.album : win.icons.photos }
                    Text {
                        width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                        text: photos.query.trim() !== "" ? qsTr("Nothing found for “%1”").arg(photos.query.trim())
                            : photos.scanning && photos.total === 0 ? qsTr("Looking for photos…")
                            : win.page === "favourites" ? qsTr("No favourites yet") : win.album ? qsTr("This album is empty")
                            : win.page === "videos" ? qsTr("No videos yet") : qsTr("No photos yet")
                        font.family: "Inter"; font.pixelSize: theme.textTitle; font.weight: Font.Bold; color: theme.ink
                        Accessible.role: Accessible.Heading; Accessible.name: text
                    }
                    Text {
                        visible: text !== "" && !(photos.scanning && photos.total === 0)
                        width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                        text: photos.query.trim() !== "" ? qsTr("Try a part of the name, an album, a month or a year.")
                            : win.page === "favourites" ? qsTr("Open a photo and click the heart.")
                            : win.album ? qsTr("Choose photos in All photos and add them to this album.")
                            : qsTr("Photos in the folder Pictures and videos in Videos show here by themselves, also those of Camera Studio.")
                        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
                        Accessible.role: Accessible.StaticText; Accessible.name: text
                    }
                    Btn { visible: win.page === "all" && photos.total === 0 && !photos.scanning; anchors.horizontalCenter: parent.horizontalCenter; label: qsTr("Import"); primary: true; onClicked: win.choose("import") }
                }

                // ---- what to do with the chosen ones -------------------------------------------
                Rectangle {
                    id: chosenBar
                    objectName: "chosenBar"
                    visible: win.listing && photos.chosen > 0
                    anchors { left: parent.left; right: parent.right; rightMargin: 16; bottom: parent.bottom }
                    height: 56
                    radius: theme.radiusCard
                    color: theme.soft
                    Text {
                        anchors { left: parent.left; leftMargin: 18; right: actions.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideRight
                        text: qsTr("Chosen: %1").arg(photos.chosen)
                        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.dark
                        Accessible.role: Accessible.StaticText; Accessible.name: text
                    }
                    Row {
                        id: actions
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        spacing: 4
                        RoundBtn { objectName: "chosenFavourite"; visible: win.page !== "outside"; label: qsTr("Favourite"); icon: win.icons.heart; onClicked: photos.favourite(-1) }
                        RoundBtn { id: many; objectName: "chosenAlbum"; visible: win.page !== "outside"; label: qsTr("Add to an album"); icon: win.icons.album; onClicked: albumMenu.openFor(-1, many) }
                        SmallBtn { objectName: "takeOut"; visible: win.album !== null; anchors.verticalCenter: parent.verticalCenter; label: qsTr("Take out of the album"); onClicked: photos.takeOut(-1) }
                        SmallBtn { objectName: "chosenTrash"; warn: true; anchors.verticalCenter: parent.verticalCenter; label: qsTr("Delete"); onClicked: win.askTrash(-1) }
                        RoundBtn { objectName: "chooseNone"; label: qsTr("Choose none"); icon: win.icons.close; onClicked: photos.chooseNone() }
                    }
                }
            }
        }
    }

    Viewer {
        id: viewer
        objectName: "viewer"
        anchors { fill: parent; margins: whole ? 0 : 18; topMargin: whole ? 0 : 8 }
        visible: open && !editing.open
        enabled: !ask.visible
        onMenu: (at, x, y, keys) => photoMenu.show(viewer.index, at, x, y, true, keys)
        onClosed: was => {
            if (win.visibility === Window.FullScreen) win.wholeScreen();
            grid.current = Math.max(0, photos.indexOf(was));
            grid.reveal(grid.current);
            grid.forceActiveFocus();
        }
    }
    Editor {
        id: editing
        objectName: "editor"
        anchors { fill: parent; margins: 18; topMargin: 8 }
        onClosed: path => { const i = photos.indexOf(path); if (i >= 0) { viewer.show(i); viewer.reload(); } viewer.forceActiveFocus(); }
    }
    AlbumMenu { id: albumMenu }
    PhotoMenu {
        id: photoMenu
        onOpenPhoto: i => win.look(i)
        onAlbum: (i, at) => albumMenu.openAt(i, at)
    }
    Ask { id: ask; objectName: "ask"; anchors.fill: parent }
    Toast { id: toast; anchors.bottomMargin: viewer.open || chosenBar.visible ? 100 : 32 }
}
