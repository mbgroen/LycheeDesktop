import QtQuick
import Quickshell
import Quickshell.Wayland

// The quick panel: opens from the status pill at the top right.
// Wi-Fi, Do not disturb, volume, how the Pi is doing, and notifications.
PanelWindow {
    id: root

    visible: ShellState.quickOpen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "lychee-snelpaneel"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    property var askPassword: null     // the network we ask a password for
    property var confirm: null         // the power action waiting for "yes"
    property string confirmRemote: ""  // "ssh" or "vnc" waiting for "yes, turn off"
    property bool confirmWifiOff: false

    readonly property var powerActions: [
        { key: "wissel", icon: Icons.swap, label: "Pi-bureaublad",
          question: "Naar het Raspberry Pi-bureaublad? Apps worden gesloten.", yes: "Wisselen",
          command: ["/usr/local/bin/lycheeos-wissel", "pi"] },
        { key: "afmelden", icon: Icons.logout, label: "Afmelden",
          question: "Afmelden? Open apps worden gesloten.", yes: "Afmelden",
          command: ["labwc", "--exit"] },
        { key: "herstarten", icon: Icons.restart, label: "Herstarten",
          question: "De Raspberry Pi opnieuw opstarten?", yes: "Herstarten",
          command: ["systemctl", "reboot"] },
        { key: "uit", icon: Icons.power, label: "Uitzetten",
          question: "De Raspberry Pi uitzetten? Haal daarna pas de stroom eraf.", yes: "Uitzetten",
          command: ["systemctl", "poweroff"] }
    ]

    onVisibleChanged: {
        if (visible) {
            Notifs.markRead();
            Notifs.popups = [];
        } else {
            ShellState.wifiListOpen = false;
            ShellState.remoteOpen = false;
            askPassword = null;
            confirmRemote = "";
            confirmWifiOff = false;
            confirm = null;
        }
    }
    readonly property bool scanning: ShellState.wifiListOpen && visible
    onScanningChanged: Wifi.scanning = scanning

    function close() { ShellState.quickOpen = false; }

    MouseArea { anchors.fill: parent; onClicked: root.close() }

    Rectangle {
        id: panel
        anchors { top: parent.top; right: parent.right; topMargin: 52; rightMargin: 12 }
        width: 380
        height: Math.min(col.implicitHeight + 28, root.height - 52 - 12)
        radius: 22
        color: Qt.rgba(250 / 255, 250 / 255, 252 / 255, 0.97)
        border.color: Theme.glassBorder
        clip: true

        MouseArea { anchors.fill: parent }   // clicks inside do not close the panel

        Keys.onEscapePressed: root.close()

        Flickable {
            anchors { fill: parent; margins: 14 }
            contentHeight: col.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: col
                width: parent.width
                spacing: 12

                // ---------- Tiles ----------
                Row {
                    width: parent.width
                    spacing: 10
                    Tile {
                        width: (parent.width - 10) / 2
                        icon: !Wifi.enabled ? Icons.wifiOff : Wifi.current ? Icons.wifi : Wifi.wiredConnected ? Icons.cable : Icons.wifiOff
                        title: "Wi-Fi"
                        subtitle: Wifi.summary
                        on: Wifi.enabled
                        expandable: true
                        expanded: ShellState.wifiListOpen
                        onExpand: { ShellState.remoteOpen = false; ShellState.wifiListOpen = !ShellState.wifiListOpen; }
                    }
                    Tile {
                        width: (parent.width - 10) / 2
                        icon: Icons.moon
                        title: "Niet storen"
                        subtitle: Notifs.doNotDisturb ? "Aan" : "Uit"
                        on: Notifs.doNotDisturb
                        onToggled: Notifs.doNotDisturb = !Notifs.doNotDisturb
                    }
                }

                // ---------- Wi-Fi networks ----------
                Rectangle {
                    visible: ShellState.wifiListOpen
                    width: parent.width
                    height: wifiCol.implicitHeight + 16
                    radius: 16
                    color: "white"
                    border.color: Theme.accent
                    border.width: 2

                    Column {
                        id: wifiCol
                        x: 8; y: 8
                        width: parent.width - 16

                        // Wi-Fi on or off
                        Item {
                            width: parent.width
                            height: 44
                            Column {
                                x: 8; anchors.verticalCenter: parent.verticalCenter
                                Text {
                                    text: "Wi-Fi"
                                    color: Theme.ink
                                    font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
                                }
                                Text {
                                    text: !Wifi.enabled ? "Staat uit" : Wifi.sorted.length === 0 ? "Netwerken zoeken…" : "Kies een netwerk"
                                    color: Theme.inkMuted
                                    font { family: Theme.font; pixelSize: 11 }
                                }
                            }
                            Switch {
                                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                on: Wifi.enabled
                                onClicked: {
                                    if (on) root.confirmWifiOff = true;
                                    else Wifi.setEnabled(true);
                                }
                            }
                        }

                        // "Are you sure?" Turning Wi-Fi off cuts VNC and SSH over Wi-Fi.
                        Rectangle {
                            visible: root.confirmWifiOff
                            x: 8
                            width: parent.width - 16
                            height: 74
                            radius: 10
                            color: "#F3F4F8"
                            Text {
                                x: 10; y: 8
                                width: parent.width - 20
                                wrapMode: Text.WordWrap
                                text: "Wi-Fi uitzetten? Ben je via Wi-Fi verbonden, bijvoorbeeld met VNC, dan valt die verbinding weg."
                                color: Theme.ink
                                font { family: Theme.font; pixelSize: 12 }
                            }
                            Row {
                                anchors { right: parent.right; bottom: parent.bottom; margins: 8 }
                                spacing: 6
                                Rectangle {
                                    width: 86; height: 26; radius: 8
                                    color: "white"
                                    Text { anchors.centerIn: parent; text: "Annuleren"; color: Theme.ink; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.confirmWifiOff = false }
                                }
                                Rectangle {
                                    width: 86; height: 26; radius: 8
                                    color: Theme.accent
                                    Text { anchors.centerIn: parent; text: "Uitzetten"; color: "white"; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: { root.confirmWifiOff = false; Wifi.setEnabled(false); }
                                    }
                                }
                            }
                        }

                        Rectangle { visible: Wifi.enabled && Wifi.sorted.length > 0; x: 8; width: parent.width - 16; height: 1; color: "#ECEEF3" }

                        Repeater {
                            model: Wifi.enabled ? Wifi.sorted.slice(0, 8) : []
                            Column {
                                id: net
                                required property var modelData
                                width: wifiCol.width

                                Rectangle {
                                    width: parent.width; height: 40; radius: 10
                                    color: netMouse.containsMouse ? "#F3F4F8" : "transparent"

                                    Row {
                                        x: 8; anchors.verticalCenter: parent.verticalCenter
                                        spacing: 10
                                        // signal strength as three bars
                                        Row {
                                            spacing: 2
                                            anchors.verticalCenter: parent.verticalCenter
                                            Repeater {
                                                model: 3
                                                Rectangle {
                                                    required property int index
                                                    width: 4; height: 6 + index * 4; radius: 1.5
                                                    anchors.bottom: parent.bottom
                                                    color: index < Wifi.bars(net.modelData) ? Theme.ink : "#D5D8E0"
                                                }
                                            }
                                        }
                                        Text {
                                            width: wifiCol.width - 120; elide: Text.ElideRight
                                            text: net.modelData.name
                                            color: Theme.ink
                                            font { family: Theme.font; pixelSize: 13; weight: net.modelData.connected ? Font.Bold : Font.Medium }
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }
                                    Row {
                                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                        spacing: 6
                                        Text {
                                            text: net.modelData.stateChanging ? "bezig…" : net.modelData.connected ? "verbonden" : ""
                                            color: Theme.accentDark
                                            font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold }
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                        Icon { visible: !Wifi.isOpen(net.modelData); path: Icons.lock; size: 13; color: Theme.inkMuted }
                                    }
                                    MouseArea {
                                        id: netMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            const n = net.modelData;
                                            if (n.connected) return;
                                            if (n.known || Wifi.isOpen(n)) { n.connect(); root.askPassword = null; }
                                            else root.askPassword = (root.askPassword === n ? null : n);
                                        }
                                    }
                                }

                                // Password for a new network
                                Row {
                                    visible: root.askPassword === net.modelData
                                    x: 8
                                    spacing: 8
                                    topPadding: 2; bottomPadding: 8
                                    Rectangle {
                                        width: wifiCol.width - 16 - 90 - 8; height: 34; radius: 10
                                        color: "#F3F4F8"
                                        border.color: pw.activeFocus ? Theme.accent : "transparent"
                                        TextInput {
                                            id: pw
                                            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                            verticalAlignment: TextInput.AlignVCenter
                                            echoMode: TextInput.Password
                                            font { family: Theme.font; pixelSize: 13 }
                                            color: Theme.ink
                                            clip: true
                                            onVisibleChanged: if (visible) { text = ""; forceActiveFocus(); }
                                            onAccepted: connectBtn.go()
                                            Text { visible: pw.text === ""; text: "Wachtwoord"; color: Theme.inkMuted; font: pw.font; anchors.verticalCenter: parent.verticalCenter }
                                        }
                                    }
                                    Rectangle {
                                        id: connectBtn
                                        width: 90; height: 34; radius: 10
                                        color: Theme.accent
                                        function go() {
                                            if (pw.text.length < 8) return;
                                            net.modelData.connectWithPsk(pw.text);
                                            pw.text = "";
                                            root.askPassword = null;
                                        }
                                        Text { anchors.centerIn: parent; text: "Verbind"; color: "white"; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: connectBtn.go() }
                                    }
                                }
                            }
                        }
                    }
                }

                // ---------- More tiles ----------
                Row {
                    width: parent.width
                    spacing: 10
                    Tile {
                        width: (parent.width - 10) / 2
                        icon: Icons.remote
                        title: "Op afstand"
                        subtitle: Remote.summary
                        on: Remote.anyOn
                        expandable: true
                        expanded: ShellState.remoteOpen
                        onExpand: { ShellState.wifiListOpen = false; ShellState.remoteOpen = !ShellState.remoteOpen; }
                    }
                    Tile {
                        width: (parent.width - 10) / 2
                        icon: Icons.palette
                        title: "Thema"
                        subtitle: Theme.name
                        onToggled: Theme.next()
                    }
                }

                // ---------- Op afstand ----------
                Rectangle {
                    visible: ShellState.remoteOpen
                    width: parent.width
                    height: remoteCol.implicitHeight + 20
                    radius: 16
                    color: "white"
                    border.color: Theme.accent
                    border.width: 2

                    Column {
                        id: remoteCol
                        x: 14; y: 10
                        width: parent.width - 28
                        spacing: 2

                        Repeater {
                            model: [
                                { key: "ssh", title: "SSH", text: "Inloggen via de terminal", on: Remote.ssh, show: true },
                                { key: "vnc", title: "VNC", text: "Het bureaublad zien vanaf een andere computer", on: Remote.vnc, show: true },
                                { key: "connect", title: "Raspberry Pi Connect",
                                  text: !Remote.connect ? "Via internet, ook buiten je thuisnetwerk"
                                        : Remote.connectSignedIn ? "Aan en aangemeld" : "Aan, maar nog niet aangemeld",
                                  on: Remote.connect, show: Remote.connectInstalled }
                            ]
                            Column {
                                id: service
                                required property var modelData
                                visible: modelData.show
                                width: remoteCol.width

                                Item {
                                    width: parent.width
                                    height: 48
                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width - 56
                                        Text {
                                            text: service.modelData.title
                                            color: Theme.ink
                                            font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
                                        }
                                        Text {
                                            width: parent.width; elide: Text.ElideRight
                                            text: service.modelData.text
                                            color: Theme.inkMuted
                                            font { family: Theme.font; pixelSize: 11 }
                                        }
                                    }
                                    Switch {
                                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                        on: service.modelData.on
                                        busy: !!Remote.busy[service.modelData.key]
                                        onClicked: {
                                            const k = service.modelData.key;
                                            // Turning SSH or VNC off may cut off someone who uses it right now: ask first.
                                            if (on && k !== "connect") root.confirmRemote = k;
                                            else Remote.set(k, !on);
                                        }
                                    }
                                }

                                // "Are you sure?"
                                Rectangle {
                                    visible: root.confirmRemote === service.modelData.key
                                    width: parent.width
                                    height: 74
                                    radius: 10
                                    color: "#F3F4F8"
                                    Text {
                                        x: 10; y: 8
                                        width: parent.width - 20
                                        wrapMode: Text.WordWrap
                                        text: service.modelData.title + " uitzetten? Wie nu via " + service.modelData.title + " verbonden is, wordt losgekoppeld."
                                        color: Theme.ink
                                        font { family: Theme.font; pixelSize: 12 }
                                    }
                                    Row {
                                        anchors { right: parent.right; bottom: parent.bottom; margins: 8 }
                                        spacing: 6
                                        Rectangle {
                                            width: 86; height: 26; radius: 8
                                            color: "white"
                                            Text { anchors.centerIn: parent; text: "Annuleren"; color: Theme.ink; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.confirmRemote = "" }
                                        }
                                        Rectangle {
                                            width: 86; height: 26; radius: 8
                                            color: Theme.accent
                                            Text { anchors.centerIn: parent; text: "Uitzetten"; color: "white"; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: { Remote.set(root.confirmRemote, false); root.confirmRemote = ""; }
                                            }
                                        }
                                    }
                                }

                                // Connect is on but not signed in yet
                                Text {
                                    visible: service.modelData.key === "connect" && Remote.connect && !Remote.connectSignedIn
                                    bottomPadding: 6
                                    text: "Aanmelden in de browser…"
                                    color: signMouse.containsMouse ? Theme.accentDark : Theme.accent
                                    font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold }
                                    MouseArea { id: signMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Remote.signIn() }
                                }
                            }
                        }

                        // Name and address, with a QR code for a phone or tablet
                        Rectangle { width: parent.width; height: 1; color: "#ECEEF3" }
                        Item {
                            width: parent.width
                            height: Math.max(addr.implicitHeight, qrBox.visible ? qrBox.height : 0) + 20
                            Column {
                                id: addr
                                y: 10
                                spacing: 6
                                Repeater {
                                    model: [
                                        ["Naam", Remote.hostname ? Remote.hostname + ".local" : "–"],
                                        ["IP-adres", Remote.ip || "geen netwerk"],
                                        ["Gebruiker", Remote.user]
                                    ]
                                    Column {
                                        required property var modelData
                                        Text { text: modelData[0]; color: Theme.inkMuted; font { family: Theme.font; pixelSize: 11 } }
                                        Text {
                                            text: modelData[1]; color: Theme.ink
                                            font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
                                            MouseArea {   // click to copy
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: Quickshell.clipboardText = parent.text
                                            }
                                        }
                                    }
                                }
                            }
                            Column {
                                id: qrBox
                                visible: Remote.qrText !== "" && Remote.qrVersion > 0
                                anchors.right: parent.right
                                y: 10
                                spacing: 4
                                Image {
                                    width: 104; height: 104
                                    source: Remote.qrVersion > 0 ? "file://" + Remote.qrFile + "?v=" + Remote.qrVersion : ""
                                    sourceSize: Qt.size(208, 208)
                                    cache: false
                                    smooth: false
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: Remote.qrLabel
                                    color: Theme.inkMuted
                                    font { family: Theme.font; pixelSize: 11 }
                                }
                            }
                        }
                    }
                }

                // ---------- Volume ----------
                Rectangle {
                    width: parent.width
                    height: 74
                    radius: 16
                    color: "#F3F4F8"

                    Text {
                        x: 14; y: 10
                        width: parent.width - 28; elide: Text.ElideRight
                        text: "Geluid  ·  " + Audio.deviceName
                        color: Theme.inkMuted
                        font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold }
                    }
                    Row {
                        x: 8; y: 32
                        spacing: 8
                        Rectangle {
                            width: 32; height: 32; radius: 16
                            color: muteMouse.containsMouse ? "white" : "transparent"
                            Icon { anchors.centerIn: parent; path: Audio.muted ? Icons.volumeOff : Icons.volume; size: 18 }
                            MouseArea { id: muteMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Audio.toggleMute() }
                        }
                        Slider {
                            width: panel.width - 28 - 16 - 32 - 8 - 44 - 8
                            anchors.verticalCenter: parent.verticalCenter
                            value: Audio.muted ? 0 : Audio.volume
                            opacity: Audio.ready ? 1 : 0.4
                            onMoved: v => Audio.setVolume(v)
                        }
                        Text {
                            width: 44
                            horizontalAlignment: Text.AlignRight
                            anchors.verticalCenter: parent.verticalCenter
                            text: Audio.muted ? "uit" : Math.round(Audio.volume * 100) + "%"
                            color: Theme.ink
                            font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
                        }
                    }
                }

                // ---------- The Pi: health and numbers ----------
                Rectangle {
                    id: piCard
                    width: parent.width
                    height: piCol.implicitHeight + 24
                    radius: 16
                    color: "#F3F4F8"

                    readonly property color good: "#2F7D5B"
                    function tint(level) { return level === 2 ? "#C93C3C" : "#B7791F"; }

                    Column {
                        id: piCol
                        x: 14; y: 12
                        width: parent.width - 28
                        spacing: 12

                        // Model, and whether all is well
                        Item {
                            width: parent.width
                            height: 20
                            Row {
                                spacing: 8
                                anchors.verticalCenter: parent.verticalCenter
                                Icon { path: Icons.chip; size: 16; color: piCard.good }
                                Text {
                                    text: SystemInfo.model
                                    color: Theme.ink
                                    font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
                                }
                            }
                            Row {
                                visible: Health.level === 0
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                spacing: 4
                                Icon { path: Icons.check; size: 14; color: piCard.good }
                                Text {
                                    text: "Alles in orde"
                                    color: piCard.good
                                    font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold }
                                }
                            }
                        }

                        // What is wrong, with advice
                        Repeater {
                            model: Health.problems
                            Rectangle {
                                id: problem
                                required property var modelData
                                width: piCol.width
                                height: problemCol.implicitHeight + 20
                                radius: 12
                                color: modelData.level === 2 ? "#FBE3E3" : "#FBF0DA"
                                Icon {
                                    x: 10; y: 11
                                    path: Icons.warning; size: 17
                                    color: piCard.tint(problem.modelData.level)
                                }
                                Column {
                                    id: problemCol
                                    x: 36; y: 10
                                    width: parent.width - 46
                                    spacing: 3
                                    Text {
                                        width: parent.width
                                        text: problem.modelData.title
                                        color: piCard.tint(problem.modelData.level)
                                        font { family: Theme.font; pixelSize: 13; weight: Font.Bold }
                                    }
                                    Text {
                                        width: parent.width
                                        wrapMode: Text.WordWrap
                                        text: problem.modelData.advice
                                        color: Theme.ink
                                        lineHeight: 1.15
                                        font { family: Theme.font; pixelSize: 12 }
                                    }
                                }
                            }
                        }

                        // Numbers
                        Grid {
                            columns: 3
                            rowSpacing: 10
                            Repeater {
                                model: [
                                    [SystemInfo.cpu + "%", "Processor"],
                                    [SystemInfo.temperature + "°C", "Temperatuur"],
                                    [SystemInfo.memUsed.toFixed(1).replace(".", ",") + " GB", "van " + Math.round(SystemInfo.memTotal) + " GB geheugen"],
                                    [Health.clockMHz >= 1000 ? Health.format(Health.clockMHz / 1000, 1) + " GHz" : Health.clockMHz + " MHz", "Kloksnelheid"],
                                    [Health.fanRpm < 0 ? "–" : Health.fanRpm === 0 ? "Stil" : Health.fanRpm + " tpm", Health.fanRpm < 0 ? "Geen ventilator" : "Ventilator"],
                                    Health.watts >= 0
                                        ? ["≈ " + Health.format(Health.watts, 1) + " W", "Verbruik" + (Health.supplyVolts > 0 ? " · " + Health.format(Health.supplyVolts, 2) + " V" : "")]
                                        : ["–", "Verbruik"]
                                ]
                                Column {
                                    required property var modelData
                                    width: piCol.width / 3
                                    Text { text: modelData[0]; color: Theme.ink; font { family: Theme.font; pixelSize: 18; weight: Font.Bold } }
                                    Text { width: parent.width - 4; elide: Text.ElideRight; text: modelData[1]; color: Theme.inkMuted; font { family: Theme.font; pixelSize: 11 } }
                                }
                            }
                        }
                    }
                }

                // ---------- Switch desktop, log out, restart, turn off ----------
                Rectangle {
                    width: parent.width
                    height: 76
                    radius: 16
                    color: "#F3F4F8"

                    Row {
                        visible: root.confirm === null
                        anchors.centerIn: parent
                        spacing: 6
                        Repeater {
                            model: root.powerActions
                            Item {
                                id: action
                                required property var modelData
                                width: (panel.width - 28 - 16 - 18) / 4
                                height: 60
                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 36; height: 36; radius: 18
                                    color: actMouse.containsMouse ? Theme.accentSoft : "white"
                                    Icon {
                                        anchors.centerIn: parent
                                        path: action.modelData.icon
                                        size: 17
                                        color: actMouse.containsMouse ? Theme.accentDark : Theme.ink
                                    }
                                }
                                Text {
                                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                                    text: action.modelData.label
                                    color: Theme.ink
                                    font { family: Theme.font; pixelSize: 11; weight: Font.Medium }
                                }
                                MouseArea {
                                    id: actMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.confirm = action.modelData
                                }
                            }
                        }
                    }

                    // "Are you sure?"
                    Column {
                        visible: root.confirm !== null
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 14 }
                        spacing: 8
                        Text {
                            width: parent.width; elide: Text.ElideRight
                            text: root.confirm ? root.confirm.question : ""
                            color: Theme.ink
                            font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
                        }
                        Row {
                            anchors.right: parent.right
                            spacing: 8
                            Rectangle {
                                width: 100; height: 30; radius: 10
                                color: noMouse.containsMouse ? "#E6E8EE" : "white"
                                Text { anchors.centerIn: parent; text: "Annuleren"; color: Theme.ink; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
                                MouseArea { id: noMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.confirm = null }
                            }
                            Rectangle {
                                width: 110; height: 30; radius: 10
                                color: yesMouse.containsMouse ? Theme.accentDark : Theme.accent
                                Text { anchors.centerIn: parent; text: root.confirm ? root.confirm.yes : ""; color: "white"; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
                                MouseArea {
                                    id: yesMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const cmd = root.confirm.command;
                                        root.confirm = null;
                                        root.close();
                                        Quickshell.execDetached(cmd);
                                    }
                                }
                            }
                        }
                    }
                }

                // ---------- Notifications ----------
                Item {
                    width: parent.width
                    height: 24
                    Text {
                        anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
                        text: "Meldingen"
                        color: Theme.ink
                        font { family: Theme.font; pixelSize: 14; weight: Font.Bold }
                    }
                    Text {
                        visible: Notifs.list.length > 0
                        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                        text: "Wis alles"
                        color: clearMouse.containsMouse ? Theme.accentDark : Theme.accent
                        font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold }
                        MouseArea { id: clearMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.clearAll() }
                    }
                }

                Text {
                    visible: Notifs.list.length === 0
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    topPadding: 6; bottomPadding: 10
                    text: "Geen meldingen"
                    color: Theme.inkMuted
                    font { family: Theme.font; pixelSize: 13 }
                }

                Repeater {
                    model: Notifs.list
                    NotificationCard {
                        required property var modelData
                        notification: modelData
                        width: col.width
                    }
                }
            }
        }
    }
}
