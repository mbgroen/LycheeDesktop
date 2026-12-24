import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// Network: the Pi's name, where it is on the network, the Wi-Fi networks it
// knows (order, forget, a hidden network), the firewall (firewall.py), the Wi-Fi
// country and a fixed address.
SettingsPage {
    id: page

    // A text field in the style of Settings
    component Field: TextField {
        width: 220; height: 36
        font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale)
        color: theme.ink
        placeholderTextColor: theme.faint
        background: Rectangle { radius: 11; color: theme.field; border.color: parent.activeFocus ? theme.accent : "transparent" }
    }
    // A small text button (Forget, Copy, arrows)
    component Small: Rectangle {
        property string label: ""
        property bool warn: false
        signal clicked()
        width: smallText.implicitWidth + 18; height: 28; radius: 14
        color: smallArea.containsMouse ? (warn ? "#8E1F3B" : theme.soft) : (warn ? "#B8304F" : theme.field)
        Text {
            id: smallText
            anchors.centerIn: parent
            text: parent.label
            color: parent.warn ? "white" : (smallArea.containsMouse ? theme.dark : theme.ink)
            font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); font.weight: Font.DemiBold
        }
        MouseArea { id: smallArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
    }
    component Heading: Text {
        topPadding: 22; bottomPadding: 4
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }

    Component.onCompleted: { network.refresh(); firewall.refresh(); }

    // ---- 1. The name of this Pi --------------------------------------------
    Setting {
        title: qsTr("Name of this computer")
        hint: qsTr("Other computers find the computer as %1.local.").arg(system.state.hostname)
        Row {
            spacing: 8
            Field {
                id: nameField
                width: 200
                text: system.state.hostname
                validator: RegularExpressionValidator { regularExpression: /[A-Za-z0-9-]{1,63}/ }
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

    // ---- The firewall --------------------------------------------------------
    Setting {
        id: wall
        readonly property var now: firewall.state
        readonly property bool blocked: now.other !== "" && !now.on && !now.failed   // somebody's own firewall
        title: qsTr("Firewall")
        hint: blocked ? qsTr("This computer already has a firewall that was set up outside Settings (%1). It stays as it is. To use this switch, turn that firewall off first.").arg(now.other)
              : now.failed ? qsTr("The firewall is turned on, but it did not start. Turn it off and on again.")
              : now.on && now.other !== "" ? qsTr("On. There is also a firewall that was set up outside Settings (%1): other computers only get in when both allow it.").arg(now.other)
              : now.on && now.open.length ? qsTr("On. Other computers can only reach what you turned on in Remote access: %1.").arg(now.open.map(o => o === "share" ? qsTr("shared folders") : o.toUpperCase()).join(", "))
              : now.on ? qsTr("On. Other computers cannot connect to this one. What you turn on in Remote access stays reachable.")
              : qsTr("Stops other computers from connecting to this one, except for what you turn on in Remote access.")
        Switch {
            objectName: "firewall"
            on: wall.now.on || wall.now.failed
            enabled: wall.now.known && !wall.blocked
            opacity: firewall.busy || !enabled ? 0.5 : 1
            onClicked: firewall.turn(!on)
        }
    }

    // ---- 2. This Pi on the network -----------------------------------------
    Heading { text: qsTr("This computer on the network") }
    Text {
        visible: network.devices.length === 0
        width: parent.width; wrapMode: Text.WordWrap
        topPadding: 6; bottomPadding: 12
        text: qsTr("The computer is not connected to a network. Choose a Wi-Fi network in the quick panel at the top right, or plug in a network cable.")
        font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.muted
    }
    Item {
        visible: network.devices.length > 0
        width: parent.width
        height: Math.max(devCol.implicitHeight, qr.visible ? qr.height + 24 : 0) + 12
        Column {
            id: devCol
            width: parent.width - (qr.visible ? qr.width + 24 : 0)
            spacing: 10
            topPadding: 8
            Repeater {
                model: network.devices
                Rectangle {
                    id: dev
                    required property var modelData
                    width: devCol.width
                    height: devInfo.implicitHeight + 24
                    radius: 14
                    color: theme.subtle
                    Column {
                        id: devInfo
                        x: 14; y: 12
                        width: parent.width - 28
                        spacing: 6
                        Text {
                            text: dev.modelData.wifi ? qsTr("Wi-Fi · %1").arg(dev.modelData.connection) : qsTr("Network cable")
                            font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink
                        }
                        Repeater {
                            model: [
                                { label: qsTr("Address"), value: dev.modelData.address, copy: true },
                                { label: qsTr("Router"), value: dev.modelData.gateway, copy: false },
                                { label: qsTr("DNS"), value: dev.modelData.dns, copy: false },
                                { label: qsTr("Hardware address"), value: dev.modelData.mac, copy: true }
                            ].filter(r => r.value)
                            Item {
                                required property var modelData
                                width: devInfo.width; height: 28
                                Text {
                                    width: 150; anchors.verticalCenter: parent.verticalCenter
                                    text: parent.modelData.label
                                    font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
                                }
                                Text {
                                    x: 150; anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 150 - 70; elide: Text.ElideRight
                                    text: parent.modelData.value
                                    font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.ink
                                }
                                Small {
                                    visible: parent.modelData.copy
                                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                    label: qsTr("Copy")
                                    onClicked: network.copy(parent.modelData.value)
                                }
                            }
                        }
                    }
                }
            }
        }
        Column {
            id: qr
            visible: network.qrFile !== ""
            anchors.right: parent.right
            y: 8
            spacing: 4
            Image {
                width: 112; height: 112
                source: network.qrFile ? "file://" + network.qrFile + "?v=" + network.qrVersion : ""
                sourceSize: Qt.size(224, 224)
                cache: false
                smooth: false
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: system.state.vnc ? qsTr("Scan for VNC") : qsTr("Scan for SSH")
                font.family: "Inter"; font.pixelSize: Math.round(11 * theme.textScale); color: theme.muted
            }
        }
    }

    // ---- 3. Wi-Fi networks the Pi knows ------------------------------------
    Heading { text: qsTr("Wi-Fi networks") }
    Text {
        width: parent.width; wrapMode: Text.WordWrap
        bottomPadding: 8
        text: network.wifi.length === 0 ? qsTr("The computer does not know any Wi-Fi network yet. Choose one in the quick panel at the top right.")
                                        : qsTr("The computer joins the first network in this list that is nearby.")
        font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
    }
    Repeater {
        model: network.wifi
        Item {
            id: net
            required property var modelData
            required property int index
            property bool sure: false
            width: parent.width; height: 46
            Timer { id: unsure; interval: 4000; onTriggered: net.sure = false }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - buttons.width - 16; elide: Text.ElideRight
                text: net.modelData.name + (net.modelData.connected ? "  ·  " + qsTr("connected") : "")
                font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale)
                font.weight: net.modelData.connected ? Font.DemiBold : Font.Normal
                color: net.modelData.connected ? theme.dark : theme.ink
            }
            Row {
                id: buttons
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                opacity: network.busy !== "" ? 0.5 : 1
                Small { label: "↑"; visible: net.index > 0; onClicked: network.move(net.modelData.uuid, -1) }
                Small { label: "↓"; visible: net.index < network.wifi.length - 1; onClicked: network.move(net.modelData.uuid, 1) }
                Small {
                    warn: net.sure
                    label: !net.sure ? qsTr("Forget") : net.modelData.connected ? qsTr("Forget and disconnect?") : qsTr("Sure?")
                    onClicked: {
                        if (!net.sure) { net.sure = true; unsure.restart(); }
                        else { net.sure = false; network.forget(net.modelData.uuid); }
                    }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: theme.line }
        }
    }
    Setting {
        id: hidden
        property bool open: false
        title: qsTr("Hidden network")
        hint: open ? qsTr("Type the name exactly, with the same capitals. Leave the password empty for an open network.")
                   : qsTr("A network that does not show its name in the list.")
        Column {
            spacing: 8
            Btn { visible: !hidden.open; label: qsTr("Join…"); onClicked: { hidden.open = true; hiddenName.forceActiveFocus(); } }
            Field { id: hiddenName; visible: hidden.open; placeholderText: qsTr("Network name"); onAccepted: hiddenPw.forceActiveFocus() }
            Field { id: hiddenPw; visible: hidden.open; placeholderText: qsTr("Password"); echoMode: TextInput.Password; onAccepted: joinBtn.clicked() }
            Row {
                visible: hidden.open
                spacing: 8
                Btn { label: qsTr("Cancel"); onClicked: { hiddenName.text = ""; hiddenPw.text = ""; hidden.open = false; } }
                Btn {
                    id: joinBtn
                    primary: true
                    label: network.busy === "hidden" ? qsTr("Joining…") : qsTr("Join")
                    onClicked: if (network.busy === "") network.joinHidden(hiddenName.text, hiddenPw.text)
                }
            }
        }
        Connections {
            target: network
            function onDone(t) { if (hidden.open) { hiddenName.text = ""; hiddenPw.text = ""; hidden.open = false; } }
        }
    }

    // ---- 4. Wi-Fi country ----------------------------------------------------
    Setting {
        title: qsTr("Wi-Fi country")
        hint: qsTr("Wi-Fi follows the rules of this country: which channels it may use.")
        Choice {
            options: system.choices("countries")
            value: system.state.country
            busy: system.busy === "country"
            onPicked: v => system.setCountry(v)
        }
    }

    // ---- 5. Fixed address (advanced) ----------------------------------------
    Heading { text: qsTr("Fixed address") }
    Text {
        width: parent.width; wrapMode: Text.WordWrap
        bottomPadding: 4
        text: qsTr("Normally the router gives the computer an address. Give it a fixed one when the computer works as a server, so others always find it at the same address.")
        font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
    }
    Item {
        id: fixed
        width: parent.width
        height: fixedCol.implicitHeight + 16
        visible: network.connections.length > 0
        property string uuid: ""
        property var current: ({ manual: false, address: "", gateway: "", dns: "" })
        property bool manual: false
        property bool confirm: false
        readonly property var conn: network.connections.find(c => c.uuid === uuid) || null
        function load() {
            if (!network.connections.find(c => c.uuid === uuid)) {
                const on = network.connections.find(c => c.connected) || network.connections[0];
                uuid = on ? on.uuid : "";
            }
            current = uuid ? network.ipv4(uuid) : ({ manual: false, address: "", gateway: "", dns: "" });
            manual = current.manual;
            const d = network.devices.find(x => conn && x.connection === conn.name);
            addr.text = current.address || (d && d.address ? d.address + "/" + (d.prefix || "24") : "");
            gw.text = current.gateway || (d ? d.gateway : "");
            dns.text = current.dns || (d ? d.dns : "");
            confirm = false;
        }
        Component.onCompleted: load()
        Connections { target: network; function onChanged() { if (!fixed.conn) fixed.load(); } }

        Column {
            id: fixedCol
            width: parent.width
            spacing: 0
            Setting {
                title: qsTr("Connection")
                Choice {
                    options: network.connections.map(c => ({ value: c.uuid, label: c.name }))
                    value: fixed.uuid
                    onPicked: v => { fixed.uuid = v; fixed.load(); }
                }
            }
            Setting {
                title: qsTr("Address")
                Seg {
                    width: 260
                    options: [{ value: "auto", label: qsTr("Automatic") }, { value: "manual", label: qsTr("Manual") }]
                    value: fixed.manual ? "manual" : "auto"
                    onPicked: v => { fixed.manual = v === "manual"; fixed.confirm = false; }
                }
            }
            Setting {
                visible: fixed.manual
                title: qsTr("IP address")
                hint: qsTr("With the size of the network, usually /24. For example 192.168.1.50/24.")
                Field { id: addr; placeholderText: "192.168.1.50/24" }
            }
            Setting {
                visible: fixed.manual
                title: qsTr("Router")
                hint: qsTr("Also called gateway.")
                Field { id: gw; placeholderText: "192.168.1.1" }
            }
            Setting {
                visible: fixed.manual
                title: qsTr("DNS servers")
                hint: qsTr("One or more, with a comma between them.")
                Field { id: dns; placeholderText: "192.168.1.1, 1.1.1.1" }
            }
            Item {
                width: parent.width
                height: saveCol.implicitHeight + 20
                visible: fixed.manual !== fixed.current.manual || fixed.manual
                Column {
                    id: saveCol
                    y: 12
                    width: parent.width
                    spacing: 8
                    Text {
                        visible: fixed.confirm
                        width: parent.width; wrapMode: Text.WordWrap
                        text: qsTr("The connection restarts with the new setting. If you are connected over VNC or SSH, you lose the connection for a moment; with a wrong address, the computer can only be reached again with a screen and keyboard.")
                        font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.isDark ? "#F08A9C" : "#8E1F3B"
                    }
                    Row {
                        spacing: 8
                        Btn { visible: fixed.confirm; label: qsTr("Cancel"); onClicked: fixed.load() }
                        Btn {
                            primary: true
                            label: network.busy === "ipv4" ? qsTr("One moment…") : fixed.confirm ? qsTr("Yes, use it") : qsTr("Use this setting")
                            onClicked: {
                                if (network.busy !== "") return;
                                if (!fixed.confirm) { fixed.confirm = true; return; }
                                fixed.confirm = false;
                                network.setIpv4(fixed.uuid, fixed.manual, addr.text, gw.text, dns.text);
                            }
                        }
                    }
                }
            }
        }
    }
    Item { width: 1; height: 20 }
}
