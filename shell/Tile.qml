import QtQuick

// A big button in the quick panel: icon, title and a short status line.
//
// - "on": the feature is on. Shown calmly: a soft tint and a coloured icon,
//   so a whole panel of things that are on does not look like a warning.
// - "expandable": a click opens more below the tile (a list with its own
//   switches) instead of switching it directly. That way you cannot turn
//   Wi-Fi off by accident while you are connected over it.
// - "expanded": that list is open. The tile gets a coloured border and the
//   arrow points down, so you can see which part you are working in.
Rectangle {
    id: root

    property string icon
    property string title
    property string subtitle
    property bool on: false
    property bool expandable: false
    property bool expanded: false
    signal toggled()
    signal expand()
    function press() { if (expandable) expand(); else toggled(); }

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: root.title + (root.subtitle ? ", " + root.subtitle : "")
    Accessible.onPressAction: root.press()
    Keys.onSpacePressed: root.press()
    Keys.onReturnPressed: root.press()
    FocusRing {}

    implicitHeight: 64
    radius: Theme.radiusCard
    color: mouse.containsMouse ? (on ? Qt.darker(Theme.accentSoft, 1.04) : Theme.hover)
                               : (on ? Theme.accentSoft : Theme.subtle)
    border.width: expanded ? 2 : 0
    border.color: Theme.accent
    Behavior on color { ColorAnimation { duration: Theme.fast } }

    Rectangle {
        x: 12; anchors.verticalCenter: parent.verticalCenter
        width: 36; height: 36; radius: Theme.radiusPanel
        color: root.on ? Theme.accent : Theme.card
        Behavior on color { ColorAnimation { duration: Theme.fast } }
        Icon { anchors.centerIn: parent; path: root.icon; size: 18; color: root.on ? "white" : Theme.ink }
    }

    Column {
        x: 58; anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - (root.expandable ? 30 : 12)
        Text {
            // a long name in some languages gets a bit smaller before it is cut off
            width: parent.width; elide: Text.ElideRight
            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11
            text: root.title
            color: Theme.ink
            font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.DemiBold }
        }
        Text {
            width: parent.width; elide: Text.ElideRight
            text: root.subtitle
            color: root.on ? Theme.accentDark : Theme.inkMuted
            font { family: Theme.font; pixelSize: Theme.textHint }
        }
    }

    // Arrow: points right when closed, down when open.
    Icon {
        visible: root.expandable
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        path: Icons.chevron; size: 16
        color: root.expanded ? Theme.accent : Theme.inkMuted
        rotation: root.expanded ? 90 : 0
        Behavior on rotation { NumberAnimation { duration: Theme.fast } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.press()
    }
}
