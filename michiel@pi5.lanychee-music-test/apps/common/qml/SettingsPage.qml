import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Window

// A page that scrolls when its settings do not fit.
Flickable {
    id: page
    default property alias content: column.data
    contentHeight: column.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Basic.ScrollBar.vertical: ScrollLine { flick: page }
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
    // Opens the page at this item, also while things above it still appear; until you scroll yourself
    property Item aim: null
    function aimAt(item, keys) {
        aim = item;
        follow();
        settled.restart();
        if (keys) item.nextItemInFocusChain().forceActiveFocus();
    }
    function follow() { if (aim) contentY = Math.max(0, Math.min(aim.mapToItem(column, 0, 0).y, contentHeight - height)); }
    onContentHeightChanged: follow()
    onHeightChanged: follow()
    onMovementStarted: aim = null
    Timer { id: settled; interval: 2500; onTriggered: page.aim = null }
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
