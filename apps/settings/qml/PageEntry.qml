import QtQuick
import "../../common/qml"

// One page (or piece of a page) to choose: in the overview, in what a search finds and in the list next
// to a page. That list also uses it for the name of a group.
Rectangle {
    id: entry

    property var page: ({})          // from win.categories
    property string label: page.label    // a group with one page shows the name of the group
    property color tint: theme.accent    // the colour of its group
    property bool chosen: false      // the page that is open
    property bool stop: false        // the one entry of its list that the Tab key stops at
    property bool heading: false     // the name of a group with several pages: not a page itself
    property bool strong: chosen     // heavier letters
    property bool under: false       // a page under the name of its group: no icon
    property string note: ""         // what a search shows on the right: the group, or the page of a piece
    signal picked(bool keys)         // keys: with the keyboard, so the keyboard follows

    objectName: "page-" + page.key
    height: Math.round(38 * Math.max(1, theme.textScale))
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
        anchors { left: icon.right; leftMargin: 11; verticalCenter: parent.verticalCenter }
        width: Math.min(implicitWidth, entry.width - x - 10)
        elide: Text.ElideRight
        text: entry.label
        font.family: "Inter"; font.pixelSize: theme.textBody
        font.weight: entry.strong ? Font.DemiBold : Font.Normal
        color: entry.strong ? theme.dark : theme.ink
    }
    Text {
        visible: entry.note !== ""
        anchors { left: name.right; leftMargin: 12; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        text: entry.note
        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: entry.picked(false) }
}
