import QtQuick
import Quickshell.Bluetooth as BT

// The page Bluetooth of the quick panel: the question of a device that is
// pairing, the paired devices and the devices nearby. Click a paired device for Connect, Disconnect and Forget;
// click a nearby one to pair with it.
Column {
    id: root

    // The switch in the head of the panel
    readonly property bool canSwitch: true
    readonly property bool on: Bluetooth.enabled
    readonly property bool busy: Bluetooth.busy
    function toggle() { Bluetooth.setEnabled(!on); }
    property string openDevice: ""     // address of the paired device whose buttons show

    Component.onCompleted: Bluetooth.scanning = true
    Component.onDestruction: Bluetooth.scanning = false

    function iconFor(d) {
        const k = Bluetooth.kind(d);
        return k === "keyboard" ? Icons.keyboard : k === "mouse" ? Icons.mouse
             : k === "headphones" ? Icons.headphones : k === "speaker" ? Icons.volume
             : k === "gamepad" ? Icons.gamepad : Icons.bluetooth;
    }

    function status(d) {
        if (d.pairing || Bluetooth.wanted[d.address]) return I18n.tr("pairing…");
        if (Bluetooth.failed === d.address) return I18n.tr("did not work");
        if (d.state === BT.BluetoothDeviceState.Connecting) return I18n.tr("connecting…");
        if (d.state === BT.BluetoothDeviceState.Disconnecting) return I18n.tr("disconnecting…");
        if (d.connected) return d.batteryAvailable ? I18n.tr("connected · %1%").arg(Math.round(d.battery * 100)) : I18n.tr("connected");
        return "";
    }

    PanelHint {
        text: !Bluetooth.enabled ? I18n.tr("Is off")
            : Bluetooth.adapter.discovering ? I18n.tr("Looking for devices…")
            : I18n.tr("Choose a device")
    }

    // ---------- A question while pairing ----------
    Rectangle {
        id: ask
        readonly property var req: Bluetooth.request
        readonly property bool needsInput: !!req && (req.type === "pin" || req.type === "passkey")
        visible: !!req
        width: parent.width
        height: askCol.implicitHeight + 24
        radius: Theme.radiusCard
        color: Theme.accentSoft

        Column {
            id: askCol
            x: 14; y: 12
            width: parent.width - 28
            spacing: 8

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                color: Theme.ink
                font { family: Theme.font; pixelSize: Theme.textBody }
                text: {
                    const r = ask.req;
                    if (!r) return "";
                    if (r.type === "confirm") return I18n.tr("Does %1 show this code?").arg(r.name);
                    if (r.type === "display") return I18n.tr("Type this code on %1, then press Enter:").arg(r.name);
                    if (r.type === "pin") return I18n.tr("Enter the PIN of %1. It is often 0000 or 1234.").arg(r.name);
                    if (r.type === "passkey") return I18n.tr("Enter the code that %1 shows.").arg(r.name);
                    return I18n.tr("%1 wants to pair with this Pi. Allow it?").arg(r.name);
                }
            }
            // The code, big
            Text {
                visible: !!ask.req && (ask.req.type === "confirm" || ask.req.type === "display")
                text: ask.req && ask.req.passkey ? ask.req.passkey.replace(/(\d{3})(\d{3})/, "$1 $2") : ""
                color: Theme.ink
                font { family: Theme.font; pixelSize: Theme.textDisplay; weight: Font.Bold; letterSpacing: 2 }
            }
            // A field for a PIN or passkey
            Rectangle {
                visible: ask.needsInput
                width: parent.width; height: Theme.heightControl; radius: Theme.radiusControl
                color: Theme.card
                border.color: code.activeFocus ? Theme.accent : "transparent"
                TextInput {
                    id: code
                    EditMenu { area: parent.parent }
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    verticalAlignment: TextInput.AlignVCenter
                    font { family: Theme.font; pixelSize: Theme.textBody }
                    color: Theme.ink
                    clip: true
                    maximumLength: 16
                    inputMethodHints: ask.req && ask.req.type === "passkey" ? Qt.ImhDigitsOnly : Qt.ImhNone
                    validator: RegularExpressionValidator { regularExpression: ask.req && ask.req.type === "passkey" ? /\d{0,6}/ : /.*/ }
                    onVisibleChanged: if (visible) { text = ""; forceActiveFocus(); }
                    onAccepted: if (text !== "") Bluetooth.answer(true, text)
                }
            }
            Row {
                anchors.right: parent.right
                spacing: 6
                Btn {
                    small: true; quiet: true; label: ask.req && ask.req.type === "display" ? I18n.tr("Stop") : I18n.tr("No")
                    onClicked: {
                            const r = ask.req;
                            const d = r ? Bluetooth.byPath(r.device) : null;
                            Bluetooth.answer(false);
                            if (r && r.type === "display") Bluetooth.cancel(d);
                        }
                }
                Btn {
                    visible: !!ask.req && ask.req.type !== "display"
                    opacity: ask.needsInput && code.text === "" ? 0.5 : 1
                    small: true; primary: true; label: ask.req && ask.req.type === "authorize" ? I18n.tr("Allow") : ask.needsInput ? I18n.tr("Pair") : I18n.tr("Yes")
                    onClicked: {
                            if (ask.needsInput && code.text === "") return;
                            Bluetooth.answer(true, ask.needsInput ? code.text : "");
                        }
                }
            }
        }
    }

    // ---------- Paired devices ----------
    PanelHint { group: true; visible: Bluetooth.enabled && Bluetooth.paired.length > 0; text: I18n.tr("My devices") }
    Repeater {
        model: Bluetooth.enabled ? Bluetooth.paired : []
        Column {
            id: dev
            required property var modelData
            readonly property bool open: root.openDevice === modelData.address
            width: root.width

            PanelRow {
                width: parent.width
                icon: root.iconFor(dev.modelData)
                title: dev.modelData.name
                current: dev.modelData.connected
                quiet: dev.open ? Theme.subtle : "transparent"
                side: root.status(dev.modelData)
                sideColor: Bluetooth.failed === dev.modelData.address ? Theme.danger : Theme.accentDark
                onClicked: root.openDevice = dev.open ? "" : dev.modelData.address
            }

            // Connect or disconnect, and forget
            Row {
                visible: dev.open
                x: 40
                spacing: 6
                topPadding: 4; bottomPadding: 8
                Btn {
                    small: true; primary: true; label: dev.modelData.connected ? I18n.tr("Disconnect") : I18n.tr("Connect")
                    onClicked: {
                        if (dev.modelData.connected) dev.modelData.disconnect();
                        else dev.modelData.connect();
                        root.openDevice = "";
                    }
                }
                Btn {
                    small: true; quiet: true; label: I18n.tr("Forget")
                    onClicked: { root.openDevice = ""; dev.modelData.forget(); }
                }
            }
        }
    }

    // ---------- Nearby ----------
    PanelHint {
        group: Bluetooth.nearby.length > 0
        visible: Bluetooth.enabled
        text: Bluetooth.nearby.length > 0 ? I18n.tr("Nearby") : I18n.tr("No other devices found yet. Make sure the device is in pairing mode.")
    }
    Repeater {
        model: Bluetooth.enabled ? Bluetooth.nearby.slice(0, 8) : []
        PanelRow {
            id: near
            required property var modelData
            width: root.width
            icon: root.iconFor(modelData)
            iconColor: Theme.inkMuted
            title: modelData.name
            side: root.status(modelData) || (hovered || activeFocus ? I18n.tr("pair") : "")
            sideColor: Bluetooth.failed === modelData.address ? Theme.danger : Theme.accentDark
            onClicked: {
                const d = modelData;
                if (d.pairing || Bluetooth.wanted[d.address]) Bluetooth.cancel(d);
                else Bluetooth.pair(d);
            }
        }
    }
}
