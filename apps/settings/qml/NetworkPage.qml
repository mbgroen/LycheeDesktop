import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// Network: the Pi's name, where it is on the network, the Wi-Fi networks nearby (WifiNearby.qml) and
// those it knows (order, forget, a hidden network), the Wi-Fi country and a fixed address. The firewall
// and VPN connections have pages of their own (FirewallPage.qml, VpnPage.qml).
SettingsPage {
    id: page

    component Heading: Text {
        topPadding: 22; bottomPadding: 4
        font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
    }

    Component.onCompleted: { network.refresh(); tweaks.refresh(); }

    // ---- 1. The name of this Pi --------------------------------------------
    Setting {
        title: qsTr("Name of this computer")
        hint: qsTr("Other computers find the computer as %1.local.").arg(system.state.hostname)
        Row {
            spacing: 8
            PageField {
                id: nameField
                width: 200
                text: system.state.hostname
                validator: RegularExpressionValidator { regularExpression: /[A-Za-z0-9-]{1,63}/ }
                onAccepted: system.setHostname(text)
            }
            Btn {
                height: theme.heightControl
                visible: nameField.text !== system.state.hostname && nameField.text !== ""
                primary: true
                label: qsTr("Save")
                onClicked: system.setHostname(nameField.text)
            }
        }
    }

    // ---- 2. This Pi on the network -----------------------------------------
    Heading { text: qsTr("This computer on the network") }
    Text {
        visible: network.devices.length === 0
        width: parent.width; wrapMode: Text.WordWrap
        topPadding: 6; bottomPadding: 12
        text: qsTr("The computer is not connected to a network. Choose a Wi-Fi network below, or plug in a network cable.")
        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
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
                    radius: theme.radiusCard
                    color: theme.subtle
                    Column {
                        id: devInfo
                        x: 14; y: 12
                        width: parent.width - 28
                        spacing: 6
                        Text {
                            text: dev.modelData.wifi ? qsTr("Wi-Fi · %1").arg(dev.modelData.connection) : qsTr("Network cable")
                            font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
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
                                id: fact
                                // Large letters or a small window: the label above its value
                                readonly property bool stacked: devInfo.width < 150 + 180 * theme.textScale + 36 * theme.textScale
                                readonly property real labels: stacked ? 0 : 150
                                width: devInfo.width
                                height: stacked ? name.implicitHeight + Math.max(32, Math.round(24 * theme.textScale)) : Math.max(32, Math.round(24 * theme.textScale))
                                Text {
                                    id: name
                                    width: fact.stacked ? fact.width : fact.labels - 8; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11
                                    y: fact.stacked ? 2 : Math.round((fact.height - height) / 2)
                                    text: parent.modelData.label
                                    font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
                                }
                                Text {
                                    x: fact.labels; anchors.bottom: fact.stacked ? parent.bottom : undefined
                                    anchors.bottomMargin: 4; anchors.verticalCenter: fact.stacked ? undefined : parent.verticalCenter
                                    width: parent.width - fact.labels - (parent.modelData.copy ? 24 + 36 * theme.textScale : 0); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; elide: Text.ElideRight
                                    text: parent.modelData.value
                                    font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
                                }
                                SmallBtn {
                                    visible: parent.modelData.copy
                                    anchors.right: parent.right; anchors.bottom: fact.stacked ? parent.bottom : undefined
                                    anchors.verticalCenter: fact.stacked ? undefined : parent.verticalCenter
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
                font.family: "Inter"; font.pixelSize: theme.textSmall; color: theme.muted
            }
        }
    }

    // ---- 3. Wi-Fi networks nearby --------------------------------------------
    Heading { visible: wifi.available; text: qsTr("Wi-Fi networks nearby") }
    WifiNearby { visible: wifi.available; onOpened: entry => page.reveal(entry) }

    // ---- 4. Wi-Fi networks the Pi knows ------------------------------------
    Heading { text: qsTr("Known Wi-Fi networks") }
    Text {
        width: parent.width; wrapMode: Text.WordWrap
        bottomPadding: 8
        text: network.wifi.length === 0 ? qsTr("The computer does not know any Wi-Fi network yet.")
                                        : qsTr("The computer joins the first network in this list that is nearby.")
        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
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
                font.family: "Inter"; font.pixelSize: theme.textBody
                font.weight: net.modelData.connected ? Font.DemiBold : Font.Normal
                color: net.modelData.connected ? theme.dark : theme.ink
            }
            Row {
                id: buttons
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                opacity: network.busy !== "" ? 0.5 : 1
                SmallBtn { label: "↑"; visible: net.index > 0; onClicked: network.move(net.modelData.uuid, -1) }
                SmallBtn { label: "↓"; visible: net.index < network.wifi.length - 1; onClicked: network.move(net.modelData.uuid, 1) }
                SmallBtn {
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
        property bool sent: false       // this one is being joined, not one of the list
        visible: wifi.available
        title: qsTr("Hidden network")
        hint: open ? qsTr("Type the name exactly, with the same capitals. Leave the password empty for an open network.")
                   : qsTr("A network that does not show its name in the list.")
        Column {
            spacing: 8
            Btn { visible: !hidden.open; label: qsTr("Join…"); onClicked: { hidden.open = true; hiddenName.forceActiveFocus(); } }
            PageField { id: hiddenName; visible: hidden.open; placeholderText: qsTr("Network name"); onAccepted: hiddenPw.forceActiveFocus() }
            PageField { id: hiddenPw; visible: hidden.open; placeholderText: qsTr("Password"); echoMode: TextInput.Password; onAccepted: joinBtn.clicked() }
            Row {
                visible: hidden.open
                spacing: 8
                Btn { label: qsTr("Cancel"); onClicked: { hiddenName.text = ""; hiddenPw.text = ""; hidden.open = false; } }
                Btn {
                    id: joinBtn
                    primary: true
                    label: hidden.sent ? qsTr("Joining…") : qsTr("Join")
                    onClicked: if (!wifi.busy) { hidden.sent = true; wifi.joinHidden(hiddenName.text, hiddenPw.text); }
                }
            }
        }
        Connections {
            target: wifi
            function onFailed(t) { hidden.sent = false; }
            function onDone(t) { if (hidden.sent) { hiddenName.text = ""; hiddenPw.text = ""; hidden.open = hidden.sent = false; } }
        }
    }

    // ---- 5. Wi-Fi country ----------------------------------------------------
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

    Setting {
        visible: wifi.available
        title: qsTr("Wi-Fi saves power")
        hint: qsTr("Turn this off when the Wi-Fi is slow to answer or drops out. The computer then uses a little more power.")
        Switch {
            on: tweaks.state.wifiSaving === true
            opacity: tweaks.busy === "wifi" ? 0.5 : 1
            onClicked: tweaks.setWifiSaving(!on)
        }
    }

    // ---- 6. Fixed address (advanced) ----------------------------------------
    Heading { text: qsTr("Fixed address") }
    Text {
        width: parent.width; wrapMode: Text.WordWrap
        bottomPadding: 4
        text: qsTr("Normally the router gives the computer an address. Give it a fixed one when the computer works as a server, so others always find it at the same address.")
        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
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
                    width: Math.max(260, implicitWidth)
                    options: [{ value: "auto", label: qsTr("Automatic") }, { value: "manual", label: qsTr("Manual") }]
                    value: fixed.manual ? "manual" : "auto"
                    onPicked: v => { fixed.manual = v === "manual"; fixed.confirm = false; }
                }
            }
            Setting {
                visible: fixed.manual
                title: qsTr("IP address")
                hint: qsTr("With the size of the network, usually /24. For example 192.168.1.50/24.")
                PageField { id: addr; placeholderText: "192.168.1.50/24" }
            }
            Setting {
                visible: fixed.manual
                title: qsTr("Router")
                hint: qsTr("Also called gateway.")
                PageField { id: gw; placeholderText: "192.168.1.1" }
            }
            Setting {
                visible: fixed.manual
                title: qsTr("DNS servers")
                hint: qsTr("One or more, with a comma between them.")
                PageField { id: dns; placeholderText: "192.168.1.1, 1.1.1.1" }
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
                        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.danger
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
    Setting {
        title: qsTr("An address of its own without a router")
        hint: qsTr("When nothing on the network gives an address, the computer chooses one itself. For a cable straight to another computer.")
        Switch {
            on: tweaks.state.linkLocal === true
            opacity: tweaks.busy === "link" ? 0.5 : 1
            onClicked: tweaks.setLinkLocal(!on)
        }
    }

    // ---- 7. Proxy server -----------------------------------------------------
    Heading { text: qsTr("Proxy server") }
    Text {
        width: parent.width; wrapMode: Text.WordWrap
        bottomPadding: 4
        text: qsTr("Some schools and companies only let you on the internet through a proxy server. They tell you its address. At home you leave this empty.")
        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
    }
    Setting {
        title: qsTr("Address")
        hint: qsTr("For apps, web pages and updates, and for everybody on this computer.")
        PageField { id: proxy; text: tweaks.state.proxy || ""; placeholderText: "proxy.example.com:8080"; onAccepted: saveProxy.clicked() }
    }
    Setting {
        visible: proxy.text !== ""
        title: qsTr("Not for these addresses")
        hint: qsTr("With a comma between them.")
        PageField {
            id: exceptions
            text: tweaks.state.proxy ? tweaks.state.exceptions : tweaks.usualExceptions
            onAccepted: saveProxy.clicked()
        }
    }
    Item {
        width: parent.width
        height: saveProxy.height + 24
        visible: proxy.text !== (tweaks.state.proxy || "") || (proxy.text !== "" && exceptions.text !== tweaks.state.exceptions)
        Btn {
            id: saveProxy
            y: 12
            primary: true
            label: tweaks.busy === "proxy" ? qsTr("One moment…") : proxy.text === "" ? qsTr("Stop using it") : qsTr("Save")
            property bool sent: false
            onClicked: { sent = true; tweaks.setProxy(proxy.text, exceptions.text); }
            Connections {       // the fields show what was really saved
                target: tweaks
                function onFailed(t) { saveProxy.sent = false; }
                function onDone(t) {
                    if (!saveProxy.sent) return;
                    saveProxy.sent = false;
                    proxy.text = tweaks.state.proxy;
                    exceptions.text = tweaks.state.proxy ? tweaks.state.exceptions : tweaks.usualExceptions;
                }
            }
        }
    }
    Item { width: 1; height: 20 }
}
