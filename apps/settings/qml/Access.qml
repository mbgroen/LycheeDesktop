import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// SSH and VNC, the same switches as in the quick panel, and sharing folders with
// a Mac or PC (sharing.py).
SettingsPage {
    id: page

    property bool typing: false        // the password for sharing is being chosen
    property bool turnOn: false        // … because the switch was turned on
    property string removing: ""       // the shared folder that asks "Stop sharing?"
    readonly property var share: sharing.state

    Component.onCompleted: { system.refresh(); sharing.refresh(); }

    function askPassword(on) { turnOn = on; typing = true; pw.forceActiveFocus(); }
    function endPassword() { typing = false; turnOn = false; pw.text = ""; again.text = ""; }
    Connections {
        target: sharing
        function onDone(t) { page.endPassword(); }
    }

    Setting {
        title: "SSH"
        hint: qsTr("Log in to a terminal on this computer from another computer.")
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
        text: !computer.has.pi ? qsTr("The computer's address with a QR code is in the quick panel, under This computer, Remote access.")
            : qsTr("Raspberry Pi Connect and the computer's address with a QR code are in the quick panel, under This computer, Remote access.")
        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
    }

    // ---- sharing folders ---------------------------------------------------------
    Text {
        topPadding: 26; bottomPadding: 6
        text: qsTr("Share folders")
        font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }
    Setting {
        visible: !page.share.installed
        title: qsTr("Sharing is not installed")
        hint: qsTr("Open folders of this computer on a Mac or PC in your network, with Samba.")
        Btn {
            primary: true
            label: sharing.busy === "install" ? qsTr("One moment…") : qsTr("Install")
            onClicked: sharing.install()
        }
    }
    Setting {
        visible: page.share.installed
        title: qsTr("Share folders on the network")
        hint: !page.share.on ? qsTr("Open folders of this computer on a Mac or PC in your network.")
              : qsTr("Mac: Finder → Network, or Go → Connect to Server: %1. Windows: type %2 in the address bar of Explorer. Log in as %3 with the password for sharing.")
                .arg("smb://" + page.share.address).arg("\\\u2060\\\u2060" + page.share.address).arg(page.share.user)   // \u2060: no new line here
        Switch {
            objectName: "share"
            on: page.share.on
            opacity: sharing.busy === "on" ? 0.5 : 1
            onClicked: page.share.on ? sharing.turn(false) : page.share.password ? sharing.turn(true) : page.askPassword(true)
        }
    }
    Setting {
        visible: page.share.installed
        title: qsTr("Password for sharing")
        hint: page.typing ? qsTr("At least 8 characters. Choose another one than your login password.")
              : page.share.password ? qsTr("Only for shared folders; your login password stays as it is.")
              : qsTr("Not chosen yet. You need it on the other computer.")
        Column {       // hidden things in a Column take no room
            spacing: 8
            Btn {
                visible: !page.typing
                label: page.share.password ? qsTr("Change…") : qsTr("Choose…")
                onClicked: page.askPassword(false)
            }
            Field { id: pw; visible: page.typing; placeholderText: qsTr("Password"); onAccepted: again.forceActiveFocus() }
            Field { id: again; visible: page.typing; placeholderText: qsTr("Password again"); onAccepted: save.clicked() }
            Row {
                visible: page.typing
                anchors.right: parent.right
                spacing: 8
                Btn { label: qsTr("Cancel"); onClicked: page.endPassword() }
                Btn {
                    id: save
                    primary: true
                    label: page.turnOn ? qsTr("Save and turn on") : qsTr("Save")
                    onClicked: sharing.setPassword(pw.text, again.text, page.turnOn)
                }
            }
        }
    }

    Repeater {
        model: page.share.installed ? page.share.shares : []
        delegate: Setting {
            required property var modelData
            title: modelData.name
            hint: modelData.missing ? qsTr("This folder is not there now.") : modelData.place
            Row {
                spacing: 8
                Seg {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(Math.max(Math.round(230 * Math.max(1, theme.textScale)), implicitWidth), page.width - stop.width - 8)
                    options: [{ value: "read", label: qsTr("Look only") }, { value: "write", label: qsTr("Change files") }]
                    value: modelData.write ? "write" : "read"
                    onPicked: v => { if (v !== value) sharing.setWrite(modelData.name, v === "write"); }
                }
                Btn {
                    id: stop
                    anchors.verticalCenter: parent.verticalCenter
                    label: page.removing === modelData.name ? qsTr("Stop sharing?") : qsTr("Stop")
                    primary: page.removing === modelData.name
                    onClicked: {
                        if (page.removing === modelData.name) { page.removing = ""; sharing.remove(modelData.name); }
                        else page.removing = modelData.name;
                    }
                }
            }
        }
    }

    Setting {
        visible: page.share.installed
        title: qsTr("Share a folder")
        hint: qsTr("From your home folder or a drive.")
        Btn {
            label: sharing.busy === "choose" ? qsTr("One moment…") : qsTr("Choose a folder…")
            onClicked: sharing.choose()
        }
    }
    Item { width: 1; height: 20 }

    component Field: TextField {
        width: 240; height: theme.heightControl
        echoMode: TextInput.Password
        font.family: "Inter"; font.pixelSize: theme.textBody
        background: Rectangle { radius: theme.radiusControl; color: theme.field; border.color: parent.activeFocus ? theme.accent : "transparent" }
    }
}
