import QtQuick

// A name, a line of explanation and a switch, on a quiet card in the quick panel.
Rectangle {
    id: root

    property string title
    property string detail
    property alias on: toggle.on
    property alias busy: toggle.busy
    signal clicked()

    implicitHeight: Math.max(52, words.implicitHeight + 20)
    radius: Theme.radiusCard
    color: Theme.subtle
    border.width: Theme.contrast ? 1 : 0
    border.color: Theme.line

    Column {
        id: words
        x: 16; anchors.verticalCenter: parent.verticalCenter
        width: toggle.x - x - 12
        spacing: 1
        Text {
            width: parent.width; elide: Text.ElideRight
            text: root.title
            color: Theme.ink
            font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.DemiBold }
        }
        Text {
            width: parent.width; wrapMode: Text.WordWrap
            text: root.detail
            color: Theme.inkMuted
            font { family: Theme.font; pixelSize: Theme.textHint }
        }
    }
    Switch {
        id: toggle
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        name: root.title
        onClicked: root.clicked()
    }
}
