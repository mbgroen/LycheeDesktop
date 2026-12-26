import QtQuick

// The name above a step: what to do now.
Text {
    width: parent ? parent.width : implicitWidth
    topPadding: 4; bottomPadding: 8
    wrapMode: Text.WordWrap
    font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
    Accessible.role: Accessible.Heading
    Accessible.name: text
}
