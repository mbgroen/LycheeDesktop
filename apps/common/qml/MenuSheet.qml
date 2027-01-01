import QtQuick

// The card of a right-click menu, over the whole window: EditMenu (text fields) and the menu of Photos are this
// one. actions: [{ name, label, can, run, line (a line above it), warn (it takes something away) }]. at: where, in the
// window. It asks with dismissed() to be closed and with chosen(action) to do one; who made it destroys it.
// Its keys work when it has the focus; a menu that leaves the focus where it was hands them on to go() and pick().
Item {
    id: sheet

    property var actions: []
    property point at
    property int current: -1
    property string prefix: "menu-"       // objectName of a row: prefix + name
    signal dismissed()
    signal chosen(var action)

    function go(d) {
        for (let n = 0, i = current; n < actions.length; n++) {
            i = (i + d + actions.length + (i < 0 && d < 0 ? 1 : 0)) % actions.length;
            if (actions[i].can) { current = i; break; }
        }
        if (current >= 0) sheet.Accessible.announce(actions[current].label);
    }
    function pick() { if (current < 0) dismissed(); else chosen(actions[current]); }

    anchors.fill: parent
    z: 2000000                    // above the questions and lists of Qt too
    Keys.onPressed: e => {
        e.accepted = true;
        if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) go(-1);
        else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) go(1);
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) pick();
        else if (e.key === Qt.Key_Escape || e.key === Qt.Key_Menu) dismissed();
    }

    // A click anywhere else, or turning the wheel, closes it
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true; onPressed: sheet.dismissed(); onWheel: sheet.dismissed() }
    Rectangle {
        x: Math.max(8, Math.min(sheet.width - width - 8, sheet.at.x))
        // Above the pointer when there is no room under it
        y: Math.max(8, sheet.at.y + height + 8 > sheet.height ? sheet.at.y - height : sheet.at.y)
        width: Math.max(160, widest.width + 36)
        height: rows.height + 12
        radius: theme.radiusCard
        color: theme.card; border.color: theme.line
        Accessible.role: Accessible.PopupMenu
        Column { id: widest; visible: false; Repeater { model: sheet.actions; Text { required property var modelData; text: modelData.label; font: rows.font } } }
        Column {
            id: rows
            readonly property font font: Qt.font({ family: "Inter", pixelSize: theme.textBody, weight: Font.Medium })
            x: 6; y: 6
            width: parent.width - 12
            Repeater {
                model: sheet.actions
                Item {
                    id: place
                    required property var modelData
                    required property int index
                    width: rows.width
                    height: row.height + row.y
                    Rectangle { visible: place.modelData.line === true; x: 6; y: 4; width: parent.width - 12; height: 1; color: theme.line }
                    Rectangle {
                        id: row
                        readonly property var modelData: place.modelData
                        readonly property bool reached: place.modelData.can && (rowArea.containsMouse || sheet.current === place.index)
                        objectName: sheet.prefix + place.modelData.name
                        y: place.modelData.line === true ? 9 : 0
                        width: parent.width
                        height: Math.max(theme.heightCompact, words.implicitHeight + 10)
                        radius: theme.radiusSmall
                        color: reached ? theme.hover : "transparent"
                        border.width: sheet.current === place.index ? 2 : 0
                        border.color: theme.dark
                        opacity: place.modelData.can ? 1 : 0.45
                        Accessible.role: Accessible.MenuItem
                        Accessible.name: place.modelData.label
                        Accessible.focusable: place.modelData.can
                        Accessible.focused: sheet.current === place.index
                        Accessible.onPressAction: sheet.chosen(place.modelData)
                        Text { id: words; x: 12; anchors.verticalCenter: parent.verticalCenter; text: place.modelData.label; font: rows.font; color: place.modelData.warn === true ? theme.danger : theme.ink }
                        MouseArea { id: rowArea; anchors.fill: parent; hoverEnabled: true; cursorShape: place.modelData.can ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: if (place.modelData.can) sheet.chosen(place.modelData) }
                    }
                }
            }
        }
    }
}
