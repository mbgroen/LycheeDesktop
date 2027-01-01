import QtQuick
import "../../common/qml"

// Asks for the AirPlay password of a speaker (a Mac or Apple TV set to "Require
// password"). Music checks it with the speaker before it keeps it.
Item {
    id: root

    property string speaker: ""
    property string node: ""
    property bool wrong: false
    property bool checking: false
    visible: false

    function ask(name, n, wasWrong) {
        speaker = name; node = n; wrong = wasWrong; checking = false;
        if (!visible) pw.text = "";
        visible = true;
        pw.forceActiveFocus();
    }
    function send() {
        if (pw.text === "" || checking) return;
        checking = true;
        speakers.setPassword(node, pw.text);
    }
    Connections {
        target: speakers
        function onNeedsPassword(name, n, wasWrong) { root.ask(name, n, wasWrong); }
        function onPasswordSaved(name) { root.visible = false; pw.text = ""; win.say(qsTr("The password of %1 is saved. It plays there in a few seconds.").arg(name), false); }
        function onWarn(t) { root.checking = false; }
    }

    Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.35; bottomLeftRadius: win.corner; bottomRightRadius: win.corner }
    MouseArea { anchors.fill: parent }    // nothing behind it can be clicked

    Rectangle {
        anchors.centerIn: parent
        width: 420
        height: col.height + 44
        radius: theme.radiusPanel
        color: theme.card
        border.color: win.line

        Column {
            id: col
            x: 24; y: 22
            width: parent.width - 48
            spacing: 12

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: qsTr("Password for %1").arg(root.speaker)
                font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: win.ink
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: root.wrong ? qsTr("That password is not right. Try again.")
                                 : qsTr("This speaker asks for its AirPlay password. You only type it once: this Pi keeps it.")
                font.family: "Inter"; font.pixelSize: theme.textBody
                color: root.wrong ? theme.danger : win.muted
            }
            Rectangle {
                width: parent.width; height: 40; radius: theme.radiusControl
                color: theme.field
                border.color: pw.activeFocus ? theme.accent : "transparent"
                border.width: 1.5
                TextInput {
                    id: pw
                    EditMenu { area: parent.parent }
                    anchors { left: parent.left; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    echoMode: TextInput.Password
                    font.family: "Inter"; font.pixelSize: theme.textBody; color: win.ink
                    clip: true
                    onAccepted: root.send()
                    Keys.onEscapePressed: root.visible = false
                }
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: qsTr("It is set in the speaker's own settings or app.")
                font.family: "Inter"; font.pixelSize: theme.textSmall; color: win.muted
            }
            Row {
                anchors.right: parent.right
                spacing: 8
                Btn { label: qsTr("Cancel"); onClicked: root.visible = false }
                Btn { primary: true; label: root.checking ? qsTr("Checking…") : qsTr("Save"); onClicked: root.send() }
            }
        }
    }
}
