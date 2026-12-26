import QtQuick

// A big button in the quick panel: icon, title and a short status line.
//
// - "on": the feature is on. Shown calmly: a soft tint and a coloured icon,
//   so a whole panel of things that are on does not look like a warning.
// - "expandable": a click opens a page of its own (a list, with the switch
//   at its top) instead of switching it directly. That way you cannot turn
//   Wi-Fi off by accident while you are connected over it.
// - "low": less high, for a small screen.
Rectangle {
    id: root

    property string icon
    property string title
    property string subtitle
    property bool on: false
    property bool expandable: false
    property bool low: false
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

    implicitHeight: Math.max(low ? 56 : 68, words.implicitHeight + 18)
    radius: Theme.radiusCard
    color: mouse.containsMouse ? (on ? Qt.darker(Theme.accentSoft, 1.04) : Theme.hover)
                               : (on ? Theme.accentSoft : Theme.subtle)
    border.width: Theme.contrast ? 1 : 0
    border.color: Theme.line
    Behavior on color { ColorAnimation { duration: Theme.fast } }

    Rectangle {
        x: 12; anchors.verticalCenter: parent.verticalCenter
        width: root.low ? 36 : 40; height: width; radius: height / 2
        color: root.on ? Theme.accent : Theme.card
        Behavior on color { ColorAnimation { duration: Theme.fast } }
        Icon { anchors.centerIn: parent; path: root.icon; size: 20; color: root.on ? "white" : Theme.ink }
    }

    Column {
        id: words
        x: root.low ? 58 : 62; anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - (root.expandable ? 28 : 10)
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

    Icon {
        visible: root.expandable
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        path: Icons.chevron; size: 16
        color: root.on ? Theme.accentDark : Theme.inkMuted
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.press()
    }
}
