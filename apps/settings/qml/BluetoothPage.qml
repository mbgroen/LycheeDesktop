import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// Bluetooth: on or off, your paired devices and pairing a new one.
SettingsPage {
    id: page

    readonly property var s: bluetooth.state
    property string open: ""        // the paired device whose settings show
    property string forgetting: ""  // the device that asks "Forget?"

    Component.onCompleted: bluetooth.watch(true)
    Component.onDestruction: bluetooth.watch(false)

    function status(d) {
        if (d.busy === "connect") return qsTr("Connecting…");
        if (d.busy === "disconnect") return qsTr("Disconnecting…");
        if (!d.connected) return qsTr("Not connected");
        return d.battery >= 0 ? qsTr("Connected · battery %1%").arg(d.battery) : qsTr("Connected");
    }

    Setting {
        title: "Bluetooth"
        hint: !page.s.available ? qsTr("This Pi has no Bluetooth, or it is switched off in the boot settings.")
            : page.s.on ? qsTr("Other devices see this Pi as “%1”.").arg(page.s.name) : qsTr("Is off.")
        Switch {
            visible: page.s.available
            on: page.s.on
            onClicked: bluetooth.setOn(!on)
        }
    }

    // ---- your devices ----------------------------------------------------------
    Setting {
        visible: page.s.on && page.s.paired.length === 0
        title: qsTr("My devices")
        hint: qsTr("No paired devices yet.")
    }
    Repeater {
        model: page.s.on ? page.s.paired.length : 0
        delegate: Column {
            id: entry
            required property int index
            readonly property var d: page.s.paired[index] || ({})
            readonly property bool shown: page.open === d.path
            width: parent.width

            Setting {
                title: entry.d.name || ""
                hint: page.status(entry.d)
                Row {
                    spacing: 8
                    Btn {
                        label: entry.d.connected ? qsTr("Disconnect") : qsTr("Connect")
                        opacity: entry.d.busy ? 0.5 : 1
                        onClicked: entry.d.connected ? bluetooth.disconnectDevice(entry.d.path)
                                                     : bluetooth.connectDevice(entry.d.path)
                    }
                    Btn {
                        label: entry.shown ? qsTr("Close") : qsTr("Change")
                        onClicked: { page.forgetting = ""; page.open = entry.shown ? "" : entry.d.path; }
                    }
                }
            }
            Setting {
                visible: entry.shown
                title: qsTr("Name")
                hint: qsTr("Leave empty for the device's own name.")
                Row {
                    spacing: 8
                    TextField {
                        id: nameField
                        EditMenu {}
                        width: 220; height: theme.heightControl
                        font.family: "Inter"; font.pixelSize: theme.textBody
                        background: Rectangle { radius: theme.radiusControl; color: theme.field }
                        onVisibleChanged: if (visible) text = entry.d.name || ""
                        onAccepted: bluetooth.rename(entry.d.path, text)
                    }
                    Btn { height: theme.heightControl; primary: true; label: qsTr("Save"); onClicked: bluetooth.rename(entry.d.path, nameField.text) }
                }
            }
            Setting {
                visible: entry.shown
                title: qsTr("Connect by itself")
                hint: qsTr("The device is trusted: it may connect to this Pi without asking.")
                Switch {
                    on: entry.d.trusted === true
                    onClicked: bluetooth.setTrusted(entry.d.path, !on)
                }
            }
            Setting {
                visible: entry.shown
                title: qsTr("Forget this device")
                hint: page.forgetting === entry.d.path ? qsTr("To use it again you pair it again.") : ""
                Btn {
                    primary: page.forgetting === entry.d.path
                    label: page.forgetting === entry.d.path ? qsTr("Yes, forget it") : qsTr("Forget")
                    onClicked: {
                        if (page.forgetting !== entry.d.path) { page.forgetting = entry.d.path; return; }
                        page.open = ""; page.forgetting = "";
                        bluetooth.forget(entry.d.path);
                    }
                }
            }
        }
    }

    // ---- a new device ------------------------------------------------------------
    Setting {
        visible: page.s.on
        title: qsTr("Add a device")
        hint: qsTr("Put the device in pairing mode. If it asks for a code, the question shows in the panel at the top right of the screen.")
    }
    Repeater {
        model: page.s.on ? page.s.nearby.length : 0
        delegate: Setting {
            id: found
            required property int index
            readonly property var d: page.s.nearby[index] || ({})
            title: d.name || ""
            Btn {
                label: found.d.busy === "pair" ? qsTr("Pairing…") : qsTr("Pair")
                opacity: found.d.busy ? 0.5 : 1
                onClicked: bluetooth.pair(found.d.path)
            }
        }
    }
    Text {
        visible: page.s.on && page.s.nearby.length === 0
        width: parent.width
        topPadding: 10
        text: qsTr("Looking for devices…")
        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
    }
}
