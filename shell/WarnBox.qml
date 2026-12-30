import QtQuick

// Something to know before you go on, that must not be read over: a sign, a bold line and what it means.
Rectangle {
    id: root

    property string title
    property string text

    implicitWidth: 320
    implicitHeight: words.implicitHeight + 24
    radius: Theme.radiusCard
    color: Theme.warnSoft
    border.color: Theme.warn
    Accessible.role: Accessible.StaticText
    Accessible.name: title + " " + text

    Icon { anchors.verticalCenter: parent.verticalCenter; x: 14; path: Icons.warning; size: 26; color: Theme.warn }
    Column {
        id: words
        x: 52; y: 12
        width: parent.width - 66
        spacing: 3
        Text {
            width: parent.width; wrapMode: Text.WordWrap; textFormat: Text.PlainText
            text: root.title
            color: Theme.warn
            font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.Bold }
        }
        Text {
            width: parent.width; wrapMode: Text.WordWrap; textFormat: Text.PlainText
            text: root.text
            color: Theme.ink
            font { family: Theme.font; pixelSize: Theme.textBody }
        }
    }
}
