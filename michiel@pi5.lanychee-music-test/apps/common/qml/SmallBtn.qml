import QtQuick

// A small text button in a list (Forget, Copy, arrows). `warn`: it takes something away.
Rectangle {
    id: root

    property string label: ""
    property bool warn: false
    signal clicked()

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.onPressAction: root.clicked()
    Keys.onSpacePressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
    FocusRing {}

    width: text.implicitWidth + 24
    height: Math.max(theme.heightCompact, text.implicitHeight + 10)
    radius: height / 2
    color: warn ? (area.containsMouse ? theme.deep : theme.accent) : area.containsMouse ? theme.hover : theme.field
    Behavior on color { ColorAnimation { duration: theme.fast } }

    Text {
        id: text
        anchors.centerIn: parent
        text: root.label
        color: root.warn ? "white" : theme.ink
        font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
