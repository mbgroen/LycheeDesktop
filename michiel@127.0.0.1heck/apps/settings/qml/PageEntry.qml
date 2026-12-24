import QtQuick
import "../../common/qml"

// One page to choose: in the overview, in what a search finds and in the list next to a page.
Rectangle {
    id: entry

    property var page: ({})          // from win.categories
    property color tint: theme.accent    // the colour of its category
    property bool chosen: false      // the page that is open
    property bool stop: false        // the one entry of its list that the Tab key stops at
    property string note: ""         // what a search shows on the right: the category
    signal picked(bool keys)         // keys: with the keyboard, so the keyboard follows

    objectName: "page-" + page.key
    height: Math.round(38 * Math.max(1, theme.textScale))
    radius: 11
    color: chosen ? theme.soft : (area.containsMouse ? theme.field : "transparent")
    Behavior on color { ColorAnimation { duration: 120 } }

    activeFocusOnTab: stop
    Accessible.role: Accessible.PageTab
    Accessible.name: page.label + (note ? ", " + note : "")
    Accessible.selected: chosen
    Accessible.onPressAction: picked(true)
    Keys.onSpacePressed: picked(true)
    Keys.onReturnPressed: picked(true)
    Keys.onEnterPressed: picked(true)
    FocusRing { anchors.margins: 0 }

    IconTile {
        id: icon
        x: 9
        anchors.verticalCenter: parent.verticalCenter
        path: entry.page.icon
        tint: entry.tint
    }
    Text {
        id: label
        anchors { left: icon.right; leftMargin: 11; verticalCenter: parent.verticalCenter }
        width: Math.min(implicitWidth, entry.width - x - 10)
        elide: Text.ElideRight
        text: entry.page.label
        font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale)
        font.weight: entry.chosen ? Font.DemiBold : Font.Normal
        color: entry.chosen ? theme.dark : theme.ink
    }
    Text {
        visible: entry.note !== ""
        anchors { left: label.right; leftMargin: 12; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        text: entry.note
        font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: entry.picked(false) }
}
