import QtQuick

// A button on the landscape, where there is no window: the bottom row of the login screen and of the first
// start. `warn`: click once more to do it.
Rectangle {
    id: root

    property string label: ""
    property string icon: ""
    property string name: label         // for the screen reader, when there is only an icon
    property bool warn: false
    signal clicked()

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: name
    Accessible.onPressAction: clicked()
    Keys.onSpacePressed: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    FocusRing { border.color: theme.ink }

    implicitHeight: Math.max(theme.heightControl, text.implicitHeight + 16)
    implicitWidth: row.implicitWidth + 28
    radius: height / 2
    color: warn ? theme.accent : area.containsMouse || theme.highContrast ? theme.card : Qt.alpha(theme.card, 0.86)
    border.width: theme.highContrast ? 1 : 0
    border.color: theme.border
    Behavior on color { ColorAnimation { duration: theme.fast } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Icon { visible: root.icon !== ""; path: root.icon; size: 17; color: text.color; anchors.verticalCenter: parent.verticalCenter }
        Text {
            id: text
            visible: root.label !== ""
            text: root.label
            anchors.verticalCenter: parent.verticalCenter
            font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold
            color: root.warn ? "white" : theme.ink
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
