import QtQuick
import "../../common/qml"

// VPN: the connections (vpn.py), and adding one from a file or by hand. The shield in the top
// bar shows that one is connected.
SettingsPage {
    id: page

    Component.onCompleted: vpn.refresh()

    Text {
        width: parent.width; wrapMode: Text.WordWrap
        bottomPadding: 8
        text: qsTr("With a VPN this computer goes to the internet through the server of a VPN provider, or reaches the network of your work or home from elsewhere. One can be connected at a time.")
        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
    }
    Repeater {
        model: vpn.connections
        Item {
            id: tunnel
            required property var modelData
            readonly property string now: modelData.state
            readonly property bool wait: vpn.busy !== "" && vpn.busy !== modelData.uuid
            property bool sure: false
            width: parent.width; height: tunnelCol.implicitHeight + 20
            Timer { id: vpnUnsure; interval: 4000; onTriggered: tunnel.sure = false }
            Column {
                id: tunnelCol
                y: 10
                width: parent.width
                spacing: 6
                Item {
                    id: vpnHead
                    // Large letters or a small window: the buttons go under the name
                    readonly property bool stacked: width - vpnButtons.width - 16 < 200 * theme.textScale
                    width: parent.width
                    height: stacked ? vpnTexts.implicitHeight + 8 + vpnButtons.height : Math.max(vpnTexts.implicitHeight, 28)
                    Column {
                        id: vpnTexts
                        width: vpnHead.stacked ? vpnHead.width : vpnHead.width - vpnButtons.width - 16
                        y: vpnHead.stacked ? 0 : Math.round((vpnHead.height - height) / 2)
                        spacing: 3
                        Text {
                            width: parent.width; wrapMode: Text.WordWrap; textFormat: Text.PlainText
                            text: tunnel.modelData.name + (tunnel.now === "on" ? "  ·  " + qsTr("connected") : tunnel.now === "connecting" ? "  ·  " + qsTr("connecting…") : "")
                            font.family: "Inter"; font.pixelSize: theme.textBody
                            font.weight: tunnel.now === "on" ? Font.DemiBold : Font.Normal
                            color: tunnel.now === "on" ? theme.dark : theme.ink
                        }
                        Text {
                            width: parent.width; wrapMode: Text.WordWrap; textFormat: Text.PlainText
                            text: tunnel.now === "silent" ? qsTr("Turned on, but the server does not answer.")
                                  : tunnel.now === "on" && tunnel.modelData.all && !tunnel.modelData.dns ? qsTr("This VPN has no DNS server of its own: the names of the websites you visit are looked up outside the VPN.")
                                  : tunnel.modelData.kind + "  ·  " + (tunnel.modelData.all ? qsTr("all traffic") : qsTr("only its own network"))
                            font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
                        }
                    }
                    Row {
                        id: vpnButtons
                        x: vpnHead.stacked ? 0 : vpnHead.width - width
                        y: vpnHead.stacked ? vpnTexts.implicitHeight + 8 : Math.round((vpnHead.height - height) / 2)
                        spacing: 6
                        opacity: tunnel.wait ? 0.5 : 1
                        SmallBtn {
                            objectName: "vpnSwitch"
                            label: tunnel.now === "off" ? qsTr("Connect") : tunnel.now === "connecting" ? qsTr("Cancel") : qsTr("Disconnect")
                            onClicked: {
                                if (tunnel.wait) return;
                                if (tunnel.now === "off") vpn.connectTo(tunnel.modelData.uuid);
                                else vpn.disconnectFrom(tunnel.modelData.uuid);
                            }
                        }
                        SmallBtn {
                            objectName: "vpnRemove"
                            visible: tunnel.now !== "connecting"
                            warn: tunnel.sure
                            label: !tunnel.sure ? qsTr("Remove") : tunnel.now !== "off" ? qsTr("Remove and disconnect?") : qsTr("Sure?")
                            onClicked: {
                                if (vpn.busy !== "") return;
                                if (!tunnel.sure) { tunnel.sure = true; vpnUnsure.restart(); }
                                else { tunnel.sure = false; vpn.remove(tunnel.modelData.uuid); }
                            }
                        }
                    }
                }
                Item {      // only OpenVPN: a WireGuard file says itself what goes through it
                    visible: tunnel.modelData.choice
                    width: parent.width; height: Math.max(28, choiceText.implicitHeight)
                    Text {
                        id: choiceText
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 70; wrapMode: Text.WordWrap
                        text: qsTr("All traffic through the VPN. Off: only what is meant for the network of the VPN.")
                        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
                    }
                    Switch {
                        objectName: "vpnAll"
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        on: tunnel.modelData.all
                        enabled: vpn.busy === ""
                        opacity: enabled ? 1 : 0.5
                        onClicked: vpn.setAll(tunnel.modelData.uuid, !on)
                    }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: theme.line }
        }
    }
    Setting {
        id: newVpn
        property bool byHand: false
        visible: !vpn.plan.there
        title: qsTr("Add a VPN")
        hint: byHand ? qsTr("For WireGuard. Whoever manages the server gives you these.")
                     : qsTr("With the file of your VPN provider or your own router: a WireGuard file (.conf) or an OpenVPN file (.ovpn). A provider often has it under manual setup.")
        Row {
            spacing: 8
            Btn { visible: !newVpn.byHand; label: qsTr("By hand…"); onClicked: newVpn.byHand = true }
            Btn { objectName: "vpnChoose"; visible: !newVpn.byHand; primary: true; label: qsTr("Choose a file…"); onClicked: vpn.choose() }
        }
    }
    Column {
        id: hand
        visible: newVpn.byHand && !vpn.plan.there
        width: parent.width
        topPadding: 10; bottomPadding: 14
        spacing: 8
        function clear() { for (const f of [handKey, handAddress, handServer, handPublic, handShared, handDns, handNetworks]) f.clear(); newVpn.byHand = false; }
        component Line: Item {
            property string label: ""
            property alias text: lineField.text
            property alias placeholder: lineField.placeholderText
            property bool secret: false
            function clear() { lineField.text = ""; }
            width: hand.width; height: theme.heightControl
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - lineField.width - 16; wrapMode: Text.WordWrap
                text: parent.label
                font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
            }
            PageField {
                id: lineField
                anchors.right: parent.right
                width: 330
                echoMode: parent.secret ? TextInput.Password : TextInput.Normal
                Accessible.name: parent.label
            }
        }
        Line { id: handKey; label: qsTr("Your private key"); secret: true }
        Line { id: handAddress; label: qsTr("Your address in the VPN"); placeholder: "10.0.0.2/32" }
        Line { id: handServer; label: qsTr("Server"); placeholder: "vpn.example.com:51820" }
        Line { id: handPublic; label: qsTr("Public key of the server") }
        Line { id: handShared; label: qsTr("Shared key (if there is one)"); secret: true }
        Line { id: handDns; label: qsTr("DNS servers (if there are any)"); placeholder: "10.0.0.1" }
        Line { id: handNetworks; label: qsTr("Networks (empty: all traffic)"); placeholder: "10.0.0.0/24" }
        Row {
            anchors.right: parent.right
            spacing: 8
            Btn { label: qsTr("Cancel"); onClicked: hand.clear() }
            Btn {
                primary: true
                label: qsTr("Continue")
                onClicked: vpn.typed({ key: handKey.text, address: handAddress.text, server: handServer.text, "public": handPublic.text,
                                       shared: handShared.text, dns: handDns.text, networks: handNetworks.text })
            }
        }
    }
    Rectangle {
        id: plan
        objectName: "vpnPlan"
        readonly property var file: vpn.plan
        readonly property bool there: file.there
        function add() { vpn.add(planName.text, planUser.text, planPw.text, planKey.text); }
        onThereChanged: {
            planName.text = there ? file.name : ""; planUser.text = there && file.username ? file.username : "";
            planPw.text = ""; planKey.text = "";
            if (!there) hand.clear();
        }
        visible: there
        width: parent.width; height: planCol.implicitHeight + 28
        radius: theme.radiusCard
        color: theme.subtle
        component Note: Text {
            width: planCol.width; wrapMode: Text.WordWrap; textFormat: Text.PlainText
            font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
        }
        Column {
            id: planCol
            x: 14; y: 14
            width: parent.width - 28
            spacing: 10
            Text {
                text: qsTr("Add a %1 connection").arg(plan.file.kind ?? "")
                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
            }
            Note {
                visible: !!plan.file.commands && plan.file.commands.length > 0
                color: theme.danger
                text: visible ? qsTr("This file wants to run commands on your computer (%1). Lychee never does that: they are left out. The VPN usually works without them.").arg(plan.file.commands.join(", ")) : ""
            }
            Note {
                visible: !!plan.file.ignored && plan.file.ignored.length > 0
                text: visible ? qsTr("Also left out, because Lychee does not know them: %1.").arg(plan.file.ignored.join(", ")) : ""
            }
            Note {
                text: !plan.there ? "" : plan.file.all ? qsTr("All traffic goes through the VPN while it is connected. You still reach your own network.")
                      : plan.file.networks.length ? qsTr("Only traffic to these networks goes through the VPN: %1.").arg(plan.file.networks.join(", "))
                      : qsTr("Only traffic to the network of the VPN goes through it.")
            }
            Note {
                visible: plan.there && plan.file.all && !plan.file.dns
                text: qsTr("The file names no DNS server: the names of the websites you visit are looked up outside the VPN.")
            }
            Flow {
                width: parent.width
                spacing: 8
                PageField { id: planName; objectName: "vpnName"; placeholderText: qsTr("Name"); maximumLength: 60 }
                PageField { id: planUser; objectName: "vpnUser"; visible: !!plan.file.login; placeholderText: qsTr("User name of the VPN") }
                PageField {
                    id: planPw
                    objectName: "vpnPassword"
                    visible: !!plan.file.login
                    placeholderText: plan.file.password ? qsTr("Password (from the file)") : qsTr("Password of the VPN")
                    echoMode: TextInput.Password
                    onAccepted: plan.add()
                }
                PageField { id: planKey; visible: !!plan.file.keypass; placeholderText: qsTr("Password of the key"); echoMode: TextInput.Password; onAccepted: plan.add() }
            }
            Row {
                spacing: 8
                opacity: vpn.busy !== "" ? 0.5 : 1
                Btn { label: qsTr("Cancel"); onClicked: vpn.cancel() }
                Btn {
                    objectName: "vpnAdd"
                    primary: true
                    label: vpn.busy === "install" ? qsTr("Installing OpenVPN…") : vpn.busy === "add" ? qsTr("One moment…") : qsTr("Add")
                    onClicked: plan.add()
                }
            }
        }
    }
    Item { width: 1; height: 20 }
}
