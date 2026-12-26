import QtQuick

// The name above a piece of a page. part: its key in ../pages.json, when a search finds this piece by itself.
Text {
    property string part: ""
    objectName: part ? "part-" + part : ""
    topPadding: 24; bottomPadding: 2
    width: parent ? parent.width : implicitWidth
    wrapMode: Text.WordWrap
    font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
    Accessible.role: Accessible.Heading
    Accessible.name: text
}
