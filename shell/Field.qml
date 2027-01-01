import QtQuick

// A rounded text field with a grey hint when it is empty.
Rectangle {
    id: root

    property alias text: input.text
    property string hint: ""
    signal accepted()
    function forceActiveFocus() { input.forceActiveFocus(); }

    implicitHeight: 32
    radius: Theme.radiusControl
    color: Theme.subtle
    border.color: input.activeFocus ? Theme.accent : "transparent"
    border.width: 1.5

    TextInput {
        id: input
        EditMenu { area: root }
        activeFocusOnTab: true
        Accessible.role: Accessible.EditableText
        Accessible.name: root.hint
        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
        verticalAlignment: TextInput.AlignVCenter
        font { family: Theme.font; pixelSize: Theme.textBody }
        color: Theme.ink
        selectionColor: Theme.accent
        clip: true
        onAccepted: root.accepted()
        Text { visible: input.text === "" && !input.activeFocus; text: root.hint; color: Theme.faint; font: input.font; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: mouse => { input.forceActiveFocus(); mouse.accepted = false; } }
}
