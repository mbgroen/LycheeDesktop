import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// How you log in, on the page People. (What the computer starts to is on the page Startup and speed, its name on Wi-Fi and network.)
Column {
    width: parent ? parent.width : 400

    PartHeading { part: "system"; text: qsTr("Login"); topPadding: 6 }
    Setting {
        id: pw
        property bool open: false
        title: qsTr("Your password")
        hint: open ? qsTr("At least 8 characters. You need it to log in, and for VNC.")
                   : qsTr("Used to log in, for VNC and for sudo.")
        function close() { pwCurrent.text = ""; pwNew.text = ""; pwAgain.text = ""; open = false; }
        function save() {
            if (system.busy !== "") return;
            if (pwNew.text !== pwAgain.text) { win.say(qsTr("The two new passwords are not the same."), true); return; }
            system.changePassword(pwCurrent.text, pwNew.text);
        }
        Connections {
            target: system
            function onPasswordDone(ok, t) { if (ok) pw.close(); else { pwCurrent.text = ""; pwCurrent.forceActiveFocus(); } }
        }
        Column {
            spacing: 8
            Btn { visible: !pw.open; label: qsTr("Change…"); onClicked: { pw.open = true; pwCurrent.forceActiveFocus(); } }
            PasswordField { id: pwCurrent; visible: pw.open; placeholderText: qsTr("Current password"); onAccepted: pwNew.forceActiveFocus() }
            PasswordField { id: pwNew; visible: pw.open; placeholderText: qsTr("New password"); onAccepted: pwAgain.forceActiveFocus() }
            PasswordField { id: pwAgain; visible: pw.open; placeholderText: qsTr("New password again"); onAccepted: pw.save() }
            Row {
                visible: pw.open
                spacing: 8
                Btn { label: qsTr("Cancel"); onClicked: pw.close() }
                Btn { primary: true; label: system.busy === "password" ? qsTr("One moment…") : qsTr("Change"); onClicked: pw.save() }
            }
        }
    }
    Setting {
        title: qsTr("Log in automatically")
        hint: system.state.autologin ? qsTr("The Pi starts without asking for your password.")
                                     : qsTr("The Pi asks for your password when it starts.")
        Switch {
            on: system.state.autologin
            opacity: system.busy === "autologin" ? 0.5 : 1
            onClicked: system.setAutologin(!system.state.autologin)
        }
    }
    Setting {
        visible: system.state.autologin
        title: qsTr("Ask for the password anyway")
        hint: qsTr("Starts with the lock screen, so the Pi starts by itself but nobody else can use it.")
        Switch {
            on: lock.values.lockAtStart
            onClicked: lock.set("lockAtStart", !lock.values.lockAtStart)
        }
    }

    component PasswordField: TextField {
        EditMenu {}
        width: 240; height: theme.heightControl
        echoMode: TextInput.Password
        font.family: "Inter"; font.pixelSize: theme.textBody
        background: Rectangle { radius: theme.radiusControl; color: theme.field; border.color: parent.activeFocus ? theme.accent : "transparent" }
    }
}
