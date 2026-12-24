import QtQuick

// A small text button in a list (Forget, Copy, arrows)
Rectangle {
    property string label: ""
    property bool warn: false
    signal clicked()
    width: smallText.implicitWidth + 18; height: 28; radius: 14
    color: smallArea.containsMouse ? (warn ? "#8E1F3B" : theme.soft) : (warn ? "#B8304F" : theme.field)
    Text {
        id: smallText
        anchors.centerIn: parent
        text: parent.label
        color: parent.warn ? "white" : (smallArea.containsMouse ? theme.dark : theme.ink)
        font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); font.weight: Font.DemiBold
    }
    MouseArea { id: smallArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
}
