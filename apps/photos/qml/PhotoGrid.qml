import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// All photos of a page, in rows under the name of their month. Only the rows in sight exist: a row that
// scrolls out at the top comes back at the bottom with other photos, so ten thousand photos scroll like
// a hundred. Where every row is, is counted from the months (photos.groups).
Item {
    id: root

    signal opened(int index)
    signal menu(int index, Item at, real x, real y, bool keys)    // right-click, long press or the Menu key
    property int current: 0             // the photo the keyboard is on
    property int anchor: 0              // where Shift + click began

    readonly property int gap: 8
    readonly property int columns: Math.max(2, Math.floor((flick.width + gap) / (172 + gap)))
    readonly property real cell: (flick.width - gap * (columns - 1)) / columns
    readonly property real step: cell + gap
    readonly property int heading: photos.groups.length && photos.groups[0].title === "" ? 0 : Math.round(theme.textLarge * 1.3) + 22

    // Per month: its first row, where it begins, its first photo and how many
    readonly property var months: {
        const out = [];
        let row = 0, y = 0;
        for (const g of photos.groups) {
            const rows = Math.ceil(g.count / columns);
            out.push({ title: g.title, first: g.first, count: g.count, row: row, rows: rows, y: y });
            row += rows;
            y += heading + rows * step + 6;
        }
        return out;
    }
    readonly property var last: months.length ? months[months.length - 1] : null
    readonly property int rows: last ? last.row + last.rows : 0

    function monthBy(key, value) {      // the last month whose row, y or first is not past the value
        let low = 0, high = months.length - 1;
        while (low < high) {
            const mid = Math.ceil((low + high) / 2);
            if (months[mid][key] <= value) low = mid; else high = mid - 1;
        }
        return months[low];
    }
    function rowAt(y) {
        if (!rows) return 0;
        const m = monthBy("y", Math.max(0, y));
        return m.row + Math.max(0, Math.min(m.rows - 1, Math.floor((y - m.y - heading) / step)));
    }
    function placeOf(i) {
        const m = monthBy("first", i), k = Math.floor((i - m.first) / columns);
        return { month: m, line: k, column: (i - m.first) % columns, y: m.y + heading + k * step };
    }
    function reveal(i) {
        if (i < 0 || i >= photos.count) return;
        const p = placeOf(i), top = p.line === 0 ? p.y - heading : p.y;
        if (top < flick.contentY) flick.contentY = Math.max(0, top);
        else if (p.y + cell > flick.contentY + flick.height) flick.contentY = p.y + cell - flick.height + 4;
    }
    function go(i) {
        current = Math.max(0, Math.min(photos.count - 1, i));
        reveal(current);
        const p = photos.at(current);
        if (p.name) Accessible.announce(p.name + ", " + p.date);
    }
    function vertical(by) {             // a row up or down, also into another month
        const p = placeOf(current), m = p.month, k = p.line + by;
        if (k >= 0 && k < m.rows) return go(Math.min(m.first + k * columns + p.column, m.first + m.count - 1));
        const other = months[months.indexOf(m) + by];
        if (other) go(other.first + Math.min(other.count - 1, (by > 0 ? 0 : (other.rows - 1) * columns) + p.column));
    }
    function menuByKeys() {
        if (!photos.count) return;
        reveal(current);
        const p = placeOf(current);
        menu(current, flick.contentItem, p.column * step + cell / 2, p.y + cell / 2, true);
    }
    function toTop() { flick.contentY = 0; current = 0; }
    function press(i, keys) {
        current = i;
        if (keys & Qt.ShiftModifier) photos.chooseRange(anchor, i);
        else if (keys & Qt.ControlModifier || photos.chosen > 0) { photos.choose(i); anchor = i; }
        else opened(i);
    }

    onWidthChanged: Qt.callLater(flick.returnToBounds)
    Connections { target: photos; function onChanged() { if (root.current >= photos.count) root.current = Math.max(0, photos.count - 1); } }

    activeFocusOnTab: photos.count > 0
    Accessible.role: Accessible.List
    Accessible.name: qsTr("Photos and videos")
    Keys.onPressed: e => {
        const page = Math.max(1, Math.floor(flick.height / step)) * columns;
        e.accepted = true;
        switch (e.key) {
        case Qt.Key_Left: go(current - 1); break;
        case Qt.Key_Right: go(current + 1); break;
        case Qt.Key_Up: vertical(-1); break;
        case Qt.Key_Down: vertical(1); break;
        case Qt.Key_PageUp: go(current - page); break;
        case Qt.Key_PageDown: go(current + page); break;
        case Qt.Key_Home: go(0); break;
        case Qt.Key_End: go(photos.count - 1); break;
        case Qt.Key_Return: case Qt.Key_Enter: opened(current); break;
        case Qt.Key_Space: photos.choose(current); anchor = current; break;
        case Qt.Key_Delete: win.askTrash(photos.chosen > 0 ? -1 : current); break;
        case Qt.Key_Menu: menuByKeys(); break;
        case Qt.Key_F10: if (e.modifiers & Qt.ShiftModifier) menuByKeys(); else e.accepted = false; break;
        case Qt.Key_Escape: if (photos.chosen > 0) photos.chooseNone(); else e.accepted = false; break;
        case Qt.Key_A: if (e.modifiers & Qt.ControlModifier) photos.chooseRange(0, photos.count - 1); else e.accepted = false; break;
        default: e.accepted = false;
        }
    }

    Flickable {
        id: flick
        objectName: "grid"
        anchors { fill: parent; rightMargin: 16 }
        contentHeight: root.last ? root.last.y + root.heading + root.last.rows * root.step : 0
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Basic.ScrollBar.vertical: ScrollLine { id: bar; flick: flick; gap: 4 }

        readonly property int first: Math.max(0, root.rowAt(contentY) - 1)
        readonly property int pool: Math.ceil(height / root.step) + 4

        Repeater {
            model: flick.pool
            Item {
                id: line
                required property int index
                // Row number `index` counted round from the first one in sight: it keeps its photos while scrolling
                readonly property int row: flick.first + ((index - flick.first) % flick.pool + flick.pool) % flick.pool
                readonly property var month: row < root.rows ? root.monthBy("row", row) : null
                readonly property int nth: month ? row - month.row : 0
                visible: month !== null
                width: flick.width
                height: root.cell
                y: month ? month.y + root.heading + nth * root.step : 0

                Text {
                    visible: line.nth === 0 && root.heading > 0
                    y: -root.heading + 8
                    height: root.heading - 8
                    verticalAlignment: Text.AlignVCenter
                    text: line.month?.title ?? ""
                    font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.DemiBold; color: theme.ink
                    Accessible.role: Accessible.Heading; Accessible.name: text
                }
                Repeater {
                    model: root.columns
                    Rectangle {
                        id: tile
                        required property int index
                        readonly property int photo: {
                            const n = line.nth * root.columns + index;
                            return line.month && n < line.month.count ? line.month.first + n : -1;
                        }
                        property int looked: 0
                        readonly property var about: { photos.version; looked; return photo >= 0 ? photos.at(photo) : ({}); }
                        readonly property bool reached: root.activeFocus && photo === root.current
                        objectName: "photo" + photo
                        visible: photo >= 0
                        x: index * root.step
                        width: root.cell; height: root.cell
                        radius: theme.radiusSmall
                        color: theme.field
                        Accessible.role: Accessible.ListItem
                        Accessible.name: (about.name ?? "") + ", " + (about.date ?? "")
                        Accessible.focusable: true
                        Accessible.focused: reached
                        Accessible.selected: about.chosen === true
                        Accessible.onPressAction: root.opened(photo)
                        Connections {
                            target: photos
                            function onSmallReady(path) { if (path === tile.about.path) tile.looked++; }
                        }
                        Image {
                            id: picture
                            anchors.fill: parent
                            anchors.margins: tile.about.chosen ? 9 : 0
                            Behavior on anchors.margins { NumberAnimation { duration: theme.fast } }
                            source: tile.about.small ?? ""
                            asynchronous: true
                            retainWhileLoading: false
                            fillMode: Image.PreserveAspectCrop
                            opacity: status === Image.Ready ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: theme.fast } }
                            Corners { radius: theme.radiusSmall; color: tile.about.chosen ? theme.field : theme.card }
                        }
                        Icon {
                            visible: tile.about.bad === true
                            anchors.centerIn: parent
                            size: 34; color: theme.faint
                            path: tile.about.video ? win.icons.video : win.icons.photos
                        }
                        Rectangle {         // how long a video is
                            visible: tile.about.video === true
                            anchors { left: parent.left; bottom: parent.bottom; margins: 8 }
                            width: lasts.width + 14; height: lasts.height + 6; radius: height / 2
                            color: Qt.alpha(theme.toast, 0.85)
                            Row {
                                id: lasts
                                anchors.centerIn: parent
                                spacing: 4
                                Icon { path: win.icons.playing; size: 12; stroke: 2.4; color: "white"; anchors.verticalCenter: parent.verticalCenter }
                                Text { visible: text !== ""; text: tile.about.length ?? ""; font.family: "Inter"; font.pixelSize: theme.textTiny; font.weight: Font.DemiBold; color: "white" }
                            }
                        }
                        Rectangle {
                            visible: tile.about.favourite === true
                            anchors { right: parent.right; bottom: parent.bottom; margins: 8 }
                            width: 24; height: 24; radius: 12 // own
                            color: Qt.alpha(theme.toast, 0.85)
                            Icon { anchors.centerIn: parent; path: win.icons.heart; size: 14; stroke: 2.4; color: "white" }
                        }
                        Rectangle {
                            anchors.fill: parent
                            visible: tile.reached || area.containsMouse || tile.about.chosen === true
                            color: "transparent"
                            radius: parent.radius
                            border.width: tile.reached || tile.about.chosen ? 3 : 2
                            border.color: tile.about.chosen && !tile.reached ? theme.accent : tile.reached ? theme.dark : theme.border
                        }
                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            function ask(e) { root.forceActiveFocus(); root.current = tile.photo; root.menu(tile.photo, area, e.x, e.y, false); }
                            onClicked: e => { if (e.button === Qt.RightButton) ask(e); else { root.forceActiveFocus(); root.press(tile.photo, e.modifiers); } }
                            onPressAndHold: e => ask(e)          // on a touchscreen: the same menu
                        }
                        Rectangle {         // choosing with the mouse alone
                            objectName: "mark" + tile.photo
                            visible: area.containsMouse || markArea.containsMouse || photos.chosen > 0
                            anchors { left: parent.left; top: parent.top; margins: 8 }
                            width: 26; height: 26; radius: 13 // own
                            color: tile.about.chosen ? theme.accent : Qt.alpha(theme.toast, 0.55)
                            border.color: "white"; border.width: 1.5
                            Icon { visible: tile.about.chosen === true; anchors.centerIn: parent; path: win.icons.check; size: 15; stroke: 2.6; color: "white" }
                            MouseArea {
                                id: markArea
                                anchors.fill: parent; anchors.margins: -5
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: e => {
                                    root.forceActiveFocus();
                                    root.current = tile.photo;
                                    if (e.modifiers & Qt.ShiftModifier) photos.chooseRange(root.anchor, tile.photo);
                                    else photos.choose(tile.photo);
                                    root.anchor = tile.photo;
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {                 // which month it is, while you drag the bar
        visible: bar.pressed && root.rows > 0 && root.heading > 0
        anchors { right: parent.right; rightMargin: 26 }
        y: Math.max(0, Math.min(root.height - height, bar.position * root.height))
        width: when.implicitWidth + 28; height: when.implicitHeight + 14; radius: height / 2
        color: theme.toast
        Text { id: when; anchors.centerIn: parent; text: root.rows ? root.monthBy("y", flick.contentY + root.heading).title : ""; font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: "white" }
    }
}
