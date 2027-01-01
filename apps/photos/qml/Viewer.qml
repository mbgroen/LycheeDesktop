import QtQuick
import "../../common/qml"

// One photo or video, as large as the window. The arrow keys go to the next one; the wheel and + and -
// zoom; double click or F for the whole screen.
Item {
    id: root

    property int index: -1
    property string path: ""            // the list can change meanwhile: this is the photo that counts
    readonly property var about: { photos.version; return index >= 0 ? photos.at(index) : ({}); }
    readonly property bool open: index >= 0
    readonly property bool whole: win.visibility === Window.FullScreen
    property bool details: false
    signal closed(string was)
    signal menu(Item at, real x, real y, bool keys)    // right-click, long press or the Menu key

    function show(i) {
        index = i;
        path = photos.at(i).path ?? "";
        zoom = 1;
        if (path !== "") Accessible.announce(about.name + ", " + about.date);
    }
    function step(by) { if (index + by >= 0 && index + by < photos.count) show(index + by); }
    function close() {
        if (!open) return;
        const was = path;
        index = -1; path = ""; details = false;
        photos.again();
        closed(was);
    }
    function reload() { photo.source = ""; photo.source = Qt.binding(() => root.open && !root.about.video ? root.about.url ?? "" : ""); }

    Connections {
        target: photos
        function onChanged() {
            if (!root.open) return;
            const i = photos.indexOf(root.path);
            if (i >= 0) { root.index = i; return; }
            // Deleted: the next one takes its place
            if (photos.count === 0) root.close(); else root.show(Math.min(root.index, photos.count - 1));
        }
    }

    visible: open
    activeFocusOnTab: false
    Accessible.role: Accessible.Pane
    Accessible.name: about.name ?? ""
    Keys.onPressed: e => {
        e.accepted = true;
        switch (e.key) {
        case Qt.Key_Left: case Qt.Key_PageUp: step(-1); break;
        case Qt.Key_Right: case Qt.Key_PageDown: step(1); break;
        case Qt.Key_Home: show(0); break;
        case Qt.Key_End: show(photos.count - 1); break;
        case Qt.Key_Escape: if (whole) win.wholeScreen(); else close(); break;
        case Qt.Key_Plus: case Qt.Key_Equal: grow(1.25); break;
        case Qt.Key_Minus: grow(0.8); break;
        case Qt.Key_0: zoom = 1; break;
        case Qt.Key_F: win.wholeScreen(); break;
        case Qt.Key_Space: if (film.item) film.item.toggle(); else step(1); break;
        case Qt.Key_Delete: win.askTrash(index); break;
        case Qt.Key_Menu: menu(flick, flick.width / 2, flick.height / 2, true); break;
        case Qt.Key_F10: if (e.modifiers & Qt.ShiftModifier) menu(flick, flick.width / 2, flick.height / 2, true); else e.accepted = false; break;
        default: e.accepted = false; win.undoKey(e);
        }
    }

    // ---- how large -------------------------------------------------------------------
    property real zoom: 1
    function grow(by, x, y) {
        if (about.video) return;
        const before = zoom;
        zoom = Math.max(1, Math.min(8, zoom * by));
        if (zoom === before) return;
        const px = x ?? flick.width / 2, py = y ?? flick.height / 2, f = zoom / before;
        flick.contentX = Math.max(0, Math.min(flick.contentWidth - flick.width, (flick.contentX + px) * f - px));
        flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, (flick.contentY + py) * f - py));
    }

    Rectangle {
        id: stage
        anchors { fill: parent; rightMargin: root.details && !root.whole ? side.width + 14 : 0 }
        radius: root.whole ? 0 : theme.radiusPanel
        color: root.whole ? "black" : theme.card
        border.color: theme.line
        border.width: root.whole ? 0 : 1
        clip: true

        Item {
            id: bar
            visible: !root.whole
            width: parent.width; height: 60
            RoundBtn { id: back; objectName: "back"; x: 14; anchors.verticalCenter: parent.verticalCenter; label: qsTr("Back"); icon: win.icons.back; onClicked: root.close() }
            Text {
                anchors { left: back.right; leftMargin: 8; right: tools.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                elide: Text.ElideRight
                text: root.about.date ?? ""
                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
                Accessible.role: Accessible.StaticText; Accessible.name: text
            }
            Row {
                id: tools
                anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                spacing: 4
                RoundBtn {
                    objectName: "favourite"
                    visible: root.about.ours === true
                    label: root.about.favourite ? qsTr("Not a favourite any more") : qsTr("Favourite")
                    icon: win.icons.heart; on: root.about.favourite === true
                    onClicked: photos.favourite(root.index)
                }
                RoundBtn { id: toAlbum; objectName: "toAlbum"; visible: root.about.ours === true; label: qsTr("Add to an album"); icon: win.icons.album; onClicked: albumMenu.openFor(root.index, toAlbum) }
                RoundBtn { objectName: "edit"; visible: root.about.editable === true; label: qsTr("Edit"); icon: win.icons.pencil; onClicked: win.edit(root.path) }
                RoundBtn { objectName: "about"; label: qsTr("About this photo"); icon: win.icons.about; on: root.details; onClicked: root.details = !root.details }
                Btn { objectName: "trash"; anchors.verticalCenter: parent.verticalCenter; label: qsTr("Delete"); icon: win.icons.trash; onClicked: win.askTrash(root.index) }
                RoundBtn { objectName: "whole"; label: qsTr("Whole screen"); icon: win.icons.whole; onClicked: win.wholeScreen() }
                HelpButton { anchors.verticalCenter: parent.verticalCenter; page: "viewer" }
            }
        }

        Flickable {
            id: flick
            anchors { fill: parent; topMargin: root.whole ? 0 : bar.height; leftMargin: root.whole ? 0 : 14; rightMargin: anchors.leftMargin; bottomMargin: anchors.leftMargin }
            contentWidth: width * root.zoom
            contentHeight: height * root.zoom
            interactive: root.zoom > 1
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            Image {
                id: photo
                objectName: "large"
                width: flick.contentWidth; height: flick.contentHeight
                source: root.open && !root.about.video ? root.about.url ?? "" : ""
                // Read no larger than the screen shows; the whole photo only when you zoom in
                sourceSize: root.zoom > 1 ? undefined : Qt.size(Math.ceil(win.screen.width * win.screen.devicePixelRatio), Math.ceil(win.screen.height * win.screen.devicePixelRatio))
                autoTransform: true
                asynchronous: true
                retainWhileLoading: true
                cache: false
                smooth: true
                mipmap: root.zoom === 1
                fillMode: Image.PreserveAspectFit
            }
            MouseArea {
                anchors.fill: photo
                enabled: !root.about.video
                cursorShape: root.zoom > 1 ? Qt.OpenHandCursor : Qt.ArrowCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                function ask(e) { root.forceActiveFocus(); root.menu(this, e.x, e.y, false); }
                onClicked: e => { if (e.button === Qt.RightButton) ask(e); }
                onPressAndHold: e => ask(e)
                onDoubleClicked: e => { if (e.button === Qt.LeftButton) win.wholeScreen(); }
                onWheel: e => { const p = mapToItem(flick, e.x, e.y); root.grow(e.angleDelta.y > 0 ? 1.2 : 1 / 1.2, p.x, p.y); }
            }
            PinchHandler {
                target: null
                enabled: !root.about.video
                property real from: 1
                onActiveChanged: from = root.zoom
                onActiveScaleChanged: if (active) root.grow(from * activeScale / root.zoom, centroid.position.x - flick.contentX, centroid.position.y - flick.contentY)
            }
        }
        Text {
            visible: photo.status === Image.Error
            anchors.centerIn: flick
            text: qsTr("This photo cannot be shown.")
            font.family: "Inter"; font.pixelSize: theme.textLarge; color: root.whole ? "white" : theme.muted
            Accessible.role: Accessible.StaticText; Accessible.name: text
        }
        Loader {
            id: film
            anchors { fill: flick; bottomMargin: 4 }
            active: root.open && root.about.video === true
            property string address: root.about.url ?? ""
            onAddressChanged: if (active) { active = false; active = Qt.binding(() => root.open && root.about.video === true); }
            source: "Film.qml"
            onLoaded: item.source = Qt.binding(() => film.address)
        }
        Connections {
            target: film.item
            function onMenu(at, x, y) { root.forceActiveFocus(); root.menu(at, x, y, false); }
        }

        // Before and next
        component Side: Rectangle {
            property int by: 1
            property alias icon: arrow.path
            property string label
            visible: root.index + by >= 0 && root.index + by < photos.count
            anchors.verticalCenter: flick.verticalCenter
            width: 44; height: 44; radius: height / 2
            color: Qt.alpha(theme.toast, sideArea.containsMouse ? 0.9 : 0.5)
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: label
            Accessible.onPressAction: root.step(by)
            Keys.onSpacePressed: root.step(by)
            Keys.onReturnPressed: root.step(by)
            FocusRing {}
            Icon { id: arrow; anchors.centerIn: parent; size: 22; stroke: 2.2; color: "white" }
            MouseArea { id: sideArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.step(parent.by); root.forceActiveFocus(); } }
        }
        Side { objectName: "previous"; by: -1; icon: win.icons.back; label: qsTr("Previous"); anchors { left: parent.left; leftMargin: 24 } }
        Side { objectName: "next"; by: 1; icon: win.icons.next; label: qsTr("Next"); anchors { right: parent.right; rightMargin: 24 } }
    }

    Rectangle {
        id: side
        objectName: "details"
        visible: root.details && !root.whole
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: Math.round(280 * Math.max(1, theme.textScale * 0.9))
        radius: theme.radiusPanel
        color: theme.card
        border.color: theme.line
        Flickable {
            anchors { fill: parent; margins: 20 }
            contentHeight: facts.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: facts
                width: parent.width
                spacing: 14
                Repeater {
                    model: { photos.version; return root.details && root.open ? photos.about(root.index) : []; }
                    Column {
                        required property var modelData
                        width: facts.width
                        spacing: 2
                        Accessible.role: Accessible.StaticText
                        Accessible.name: modelData[0] + ": " + modelData[1]
                        Text { text: parent.modelData[0]; font.family: "Inter"; font.pixelSize: theme.textSmall; font.weight: Font.DemiBold; color: theme.muted }
                        Text { width: parent.width; wrapMode: Text.Wrap; text: parent.modelData[1]; font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink }
                    }
                }
                SmallBtn { label: qsTr("Show in Files"); onClicked: photos.showInFiles(root.index) }
            }
        }
    }
}
