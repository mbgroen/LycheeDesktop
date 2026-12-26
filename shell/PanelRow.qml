import QtQuick

// A row of the quick panel to click or reach with the Tab key: a network, a device, a speaker,
// or the way to more (`more` gives it an arrow). `block` puts it on a quiet card of its own.
// What stands in it comes before the text, in place of an icon.
Rectangle {
    id: root

    property string icon: ""
    property color iconColor: current ? Theme.accentDark : Theme.ink
    property string title
    property string detail: ""       // a second, quieter line
    property bool wrapDetail: false
    property string side: ""         // at the right
    property color sideColor: Theme.accentDark
    property string sideIcon: ""
    property bool current: false     // the one in use
    property bool more: false
    property bool block: false
    property bool low: false         // for a small screen
    property color quiet: block ? Theme.subtle : "transparent"
    readonly property bool hovered: mouse.containsMouse
    default property alias lead: leadBox.data
    signal clicked()

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: [title, detail, side].filter(t => t).join(", ")
    Accessible.onPressAction: root.clicked()
    Keys.onSpacePressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    FocusRing {}

    implicitHeight: Math.max(block ? (low ? 44 : 52) : 40, words.implicitHeight + (block ? 20 : 12))
    radius: block ? Theme.radiusCard : Theme.radiusControl
    color: mouse.containsMouse ? Theme.hover : quiet
    border.width: block && Theme.contrast ? 1 : 0
    border.color: Theme.line
    Behavior on color { ColorAnimation { duration: Theme.fast } }

    Item {
        id: leadBox
        readonly property real room: Math.max(20, childrenRect.width)
        x: root.block ? 16 : 8
        width: room; height: 20
        y: root.wrapDetail ? 12 : (parent.height - height) / 2
        Icon { visible: root.icon !== ""; path: root.icon; size: 20; color: root.iconColor }
    }
    Column {
        id: words
        x: leadBox.x + leadBox.room + 12
        anchors.verticalCenter: parent.verticalCenter
        width: end.x - x - 8
        spacing: 1
        Text {
            width: parent.width; elide: Text.ElideRight
            text: root.title
            color: Theme.ink
            font { family: Theme.font; pixelSize: Theme.textBody; weight: root.current ? Font.Bold : root.block ? Font.DemiBold : Font.Medium }
        }
        Text {
            visible: text !== ""
            width: parent.width
            elide: root.wrapDetail ? Text.ElideNone : Text.ElideRight
            wrapMode: root.wrapDetail ? Text.WordWrap : Text.NoWrap
            text: root.detail
            color: root.wrapDetail ? Theme.ink : Theme.inkMuted
            font { family: Theme.font; pixelSize: Theme.textHint }
        }
    }
    Row {
        id: end
        anchors { right: parent.right; rightMargin: root.block ? 12 : 10; verticalCenter: parent.verticalCenter }
        spacing: 6
        Text {
            visible: text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.side
            color: root.sideColor
            font { family: Theme.font; pixelSize: Theme.textHint; weight: Font.DemiBold }
        }
        Icon { visible: root.sideIcon !== ""; path: root.sideIcon; size: 14; color: Theme.inkMuted }
        Icon { visible: root.more; path: Icons.chevron; size: 16; color: Theme.inkMuted }
    }

    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
