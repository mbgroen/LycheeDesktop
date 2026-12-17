import QtQuick
import "../../common/qml"

// SSH and VNC, the same switches as in the quick panel.
SettingsPage {
    Component.onCompleted: system.refresh()

    Setting {
        title: "SSH"
        hint: qsTr("Log in to a terminal on this Pi from another computer.")
        Switch {
            on: system.state.ssh
            opacity: system.busy === "ssh" ? 0.5 : 1
            onClicked: system.setAccess("ssh", !system.state.ssh)
        }
    }
    Setting {
        title: "VNC"
        hint: qsTr("See and use this desktop from another computer.")
        Switch {
            on: system.state.vnc
            opacity: system.busy === "vnc" ? 0.5 : 1
            onClicked: system.setAccess("vnc", !system.state.vnc)
        }
    }
    Text {
        topPadding: 14
        width: parent.width
        wrapMode: Text.WordWrap
        text: qsTr("Raspberry Pi Connect and the Pi's address with a QR code are in the quick panel, under Remote access.")
        font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
    }
}
