import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// The albums to put a photo in, and a new one: openFor(photo, button),
// or openAt(photo, point in the window) from the menu. photo -1: the chosen ones.
Basic.Popup {
    id: root
    property int photo: -1
    function openFor(i, button) {
        photo = i;
        parent = button;
        x = Math.round((button.width - width) / 2);
        y = button.mapToItem(null, 0, 0).y > win.height / 2 ? -height - 8 : button.height + 8;
        open();
        list.currentIndex = 0;
        list.forceActiveFocus();
    }
    function openAt(i, point) {
        photo = i;
        parent = win.contentItem;
        const p = win.contentItem.mapFromItem(null, point.x, point.y);
        x = Math.round(p.x);
        y = Math.round(p.y);
        open();
        list.currentIndex = 0;
        list.forceActiveFocus();
    }
    readonly property var entries: [...photos.albums, { id: "", name: qsTr("New album…") }]
    function pick(entry) {
        const i = photo;
        close();
        if (entry.id !== "") photos.addToAlbum(entry.id, i);
        else ask.ask({ title: qsTr("New album"), button: qsTr("Make"), name: "", done: name => photos.newAlbum(name, i) });
    }

    width: 260
    height: Math.min(300, entries.length * list.rowHeight + 16)
    padding: 8
    margins: 8
    focus: true
    background: Rectangle { radius: theme.radiusCard; color: theme.card; border.color: theme.line }
    contentItem: ListView {
        id: list
        objectName: "albumMenu"
        readonly property int rowHeight: Math.max(theme.heightControl, Math.round(20 * theme.textScale) + 14)
        clip: true
        model: root.entries
        boundsBehavior: Flickable.StopAtBounds
        Keys.onReturnPressed: root.pick(root.entries[currentIndex])
        Keys.onEnterPressed: root.pick(root.entries[currentIndex])
        Keys.onSpacePressed: root.pick(root.entries[currentIndex])
        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property bool reached: list.activeFocus && ListView.isCurrentItem
            width: list.width
            height: list.rowHeight
            radius: theme.radiusSmall
            color: rowArea.containsMouse || reached ? theme.hover : "transparent"
            border.width: reached ? 2 : 0
            border.color: theme.dark
            Accessible.role: Accessible.MenuItem
            Accessible.name: modelData.name
            Accessible.focusable: true
            Accessible.focused: reached
            Accessible.onPressAction: root.pick(modelData)
            Icon { id: mark; x: 10; anchors.verticalCenter: parent.verticalCenter; size: 17; color: theme.muted; path: row.modelData.id === "" ? win.icons.plus : win.icons.album }
            Text {
                anchors { left: mark.right; leftMargin: 10; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                elide: Text.ElideRight
                text: row.modelData.name
                font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
            }
            MouseArea { id: rowArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.pick(row.modelData) }
        }
    }
}
