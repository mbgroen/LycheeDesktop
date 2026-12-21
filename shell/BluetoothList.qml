import QtQuick
import Quickshell.Bluetooth as BT

// The Bluetooth part of the quick panel, below the Bluetooth tile: on/off,
// the question of a device that is pairing, the paired devices and the
// devices nearby. Click a paired device for Connect, Disconnect and Forget;
// click a nearby one to pair with it.
Rectangle {
    id: root

    property string openDevice: ""     // address of the paired device whose buttons show

    height: col.implicitHeight + 16
    radius: 16
    color: Theme.card
    border.color: Theme.accent
    border.width: 2

    onVisibleChanged: openDevice = ""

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

    Column {
        id: col
        x: 8; y: 8
        width: parent.width - 16

        // Bluetooth on or off
        Item {
            width: parent.width
            height: 44
            Column {
                x: 8; anchors.verticalCenter: parent.verticalCenter
                Text {
                    text: "Bluetooth"
                    color: Theme.ink
                    font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
                }
                Text {
                    text: !Bluetooth.enabled ? I18n.tr("Is off")
                        : Bluetooth.adapter.discovering ? I18n.tr("Looking for devices…")
                        : I18n.tr("Choose a device")
                    color: Theme.inkMuted
                    font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale) }
                }
            }
            Switch {
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                name: "Bluetooth"
                on: Bluetooth.enabled
                busy: Bluetooth.busy
                onClicked: Bluetooth.setEnabled(!on)
            }
        }

        // ---------- A question while pairing ----------
        Rectangle {
            id: ask
            readonly property var req: Bluetooth.request
            readonly property bool needsInput: !!req && (req.type === "pin" || req.type === "passkey")
            visible: !!req
            x: 8
            width: parent.width - 16
            height: askCol.implicitHeight + 20
            radius: 10
            color: Theme.accentSoft

            Column {
                id: askCol
                x: 10; y: 10
                width: parent.width - 20
                spacing: 8

                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: Theme.ink
                    font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale) }
                    text: {
                        const r = ask.req;
                        if (!r) return "";
                        if (r.type === "confirm") return I18n.tr("Does %1 show this code?").arg(r.name);
                        if (r.type === "display") return I18n.tr("Type this code on %1, then press Enter:").arg(r.name);
                        if (r.type === "pin") return I18n.tr("Enter the PIN of %1. It is often 0000 or 1234.").arg(r.name);
                        if (r.type === "passkey") return I18n.tr("Enter the code that %1 shows.").arg(r.name);
                        return I18n.tr("%1 wants to pair with this Raspberry Pi. Allow it?").arg(r.name);
                    }
                }
                // The code, big
                Text {
                    visible: !!ask.req && (ask.req.type === "confirm" || ask.req.type === "display")
                    text: ask.req && ask.req.passkey ? ask.req.passkey.replace(/(\d{3})(\d{3})/, "$1 $2") : ""
                    color: Theme.ink
                    font { family: Theme.font; pixelSize: 26; weight: Font.Bold; letterSpacing: 2 }
                }
                // A field for a PIN or passkey
                Rectangle {
                    visible: ask.needsInput
                    width: parent.width; height: 34; radius: 10
                    color: Theme.card
                    border.color: code.activeFocus ? Theme.accent : "transparent"
                    TextInput {
                        id: code
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        verticalAlignment: TextInput.AlignVCenter
                        font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale) }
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
                    Rectangle {
                        width: 86; height: 26; radius: 8
                        color: Theme.card
                        Text {
                            anchors.centerIn: parent
                            text: ask.req && ask.req.type === "display" ? I18n.tr("Stop") : I18n.tr("No")
                            color: Theme.ink; font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const r = ask.req;
                                const d = r ? Bluetooth.byPath(r.device) : null;
                                Bluetooth.answer(false);
                                if (r && r.type === "display") Bluetooth.cancel(d);
                            }
                        }
                    }
                    Rectangle {
                        visible: !!ask.req && ask.req.type !== "display"
                        width: 86; height: 26; radius: 8
                        color: Theme.accent
                        opacity: ask.needsInput && code.text === "" ? 0.5 : 1
                        Text {
                            anchors.centerIn: parent
                            text: ask.req && ask.req.type === "authorize" ? I18n.tr("Allow") : ask.needsInput ? I18n.tr("Pair") : I18n.tr("Yes")
                            color: "white"; font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (ask.needsInput && code.text === "") return;
                                Bluetooth.answer(true, ask.needsInput ? code.text : "");
                            }
                        }
                    }
                }
            }
        }

        // ---------- Paired devices ----------
        Text {
            visible: Bluetooth.enabled && Bluetooth.paired.length > 0
            x: 8; topPadding: 6; bottomPadding: 2
            text: I18n.tr("My devices")
            color: Theme.inkMuted
            font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale); weight: Font.DemiBold }
        }
        Repeater {
            model: Bluetooth.enabled ? Bluetooth.paired : []
            Column {
                id: dev
                required property var modelData
                readonly property bool open: root.openDevice === modelData.address
                width: col.width

                Rectangle {
                    width: parent.width; height: 40; radius: 10
                    color: devMouse.containsMouse || dev.open ? Theme.subtle : "transparent"
                    Row {
                        x: 8; anchors.verticalCenter: parent.verticalCenter
                        spacing: 10
                        Icon { path: root.iconFor(dev.modelData); size: 17; color: dev.modelData.connected ? Theme.accentDark : Theme.ink }
                        Text {
                            width: col.width - 150; elide: Text.ElideRight
                            text: dev.modelData.name
                            color: Theme.ink
                            font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: dev.modelData.connected ? Font.Bold : Font.Medium }
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    Text {
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        text: root.status(dev.modelData)
                        color: Bluetooth.failed === dev.modelData.address ? "#C93C3C" : Theme.accentDark
                        font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale); weight: Font.DemiBold }
                    }
                    MouseArea {
                        id: devMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.openDevice = dev.open ? "" : dev.modelData.address
                    }
                }

                // Connect or disconnect, and forget
                Row {
                    visible: dev.open
                    x: 35
                    spacing: 6
                    topPadding: 2; bottomPadding: 8
                    Rectangle {
                        width: 110; height: 28; radius: 8
                        color: Theme.accent
                        Text {
                            anchors.centerIn: parent
                            text: dev.modelData.connected ? I18n.tr("Disconnect") : I18n.tr("Connect")
                            color: "white"; font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (dev.modelData.connected) dev.modelData.disconnect();
                                else dev.modelData.connect();
                                root.openDevice = "";
                            }
                        }
                    }
                    Rectangle {
                        width: 90; height: 28; radius: 8
                        color: Theme.subtle
                        Text { anchors.centerIn: parent; text: I18n.tr("Forget"); color: Theme.ink; font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold } }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { root.openDevice = ""; dev.modelData.forget(); }
                        }
                    }
                }
            }
        }

        // ---------- Nearby ----------
        Text {
            visible: Bluetooth.enabled
            x: 8; topPadding: 6; bottomPadding: 2
            text: Bluetooth.nearby.length > 0 ? I18n.tr("Nearby") : I18n.tr("No other devices found yet. Make sure the device is in pairing mode.")
            width: col.width - 16
            wrapMode: Text.WordWrap
            color: Theme.inkMuted
            font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale); weight: Bluetooth.nearby.length > 0 ? Font.DemiBold : Font.Normal }
        }
        Repeater {
            model: Bluetooth.enabled ? Bluetooth.nearby.slice(0, 8) : []
            Rectangle {
                id: near
                required property var modelData
                width: col.width; height: 40; radius: 10
                color: nearMouse.containsMouse ? Theme.subtle : "transparent"
                Row {
                    x: 8; anchors.verticalCenter: parent.verticalCenter
                    spacing: 10
                    Icon { path: root.iconFor(near.modelData); size: 17; color: Theme.inkMuted }
                    Text {
                        width: col.width - 150; elide: Text.ElideRight
                        text: near.modelData.name
                        color: Theme.ink
                        font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.Medium }
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                Text {
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: root.status(near.modelData) || (nearMouse.containsMouse ? I18n.tr("pair") : "")
                    color: Bluetooth.failed === near.modelData.address ? "#C93C3C" : Theme.accentDark
                    font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale); weight: Font.DemiBold }
                }
                MouseArea {
                    id: nearMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const d = near.modelData;
                        if (d.pairing || Bluetooth.wanted[d.address]) Bluetooth.cancel(d);
                        else Bluetooth.pair(d);
                    }
                }
            }
        }
    }
}
