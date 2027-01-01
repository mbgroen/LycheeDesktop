import QtQuick
import QtQuick.Controls.Basic

// A large field, on the login screen and at the first start. `secret`: a password, with an eye to see what
// was typed; it is hidden again when the field is emptied.
TextField {
    id: root
    EditMenu { secret: root.secret }

    property bool secret: false
    property bool seen: false

    height: Math.max(theme.heightField, theme.textLarge + 24)
    font.family: "Inter"; font.pixelSize: theme.textLarge
    leftPadding: 16
    rightPadding: secret ? 48 : 16
    color: theme.ink
    placeholderTextColor: theme.faint
    selectionColor: theme.accent
    selectedTextColor: "white"
    echoMode: secret && !seen ? TextInput.Password : TextInput.Normal
    inputMethodHints: secret ? Qt.ImhSensitiveData | Qt.ImhNoPredictiveText : Qt.ImhNone
    onTextChanged: if (text === "") seen = false
    Accessible.name: placeholderText
    background: Rectangle {
        radius: theme.radiusControl; color: theme.field
        border.width: 2; border.color: root.activeFocus ? theme.accent : theme.highContrast ? theme.border : "transparent"
    }

    Rectangle {
        id: eye
        visible: root.secret
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        width: 34; height: 34; radius: height / 2
        color: eyeArea.containsMouse ? theme.hover : "transparent"
        function turn() { root.seen = !root.seen; }
        activeFocusOnTab: true
        Accessible.role: Accessible.CheckBox
        Accessible.name: qsTr("Show the password")
        Accessible.checkable: true
        Accessible.checked: root.seen
        Accessible.onPressAction: turn()
        Accessible.onToggleAction: turn()
        Keys.onSpacePressed: turn()
        Keys.onReturnPressed: turn()
        FocusRing { anchors.margins: 0 }
        Icon {
            anchors.centerIn: parent
            size: 20
            color: root.seen ? theme.dark : theme.muted
            path: "M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12zM12 9.2a2.8 2.8 0 1 0 0 5.6 2.8 2.8 0 0 0 0-5.6z"
                + (root.seen ? "" : "M4 20L20 4")
        }
        MouseArea { id: eyeArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { eye.turn(); root.forceActiveFocus(); } }
    }
}
