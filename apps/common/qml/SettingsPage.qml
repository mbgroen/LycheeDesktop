import QtQuick
import QtQuick.Window

// A page that scrolls when its settings do not fit.
Flickable {
    id: page
    default property alias content: column.data
    contentHeight: column.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    // Scrolls as far as needed to see all of an item of this page
    function reveal(item) {
        for (let p = item; p; p = p.parent) {
            if (p !== column) continue;
            const y = item.mapToItem(column, 0, 0).y;
            if (y - 20 < page.contentY) page.contentY = Math.max(0, y - 20);
            else if (y + item.height + 20 > page.contentY + page.height)
                page.contentY = Math.min(Math.max(0, page.contentHeight - page.height), y + item.height + 20 - page.height);
            return;
        }
    }
    // The Tab key can reach a control that is scrolled out of sight
    Connections {
        target: page.Window.window
        function onActiveFocusItemChanged() { page.reveal(page.Window.activeFocusItem); }
    }
    Column {
        id: column
        width: parent.width
        spacing: 0
    }
}
