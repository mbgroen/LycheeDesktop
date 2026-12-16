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
                font.family: "Inter"; font.pixelSize: 13
                validator: RegularExpressionValidator { regularExpression: /[A-Za-z0-9-]{1,63}/ }
                background: Rectangle { radius: 11; color: "#EEF0F4"; border.color: nameField.activeFocus ? theme.accent : "transparent" }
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
}
