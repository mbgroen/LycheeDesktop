import QtQuick

// The number on an icon of the Dock: new messages of an app, or what is in the Wastebasket.
// Put it in the tile of the icon; it takes the corner at the top right.
Rectangle {
    id: root

    property int count: 0
    property int most: 9           // more than this is "9+"

    visible: count > 0
    anchors { right: parent.right; top: parent.top; margins: -3 }
    width: Math.max(height, label.implicitWidth + 8)
    height: Math.max(18, label.implicitHeight + 2)
    radius: Theme.radiusSmall
    color: Theme.accent
    border.color: Theme.card       // keeps it apart from a coloured icon
    Text {
        id: label
        anchors.centerIn: parent
        text: root.count > root.most ? root.most + "+" : root.count
        color: "white"
        font { family: Theme.font; pixelSize: Theme.textSmall; weight: Font.Bold }
    }
}
