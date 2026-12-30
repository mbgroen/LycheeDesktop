import QtQuick
import "../../common/qml"

// One page (or piece of a page) to choose, in the list on the left and in what a search finds there.
// The list also uses it for the name of a group.
Rectangle {
    id: entry

    property var page: ({})          // from win.categories
    property string label: page.label    // a group with one page shows the name of the group
    property color tint: theme.accent    // the colour of its group
    property bool chosen: false      // the page that is open
    property bool stop: false        // the one entry of its list that the Tab key stops at
    property bool heading: false     // the name of a group with several pages: not a page itself
    property bool open: false        // … that shows its pages
    property bool strong: chosen     // heavier letters
    property bool under: false       // a page under the name of its group: no icon
    property string note: ""         // what a search shows under it: the group, or the page of a piece
    signal picked(bool keys)         // keys: with the keyboard, so the keyboard follows

    objectName: "page-" + page.key
    height: Math.round((note ? 50 : 38) * Math.max(1, theme.textScale))
    radius: theme.radiusControl
    color: chosen ? theme.soft : (area.containsMouse ? theme.field : "transparent")
    Behavior on color { ColorAnimation { duration: theme.fast } }

    activeFocusOnTab: stop
    Accessible.role: heading ? Accessible.Button : Accessible.PageTab
    Accessible.name: label + (note ? ", " + note : "")
    Accessible.selected: chosen
    Accessible.onPressAction: picked(true)
    Keys.onSpacePressed: picked(true)
    Keys.onReturnPressed: picked(true)
    Keys.onEnterPressed: picked(true)
    FocusRing { anchors.margins: 0 }

    IconTile {
        id: icon
        visible: !entry.under
        x: 9
        anchors.verticalCenter: parent.verticalCenter
        path: entry.page.icon
        tint: entry.tint
    }
    Text {
        id: name
        anchors { left: icon.right; leftMargin: 11; right: parent.right; rightMargin: entry.heading ? 30 : 10; verticalCenter: parent.verticalCenter; verticalCenterOffset: entry.note ? -9 * Math.max(1, theme.textScale) : 0 }
        elide: Text.ElideRight
        text: entry.label
        font.family: "Inter"; font.pixelSize: theme.textBody
        font.weight: entry.strong ? Font.DemiBold : Font.Normal
        color: entry.strong ? theme.dark : theme.ink
    }
    Text {
        visible: entry.note !== ""
        anchors { left: name.left; right: name.right; top: name.bottom; topMargin: 1 }
        elide: Text.ElideRight
        text: entry.note
        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
    }
    Icon {
        visible: entry.heading
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        size: 14; color: theme.faint
        path: entry.open ? "M5 9l7 7 7-7" : "M9 5l7 7-7 7"
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: entry.picked(false) }
}
