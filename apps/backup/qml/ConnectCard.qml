import QtQuick
import "../../common/qml"

// No disk to use yet: what to connect, and why. It goes away by itself when one appears.
Rectangle {
    id: root
    objectName: "connect"
    property string title: ""
    property string text: ""

    width: parent ? parent.width : implicitWidth
    implicitHeight: column.implicitHeight + 48
    radius: theme.radiusCard
    color: theme.subtle
    border.color: theme.line
    Accessible.role: Accessible.StaticText
    Accessible.name: root.title + ". " + root.text

    Column {
        id: column
        x: 24; y: 24
        width: parent.width - 48
        spacing: 10
        IconTile {
            anchors.horizontalCenter: parent.horizontalCenter
            size: 44; tint: "#C9822B"
            path: "M8 10V4h8v6M6 10h12v8a3 3 0 0 1-3 3H9a3 3 0 0 1-3-3zM10.5 7h.01M13.5 7h.01"
        }
        Text {
            width: parent.width; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
            text: root.title
            font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
        }
        Text {
            width: parent.width; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
            text: root.text
            font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
        }
    }
}
