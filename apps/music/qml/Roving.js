.pragma library
// A list, a grid or a column is one stop for the Tab key; the arrow keys choose in it.

// Moves to entry i of a ListView or GridView and gives it the keyboard
function go(view, i) {
    if (view.count === 0) return;
    i = Math.max(0, Math.min(view.count - 1, i));
    view.currentIndex = i;
    view.positionViewAtIndex(i, 4);      // Contain
    view.forceLayout();
    const item = view.itemAtIndex(i);
    if (item) (item.row || item).forceActiveFocus(Qt.TabFocusReason);
}

// Scrolls a Flickable so that the item is in sight
function reveal(item, flick) {
    const y = item.mapToItem(flick.contentItem, 0, 0).y;
    if (y < flick.contentY) flick.contentY = y;
    else if (y + item.height > flick.contentY + flick.height) flick.contentY = y + item.height - flick.height;
}
