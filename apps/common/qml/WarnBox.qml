import QtQuick

// Something to know before you go on, that must not be read over: a sign, a bold line and what it means.
Rectangle {
    id: root

    property string title
    property string text

    implicitWidth: 320
    implicitHeight: words.implicitHeight + 24
    radius: theme.radiusCard
    color: theme.warnSoft
    border.color: theme.warn
    Accessible.role: Accessible.StaticText
    Accessible.name: title + " " + text

    Icon { anchors.verticalCenter: parent.verticalCenter; x: 14; stroke: 2; path: "M12 4L21.5 20H2.5zM12 10v4.5M12 17.2v.3"; size: 26; color: theme.warn }
    Column {
        id: words
        x: 52; y: 12
        width: parent.width - 66
        spacing: 3
        Text {
            width: parent.width; wrapMode: Text.WordWrap; textFormat: Text.PlainText
            text: root.title
            color: theme.warn
            font { family: "Inter"; pixelSize: theme.textBody; weight: Font.Bold }
        }
        Text {
            width: parent.width; wrapMode: Text.WordWrap; textFormat: Text.PlainText
            text: root.text
            color: theme.ink
            font { family: "Inter"; pixelSize: theme.textBody }
        }
    }
}
