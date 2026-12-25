import QtQuick
import Quickshell
import Quickshell.Wayland

// The quick panel: opens from the status pill at the top right.
// Wi-Fi, Do not disturb, Bluetooth, volume, brightness, how the Pi is doing, and notifications.
PanelWindow {
    id: root

    visible: ShellState.quickOpen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "lychee-quickpanel"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    property var askPassword: null     // the network we ask a password for
    property var confirm: null         // the power action waiting for "yes"
    property string confirmRemote: ""  // "ssh" or "vnc" waiting for "yes, turn off"
    property bool confirmWifiOff: false

    // The row at the bottom; Settings comes first, in the accent colour
    readonly property var powerActions: [
        { key: "settings", icon: Icons.sliders, label: I18n.tr("Settings"), app: "lychee-settings" },
        { key: "lock", icon: Icons.lock, label: I18n.tr("Lock"), lock: true, password: true },   // locks at once
        { key: "sleep", icon: Icons.sleep, label: I18n.tr("Sleep"), sleep: true },               // at once too
        { key: "logout", icon: Icons.logout, label: I18n.tr("Log out"), password: true,
          question: I18n.tr("Log out? Open apps will be closed."), yes: I18n.tr("Log out"),
          command: ["labwc", "--exit"] },
        { key: "restart", icon: Icons.restart, label: I18n.tr("Restart"),
          question: I18n.tr("Restart the computer?"), yes: I18n.tr("Restart"),
          command: ["systemctl", "reboot"] },
        { key: "poweroff", icon: Icons.power, label: I18n.tr("Turn off"),
          question: Computer.battery ? I18n.tr("Turn the computer off?")
                                     : I18n.tr("Turn the computer off? Only unplug the power after that."), yes: I18n.tr("Turn off"),
          command: ["systemctl", "poweroff"] }
    ].filter(a => (!a.password || !Computer.stick) && (!a.sleep || Computer.canSleep))   // nobody knows the password of the installer's stick

    onVisibleChanged: {
        if (visible) {
            Notifs.markRead();
            Notifs.popups = [];
        } else {
            ShellState.wifiListOpen = false;
            ShellState.remoteOpen = false;
            ShellState.bluetoothOpen = false;
            ShellState.soundOpen = false;
            askPassword = null;
            confirmRemote = "";
            confirmWifiOff = false;
            confirm = null;
        }
    }
    readonly property bool scanning: ShellState.wifiListOpen && visible
    onScanningChanged: Wifi.scanning = scanning
    readonly property bool btScanning: ShellState.bluetoothOpen && visible
    onBtScanningChanged: Bluetooth.scanning = btScanning

    function close() { ShellState.quickOpen = false; }

    MouseArea { anchors.fill: parent; onClicked: root.close() }

    Shadow { target: panel }
    Rectangle {
        id: panel
        anchors { top: parent.top; right: parent.right; topMargin: 52; rightMargin: 12 }
        width: Math.round(380 * Math.max(1, Theme.textScale))
        height: Math.min(col.implicitHeight + 28, root.height - 52 - 12)
        radius: 22
        color: Theme.panel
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
                        icon: Wifi.none ? (Wifi.wiredConnected ? Icons.cable : Icons.wifiOff)
                            : !Wifi.enabled ? Icons.wifiOff : Wifi.current ? Icons.wifi : Wifi.wiredConnected ? Icons.cable : Icons.wifiOff
                        title: Wifi.none ? I18n.tr("Network") : "Wi-Fi"
                        subtitle: Wifi.summary
                        on: Wifi.none ? Wifi.wiredConnected : Wifi.enabled
                        expandable: !Wifi.none
                        expanded: ShellState.wifiListOpen
                        onExpand: { ShellState.soundOpen = false; ShellState.remoteOpen = false; ShellState.bluetoothOpen = false; ShellState.wifiListOpen = !ShellState.wifiListOpen; }
                    }
                    Tile {
                        width: (parent.width - 10) / 2
                        icon: Icons.moon
                        title: I18n.tr("Do not disturb")
                        subtitle: Notifs.doNotDisturb ? I18n.tr("On") : I18n.tr("Off")
                        on: Notifs.doNotDisturb
                        onToggled: Notifs.setDoNotDisturb(!Notifs.doNotDisturb)
                    }
                }

                // ---------- Wi-Fi networks ----------
                Rectangle {
                    visible: ShellState.wifiListOpen
                    width: parent.width
                    height: wifiCol.implicitHeight + 16
                    radius: 16
                    color: Theme.card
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
                                    font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
                                }
                                Text {
                                    text: !Wifi.enabled ? I18n.tr("Is off") : Wifi.sorted.length === 0 ? I18n.tr("Looking for networks…") : I18n.tr("Choose a network")
                                    color: Theme.inkMuted
                                    font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale) }
                                }
                            }
                            Switch {
                                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                name: "Wi-Fi"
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
                            color: Theme.subtle
                            Text {
                                x: 10; y: 8
                                width: parent.width - 20
                                wrapMode: Text.WordWrap
                                text: I18n.tr("Turn Wi-Fi off? If you are connected over Wi-Fi, for example with VNC, that connection is lost.")
                                color: Theme.ink
                                font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale) }
                            }
                            Row {
                                anchors { right: parent.right; bottom: parent.bottom; margins: 8 }
                                spacing: 6
                                Rectangle {
                                    width: 86; height: 26; radius: 8
                                    color: Theme.card
                                    Text { anchors.centerIn: parent; text: I18n.tr("Cancel"); color: Theme.ink; font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold } }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.confirmWifiOff = false }
                                }
                                Rectangle {
                                    width: 86; height: 26; radius: 8
                                    color: Theme.accent
                                    Text { anchors.centerIn: parent; text: I18n.tr("Turn off"); color: "white"; font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold } }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: { root.confirmWifiOff = false; Wifi.setEnabled(false); }
                                    }
                                }
                            }
                        }

                        Rectangle { visible: Wifi.enabled && Wifi.sorted.length > 0; x: 8; width: parent.width - 16; height: 1; color: Theme.line }

                        Repeater {
                            model: Wifi.enabled ? Wifi.sorted.slice(0, 8) : []
                            Column {
                                id: net
                                required property var modelData
                                width: wifiCol.width

                                Rectangle {
                                    width: parent.width; height: 40; radius: 10
                                    color: netMouse.containsMouse ? Theme.subtle : "transparent"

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
                                                    color: index < Wifi.bars(net.modelData) ? Theme.ink : Theme.track
                                                }
                                            }
                                        }
                                        Text {
                                            width: wifiCol.width - 120; elide: Text.ElideRight
                                            text: net.modelData.name
                                            color: Theme.ink
                                            font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: net.modelData.connected ? Font.Bold : Font.Medium }
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }
                                    Row {
                                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                        spacing: 6
                                        Text {
                                            text: net.modelData.stateChanging ? I18n.tr("busy…") : net.modelData.connected ? I18n.tr("connected") : ""
                                            color: Theme.accentDark
                                            font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale); weight: Font.DemiBold }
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
                                        color: Theme.subtle
                                        border.color: pw.activeFocus ? Theme.accent : "transparent"
                                        TextInput {
                                            id: pw
                                            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                            verticalAlignment: TextInput.AlignVCenter
                                            echoMode: TextInput.Password
                                            font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale) }
                                            color: Theme.ink
                                            clip: true
                                            onVisibleChanged: if (visible) { text = ""; forceActiveFocus(); }
                                            onAccepted: connectBtn.go()
                                            Text { visible: pw.text === ""; text: I18n.tr("Password"); color: Theme.inkMuted; font: pw.font; anchors.verticalCenter: parent.verticalCenter }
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
                                        Text { anchors.centerIn: parent; text: I18n.tr("Connect"); color: "white"; font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold } }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: connectBtn.go() }
                                    }
                                }
                            }
                        }
                    }
                }

                // ---------- Bluetooth and dark mode ----------
                Row {
                    width: parent.width
                    spacing: 10
                    Tile {
                        visible: Bluetooth.available
                        width: (parent.width - 10) / 2
                        icon: Icons.bluetooth
                        title: "Bluetooth"
                        subtitle: Bluetooth.summary
                        on: Bluetooth.enabled
                        expandable: true
                        expanded: ShellState.bluetoothOpen
                        onExpand: { ShellState.soundOpen = false; ShellState.wifiListOpen = false; ShellState.remoteOpen = false; ShellState.bluetoothOpen = !ShellState.bluetoothOpen; }
                    }
                    Tile {   // light or dark; "automatic" (by the time of day) is chosen in Settings
                        width: Bluetooth.available ? (parent.width - 10) / 2 : parent.width
                        icon: Icons.contrast
                        title: I18n.tr("Dark mode")
                        subtitle: Theme.mode === "auto" ? I18n.tr("Automatic") : Theme.isDark ? I18n.tr("On") : I18n.tr("Off")
                        on: Theme.isDark
                        onToggled: Theme.setMode(Theme.isDark ? "light" : "dark")
                    }
                }

                // ---------- Bluetooth devices ----------
                BluetoothList {
                    visible: ShellState.bluetoothOpen && Bluetooth.available
                    width: parent.width
                }

                Tile {
                    width: parent.width
                    icon: Icons.remote
                    title: I18n.tr("Remote")
                    subtitle: Remote.summary
                    on: Remote.anyOn
                    expandable: true
                    expanded: ShellState.remoteOpen
                    onExpand: { ShellState.soundOpen = false; ShellState.wifiListOpen = false; ShellState.bluetoothOpen = false; ShellState.remoteOpen = !ShellState.remoteOpen; }
                }

                // ---------- Remote access ----------
                Rectangle {
                    visible: ShellState.remoteOpen
                    width: parent.width
                    height: remoteCol.implicitHeight + 20
                    radius: 16
                    color: Theme.card
                    border.color: Theme.accent
                    border.width: 2

                    Column {
                        id: remoteCol
                        x: 14; y: 10
                        width: parent.width - 28
                        spacing: 2

                        Repeater {
                            model: [
                                { key: "ssh", title: "SSH", text: I18n.tr("Log in from a terminal"), on: Remote.ssh, show: true },
                                { key: "vnc", title: "VNC", text: I18n.tr("See the desktop from another computer"), on: Remote.vnc, show: true },
                                { key: "connect", title: "Raspberry Pi Connect",
                                  text: !Remote.connect ? I18n.tr("Over the internet, also outside your home network")
                                        : Remote.connectSignedIn ? I18n.tr("On and signed in") : I18n.tr("On, but not signed in yet"),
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
                                            font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
                                        }
                                        Text {
                                            width: parent.width; elide: Text.ElideRight
                                            text: service.modelData.text
                                            color: Theme.inkMuted
                                            font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale) }
                                        }
                                    }
                                    Switch {
                                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                        name: service.modelData.title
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
                                    color: Theme.subtle
                                    Text {
                                        x: 10; y: 8
                                        width: parent.width - 20
                                        wrapMode: Text.WordWrap
                                        text: I18n.tr("Turn %1 off? Whoever is connected over %1 now is disconnected.").arg(service.modelData.title)
                                        color: Theme.ink
                                        font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale) }
                                    }
                                    Row {
                                        anchors { right: parent.right; bottom: parent.bottom; margins: 8 }
                                        spacing: 6
                                        Rectangle {
                                            width: 86; height: 26; radius: 8
                                            color: Theme.card
                                            Text { anchors.centerIn: parent; text: I18n.tr("Cancel"); color: Theme.ink; font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.confirmRemote = "" }
                                        }
                                        Rectangle {
                                            width: 86; height: 26; radius: 8
                                            color: Theme.accent
                                            Text { anchors.centerIn: parent; text: I18n.tr("Turn off"); color: "white"; font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold } }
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
                                    text: I18n.tr("Sign in in the browser…")
                                    color: signMouse.containsMouse ? Theme.accentDark : Theme.accent
                                    font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold }
                                    MouseArea { id: signMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Remote.signIn() }
                                }
                            }
                        }

                        // Name and address, with a QR code for a phone or tablet
                        Rectangle { width: parent.width; height: 1; color: Theme.line }
                        Item {
                            width: parent.width
                            height: Math.max(addr.implicitHeight, qrBox.visible ? qrBox.height : 0) + 20
                            Column {
                                id: addr
                                y: 10
                                spacing: 6
                                Repeater {
                                    model: [
                                        [I18n.tr("Name"), Remote.hostname ? Remote.hostname + ".local" : "–"],
                                        [I18n.tr("IP address"), Remote.ip || I18n.tr("no network")],
                                        [I18n.tr("User"), Remote.user]
                                    ]
                                    Column {
                                        required property var modelData
                                        Text { text: modelData[0]; color: Theme.inkMuted; font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale) } }
                                        Text {
                                            text: modelData[1]; color: Theme.ink
                                            font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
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
                                    font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale) }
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
                    color: Theme.subtle

                    // "Sound · speaker ›": a click shows where sound can go
                    Row {
                        id: soundHead
                        x: 14; y: 10
                        spacing: 4
                        Text {
                            width: Math.min(implicitWidth, panel.width - 28 - 40); elide: Text.ElideRight
                            text: I18n.tr("Sound") + "  ·  " + Audio.deviceName
                            color: soundHeadMouse.containsMouse ? Theme.accentDark : Theme.inkMuted
                            font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold }
                        }
                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            path: Icons.chevron; size: 14
                            color: soundHeadMouse.containsMouse ? Theme.accentDark : Theme.inkMuted
                            rotation: ShellState.soundOpen ? 90 : 0
                        }
                    }
                    MouseArea {
                        id: soundHeadMouse
                        x: soundHead.x - 4; y: soundHead.y - 4
                        width: soundHead.width + 8; height: soundHead.height + 8
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ShellState.wifiListOpen = false; ShellState.bluetoothOpen = false; ShellState.remoteOpen = false;
                            ShellState.soundOpen = !ShellState.soundOpen;
                        }
                    }
                    Row {
                        x: 8; y: 32
                        spacing: 8
                        Rectangle {
                            width: 32; height: 32; radius: 16
                            color: muteMouse.containsMouse ? Theme.card : "transparent"
                            Icon { anchors.centerIn: parent; path: Audio.muted ? Icons.volumeOff : Icons.volume; size: 18 }
                            MouseArea { id: muteMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Audio.toggleMute() }
                        }
                        Slider {
                            width: panel.width - 28 - 16 - 32 - 8 - 44 - 8
                            anchors.verticalCenter: parent.verticalCenter
                            name: I18n.tr("Volume")
                            value: Audio.muted ? 0 : Audio.volume
                            opacity: Audio.ready ? 1 : 0.4
                            onMoved: v => Audio.setVolume(v)
                        }
                        Text {
                            width: 44
                            horizontalAlignment: Text.AlignRight
                            anchors.verticalCenter: parent.verticalCenter
                            text: Audio.muted ? I18n.tr("off") : Math.round(Audio.volume * 100) + "%"
                            color: Theme.ink
                            font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
                        }
                    }
                }

                // ---------- Where sound goes, and AirPlay speakers ----------
                Rectangle {
                    visible: ShellState.soundOpen
                    width: parent.width
                    height: soundCol.implicitHeight + 16
                    radius: 16
                    color: Theme.card
                    border.color: Theme.accent
                    border.width: 2

                    Column {
                        id: soundCol
                        x: 8; y: 8
                        width: parent.width - 16

                        Repeater {
                            model: Audio.outputs
                            delegate: Rectangle {
                                id: outRow
                                required property var modelData
                                readonly property bool current: Audio.sink === modelData
                                width: soundCol.width
                                height: 36
                                radius: 10
                                color: outMouse.containsMouse ? Theme.hover : "transparent"
                                Icon {
                                    x: 8; anchors.verticalCenter: parent.verticalCenter
                                    path: Icons.check; size: 16
                                    color: Theme.accent
                                    visible: outRow.current
                                }
                                Text {
                                    x: 32; width: parent.width - 40
                                    anchors.verticalCenter: parent.verticalCenter
                                    elide: Text.ElideRight
                                    text: Audio.nameOf(outRow.modelData)
                                    color: outRow.current ? Theme.accentDark : Theme.ink
                                    font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: outRow.current ? Font.DemiBold : Font.Normal }
                                }
                                MouseArea { id: outMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Audio.choose(outRow.modelData) }
                            }
                        }
                        Text {
                            visible: Audio.outputs.length === 0
                            x: 8; height: 36
                            verticalAlignment: Text.AlignVCenter
                            text: I18n.tr("No speakers")
                            color: Theme.inkMuted
                            font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale) }
                        }

                        Rectangle { x: 8; width: parent.width - 16; height: 1; color: Theme.line }

                        // AirPlay speakers on the network as outputs
                        Item {
                            width: parent.width
                            height: 52
                            Column {
                                x: 8; width: parent.width - 16 - 48
                                anchors.verticalCenter: parent.verticalCenter
                                Text {
                                    text: I18n.tr("AirPlay speakers")
                                    color: Theme.ink
                                    font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
                                }
                                Text {
                                    width: parent.width; wrapMode: Text.WordWrap
                                    text: Audio.airplay ? I18n.tr("AirPlay speakers on your network show up in this list.") : I18n.tr("Play on speakers such as a receiver or AirPort Express.")
                                    color: Theme.inkMuted
                                    font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale) }
                                }
                            }
                            Switch {
                                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                name: I18n.tr("AirPlay speakers")
                                on: Audio.airplay
                                onClicked: Audio.setAirplay(!Audio.airplay)
                            }
                        }
                    }
                }

                // ---------- Brightness (only for a screen with a backlight) ----------
                Rectangle {
                    visible: Brightness.available
                    width: parent.width
                    height: 52
                    radius: 16
                    color: Theme.subtle

                    Row {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        Icon { path: Icons.sunDim; size: 18 }
                        Slider {
                            width: panel.width - 28 - 28 - 18 - 18 - 8 * 3 - 44
                            anchors.verticalCenter: parent.verticalCenter
                            name: I18n.tr("Brightness")
                            value: Brightness.value
                            onMoved: v => Brightness.set(v)
                        }
                        Icon { path: Icons.sun; size: 18 }
                        Text {
                            width: 44
                            horizontalAlignment: Text.AlignRight
                            anchors.verticalCenter: parent.verticalCenter
                            text: Math.round(Brightness.value * 100) + "%"
                            color: Theme.ink
                            font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
                        }
                    }
                }

                // ---------- Battery and power profile (only with a battery) ----------
                BatteryCard {
                    visible: Battery.available
                    width: parent.width
                }

                // ---------- The computer: health and numbers ----------
                Rectangle {
                    id: piCard
                    width: parent.width
                    height: piCol.implicitHeight + 24
                    radius: 16
                    color: Theme.subtle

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
                                    font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
                                }
                            }
                            Row {
                                visible: Computer.isPi && Health.level === 0
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                spacing: 4
                                Icon { path: Icons.check; size: 14; color: piCard.good }
                                Text {
                                    text: I18n.tr("All good")
                                    color: piCard.good
                                    font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold }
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
                                color: modelData.level === 2 ? Theme.dangerSoft : Theme.warnSoft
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
                                        font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.Bold }
                                    }
                                    Text {
                                        width: parent.width
                                        wrapMode: Text.WordWrap
                                        text: problem.modelData.advice
                                        color: Theme.ink
                                        lineHeight: 1.15
                                        font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale) }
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
                                    [SystemInfo.cpu + "%", I18n.tr("Processor")],
                                    Computer.sensor ? [SystemInfo.temperature + "°C", I18n.tr("Temperature")] : null,
                                    [Health.format(SystemInfo.memUsed, 1) + " GB", I18n.tr("of %1 GB memory").arg(Math.round(SystemInfo.memTotal))],
                                    Health.clockMHz > 0 ? [Health.clockMHz >= 1000 ? Health.format(Health.clockMHz / 1000, 1) + " GHz" : Health.clockMHz + " MHz", I18n.tr("Clock speed")] : null,
                                    Health.fanRpm >= 0 ? [Health.fanRpm === 0 ? I18n.tr("Quiet") : I18n.tr("%1 rpm").arg(Health.fanRpm), I18n.tr("Fan")] : null,
                                    Health.watts >= 0
                                        ? ["≈ " + Health.format(Health.watts, 1) + " W", I18n.tr("Power use") + (Health.supplyVolts > 0 ? " · " + Health.format(Health.supplyVolts, 2) + " V" : "")]
                                        : null
                                ].filter(n => n !== null)   // only what this computer can tell
                                Column {
                                    required property var modelData
                                    width: piCol.width / 3
                                    Text { text: modelData[0]; color: Theme.ink; font { family: Theme.font; pixelSize: Math.round(18 * Theme.textScale); weight: Font.Bold } }
                                    Text { width: parent.width - 4; elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9; text: modelData[1]; color: Theme.inkMuted; font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale) } }
                                }
                            }
                        }
                    }
                }

                // ---------- Settings, lock, log out, restart, turn off ----------
                Rectangle {
                    width: parent.width
                    height: root.confirm !== null ? Math.max(76, ask.implicitHeight + 20) : 76
                    radius: 16
                    color: Theme.subtle

                    Row {
                        visible: root.confirm === null
                        anchors.centerIn: parent
                        spacing: 4
                        Repeater {
                            model: root.powerActions
                            Item {
                                id: action
                                required property var modelData
                                function press() {
                                    if (action.modelData.app) {
                                        const e = DesktopEntries.byId(action.modelData.app);
                                        root.close();
                                        Apps.launch(e);
                                    } else if (action.modelData.lock) {
                                        root.close();
                                        ShellState.lockRequested();
                                    } else if (action.modelData.sleep) {
                                        root.close();
                                        ShellState.sleepRequested();
                                    } else root.confirm = action.modelData;
                                }
                                activeFocusOnTab: true
                                Accessible.role: Accessible.Button
                                Accessible.name: modelData.label
                                Accessible.onPressAction: press()
                                Keys.onSpacePressed: press()
                                Keys.onReturnPressed: press()
                                FocusRing { radius: 12 }
                                width: (panel.width - 40 - 4 * (root.powerActions.length - 1)) / root.powerActions.length
                                height: 60
                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 36; height: 36; radius: 18
                                    color: actMouse.containsMouse || action.modelData.app ? Theme.accentSoft : Theme.card
                                    Icon {
                                        anchors.centerIn: parent
                                        path: action.modelData.icon
                                        size: 17
                                        color: actMouse.containsMouse || action.modelData.app ? Theme.accentDark : Theme.ink
                                    }
                                }
                                Text {
                                    // a long name goes over two lines, or gets smaller
                                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 38 }
                                    width: parent.width + 4; height: 22
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    lineHeight: 0.9
                                    fontSizeMode: Text.Fit
                                    minimumPixelSize: 8
                                    elide: Text.ElideRight
                                    text: action.modelData.label
                                    color: Theme.ink
                                    font { family: Theme.font; pixelSize: Math.round(10 * Theme.textScale); weight: Font.Medium }
                                }
                                MouseArea {
                                    id: actMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: action.press()
                                }
                            }
                        }
                    }

                    // "Are you sure?"
                    Column {
                        id: ask
                        visible: root.confirm !== null
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 14 }
                        spacing: 8
                        Text {
                            // two lines in a long language: the box is high enough for them
                            width: parent.width; wrapMode: Text.WordWrap
                            maximumLineCount: 2; elide: Text.ElideRight
                            fontSizeMode: Text.Fit; minimumPixelSize: 9
                            text: root.confirm ? root.confirm.question : ""
                            color: Theme.ink
                            font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
                        }
                        Row {
                            anchors.right: parent.right
                            spacing: 8
                            Rectangle {
                                width: 100; height: 30; radius: 10
                                color: noMouse.containsMouse ? Theme.hover : Theme.card
                                Text { anchors.centerIn: parent; text: I18n.tr("Cancel"); color: Theme.ink; font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold } }
                                MouseArea { id: noMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.confirm = null }
                            }
                            Rectangle {
                                width: 110; height: 30; radius: 10
                                color: yesMouse.containsMouse ? Theme.accentDeep : Theme.accent
                                Text { anchors.centerIn: parent; text: root.confirm ? root.confirm.yes : ""; color: "white"; font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold } }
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
                        text: I18n.tr("Notifications")
                        color: Theme.ink
                        font { family: Theme.font; pixelSize: Math.round(14 * Theme.textScale); weight: Font.Bold }
                    }
                    Text {
                        visible: Notifs.list.length > 0
                        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                        text: I18n.tr("Clear all")
                        color: clearMouse.containsMouse || Theme.contrast ? Theme.accentDark : Theme.accent
                        font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold }
                        MouseArea { id: clearMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.clearAll() }
                    }
                }

                Text {
                    visible: Notifs.list.length === 0
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    topPadding: 6; bottomPadding: 10
                    text: I18n.tr("No notifications")
                    color: Theme.inkMuted
                    font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale) }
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
