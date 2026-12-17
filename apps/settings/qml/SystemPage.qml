import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// The Pi's name, how you log in and what it starts to.
SettingsPage {
    Setting {
        title: qsTr("Name of this Pi")
        hint: qsTr("How the Pi is called on the network, for example %1.local.").arg(system.state.hostname)
        Row {
            spacing: 8
            TextField {
                id: nameField
                width: 200
                height: 36
                text: system.state.hostname
                font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale)
                validator: RegularExpressionValidator { regularExpression: /[A-Za-z0-9-]{1,63}/ }
                background: Rectangle { radius: 11; color: theme.field; border.color: nameField.activeFocus ? theme.accent : "transparent" }
                onAccepted: system.setHostname(text)
            }
            Btn {
                height: 36
                visible: nameField.text !== system.state.hostname && nameField.text !== ""
                primary: true
                label: qsTr("Save")
                onClicked: system.setHostname(nameField.text)
            }
        }
    }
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
    Setting {
        title: qsTr("Start to the desktop")
        hint: qsTr("Off: the Pi starts to a text console, for example to use it as a server.")
        Switch {
            on: system.state.desktop
            opacity: system.busy === "desktop" ? 0.5 : 1
            onClicked: system.setDesktop(!system.state.desktop)
        }
    }
    Setting {
        title: qsTr("Picture while starting")
        hint: qsTr("Shows a picture instead of text while the Pi starts.")
        Switch {
            on: system.state.splash
            opacity: system.busy === "splash" ? 0.5 : 1
            onClicked: system.setSplash(!system.state.splash)
        }
    }

    component PasswordField: TextField {
        width: 240; height: 36
        echoMode: TextInput.Password
        font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale)
        background: Rectangle { radius: 11; color: theme.field; border.color: parent.activeFocus ? theme.accent : "transparent" }
    }
}
