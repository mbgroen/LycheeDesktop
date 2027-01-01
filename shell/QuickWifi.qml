import QtQuick

// The page Wi-Fi of the quick panel: the networks nearby, with a field for the password of a new one.
Column {
    id: root

    // The switch in the head of the panel. Turning Wi-Fi off cuts VNC and SSH over Wi-Fi: ask first.
    readonly property bool canSwitch: true
    readonly property bool on: Wifi.enabled
    readonly property bool busy: false
    function toggle() {
        if (on) question.visible = !question.visible;
        else Wifi.setEnabled(true);
    }
    property var askPassword: null     // the network we ask a password for

    Component.onCompleted: Wifi.scanning = true
    Component.onDestruction: Wifi.scanning = false

    PanelQuestion {
        id: question
        visible: false
        width: parent.width
        text: I18n.tr("Turn Wi-Fi off? If you are connected over Wi-Fi, for example with VNC, that connection is lost.")
        onRefused: visible = false
        onAccepted: { visible = false; Wifi.setEnabled(false); }
    }
    PanelHint {
        text: !Wifi.enabled ? I18n.tr("Is off") : Wifi.sorted.length === 0 ? I18n.tr("Looking for networks…") : I18n.tr("Choose a network")
    }

    Repeater {
        model: Wifi.enabled ? Wifi.sorted.slice(0, 12) : []
        Column {
            id: net
            required property var modelData
            readonly property int bars: Wifi.bars(modelData)
            width: root.width

            PanelRow {
                width: parent.width
                title: net.modelData.name
                current: net.modelData.connected
                side: net.modelData.stateChanging ? I18n.tr("busy…") : net.modelData.connected ? I18n.tr("connected") : ""
                sideIcon: Wifi.isOpen(net.modelData) ? "" : Icons.lock
                Icon { path: Icons.wifi; size: 20; opacity: 0.25; visible: net.bars < 3 }     // the unlit arcs
                Icon { path: net.bars === 3 ? Icons.wifi : net.bars === 2 ? Icons.wifi2 : Icons.wifi1; size: 20; color: net.modelData.connected ? Theme.accentDark : Theme.ink }
                onClicked: {
                    const n = net.modelData;
                    if (n.connected) return;
                    if (n.known || Wifi.isOpen(n)) { n.connect(); root.askPassword = null; }
                    else root.askPassword = (root.askPassword === n ? null : n);
                }
            }

            // Password for a new network
            Row {
                visible: root.askPassword === net.modelData
                x: 8
                spacing: 8
                topPadding: 4; bottomPadding: 8
                Rectangle {
                    width: root.width - 16 - connectBtn.width - 8; height: connectBtn.height; radius: Theme.radiusControl
                    color: Theme.field
                    border.color: pw.activeFocus ? Theme.accent : Theme.line
                    TextInput {
                        id: pw
                        EditMenu { area: parent.parent }
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        font { family: Theme.font; pixelSize: Theme.textBody }
                        color: Theme.ink
                        clip: true
                        activeFocusOnTab: true
                        Accessible.role: Accessible.EditableText
                        Accessible.name: I18n.tr("Password")
                        onVisibleChanged: if (visible) { text = ""; forceActiveFocus(); }
                        onAccepted: connectBtn.go()
                        Text { visible: pw.text === ""; text: I18n.tr("Password"); color: Theme.inkMuted; font: pw.font; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
                Btn {
                    id: connectBtn
                    primary: true; label: I18n.tr("Connect")
                    function go() {
                        if (pw.text.length < 8) return;
                        net.modelData.connectWithPsk(pw.text);
                        pw.text = "";
                        root.askPassword = null;
                    }
                    onClicked: go()
                }
            }
        }
    }
}
