import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// The top of the screen: three floating pills instead of a full menu bar.
// Left: the Lychee Desktop button. Middle: date and time. Right: status.
PanelWindow {
    id: root

    WlrLayershell.namespace: "lychee-topbar"
    anchors { top: true; left: true; right: true }
    implicitHeight: 50
    exclusiveZone: 46
    color: "transparent"

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // Left: logo. A click opens Compass (search and launch).
    Pill {
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        padding: 12
        clickable: true
        name: "Compass"
        onClicked: ShellState.toggleCompass()
        Logo { size: 22 }
        Text {
            text: "Lychee"
            font { family: Theme.font; pixelSize: Math.round(14 * Theme.textScale); weight: Font.DemiBold }
            color: Theme.ink
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // Middle: date and time. A click opens the calendar.
    Pill {
        anchors.centerIn: parent
        clickable: true
        color: ShellState.calendarOpen ? Theme.card : (hovered ? Theme.glassHover : Theme.glass)
        name: Qt.locale().toString(clock.date, "dddd d MMMM") + ", " + Formats.time(clock.date)
        onClicked: ShellState.toggleCalendar()
        Text {
            text: Qt.locale().toString(clock.date, "ddd d MMM")
            font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
            color: Theme.ink
            anchors.verticalCenter: parent.verticalCenter
        }
        Rectangle { width: 4; height: 4; radius: 2; color: Theme.inkMuted; anchors.verticalCenter: parent.verticalCenter }
        Text {
            text: Formats.time(clock.date)
            font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
            color: Theme.ink
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // Right: status. The icons show the actual state; a click opens the
    // quick panel. Hover an icon for a short explanation; scroll over the
    // speaker to change the volume.
    Pill {   // shows or hides the on-screen keyboard, while that is on (Settings → Accessibility)
        visible: Accessibility.keyboard
        anchors { right: status.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        padding: 12
        clickable: true
        name: I18n.tr("On-screen keyboard")
        onClicked: Accessibility.toggleKeyboard()
        Icon { path: Icons.keyboard; size: 18; color: Accessibility.keyboardShown ? Theme.accentDark : Theme.ink }
    }
    Pill {
        id: status
        name: ["temp", "wifi"].concat(Vpn.connected ? ["vpn"] : [], ["sound"], Battery.available ? ["battery"] : [], ["notifications"]).map(k => root.hintText(k)).join(", ")
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        padding: 12
        clickable: true
        color: ShellState.quickOpen ? Theme.card : (hovered ? Theme.glassHover : Theme.glass)
        onClicked: {
            ShellState.barHint = ""; root.shownHint = "";
            if (updates.visible && root.hintAt(updates)) SoftwareUpdates.openMarket();   // the updates icon: Market
            else ShellState.toggleQuick();
        }
        onWheeled: (steps, x, y) => {
            if (root.hintAt(speaker) && Audio.ready) Audio.setVolume(Math.round((Audio.volume + steps * 0.05) * 20) / 20);
        }

        Row {   // updates are waiting (only then): a click here opens Market
            id: updates
            visible: SoftwareUpdates.count > 0
            spacing: 3
            anchors.verticalCenter: parent.verticalCenter
            Icon { path: Icons.download; color: Theme.accentDark; size: 16; stroke: 2 }
            Text {
                text: SoftwareUpdates.count
                font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
                color: Theme.accentDark
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        Row {
            id: temp
            visible: Computer.sensor !== "" || Health.level > 0
            spacing: 3
            anchors.verticalCenter: parent.verticalCenter
            readonly property color tint: Health.level === 2 ? "#C93C3C" : Health.level === 1 ? "#B7791F" : Theme.accentDark
            Icon { path: Health.level > 0 ? Icons.warning : Icons.thermometer; color: parent.tint; size: 16 }
            Text {
                visible: Computer.sensor !== ""
                text: SystemInfo.temperature + "°"
                font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
                color: parent.tint
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        Item {   // Wi-Fi: the arcs that are lit show the signal strength
            id: wifi
            width: 17; height: 17
            anchors.verticalCenter: parent.verticalCenter
            readonly property int bars: Wifi.current ? Wifi.bars(Wifi.current) : 0
            Icon {   // the unlit arcs, faint
                anchors.centerIn: parent
                visible: wifi.bars > 0 && wifi.bars < 3
                path: Icons.wifi; size: 17; opacity: 0.25
            }
            Icon {
                anchors.centerIn: parent
                size: 17
                path: Wifi.none ? (Wifi.wiredConnected ? Icons.cable : Icons.wifiOff)
                    : !Wifi.enabled ? Icons.wifiOff
                    : wifi.bars === 3 ? Icons.wifi : wifi.bars === 2 ? Icons.wifi2 : wifi.bars === 1 ? Icons.wifi1
                    : Wifi.wiredConnected ? Icons.cable : Icons.wifiOff
                opacity: Wifi.enabled && !Wifi.current && !Wifi.wiredConnected ? 0.45 : 1
            }
        }
        Icon {   // only while a VPN is connected
            id: vpn
            visible: Vpn.connected
            path: Icons.shield; size: 17
        }
        Icon {   // Bluetooth: only while a device is connected
            id: bluetooth
            visible: Bluetooth.connected.length > 0
            path: Icons.bluetooth; size: 17
        }
        Icon {   // speaker: no, one or two waves for soft, medium, loud
            id: speaker
            size: 17
            path: !Audio.ready || Audio.muted || Audio.volume < 0.005 ? Icons.volumeOff
                : Audio.volume < 0.34 ? Icons.volumeLow
                : Audio.volume < 0.67 ? Icons.volume : Icons.volumeHigh
        }
        Row {   // only with a battery
            id: battery
            visible: Battery.available
            spacing: 3
            anchors.verticalCenter: parent.verticalCenter
            readonly property color tint: Battery.level === 2 ? "#C93C3C" : Battery.level === 1 ? "#B7791F" : Theme.ink
            BatteryIcon { color: parent.tint }
            Text {
                text: Battery.percent + "%"
                font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
                color: parent.tint
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        Item {
            id: bell
            width: 17; height: 17
            anchors.verticalCenter: parent.verticalCenter
            Icon { anchors.centerIn: parent; path: Notifs.doNotDisturb ? Icons.moon : Icons.bell; size: 17 }
            Rectangle {   // number of new notifications
                visible: Notifs.unread > 0 && !Notifs.doNotDisturb
                x: 9; y: -5
                width: Math.max(16, badge.implicitWidth + 8); height: 16; radius: 8
                color: Theme.accent
                border.color: Theme.card
                Text { id: badge; anchors.centerIn: parent; text: Notifs.unread > 9 ? "9+" : Notifs.unread; color: "white"; font { family: Theme.font; pixelSize: Math.round(10 * Theme.textScale); weight: Font.Bold } }
            }
        }
    }

    // ---- Explanation when you rest the mouse on an icon ----

    // Is the mouse over this icon (with a little margin, the icons are small)?
    function hintAt(item) {
        if (!status.hovered) return false;
        const p = item.mapFromItem(status, status.mouseX, status.mouseY);
        return p.x >= -5 && p.x <= item.width + 5;
    }
    readonly property string hoverHint: ShellState.quickOpen ? ""
        : updates.visible && hintAt(updates) ? "updates" : hintAt(temp) ? "temp" : hintAt(wifi) ? "wifi" : vpn.visible && hintAt(vpn) ? "vpn" : bluetooth.visible && hintAt(bluetooth) ? "bluetooth" : hintAt(speaker) ? "sound" : battery.visible && hintAt(battery) ? "battery" : hintAt(bell) ? "notifications" : ""
    property string shownHint: ""
    onHoverHintChanged: {
        if (hoverHint === "") { hintDelay.stop(); shownHint = ""; }
        else if (shownHint !== "") shownHint = hoverHint;   // already showing: follow at once
        else hintDelay.restart();
    }
    Timer { id: hintDelay; interval: 500; onTriggered: root.shownHint = root.hoverHint }

    readonly property string hintKey: ShellState.barHint || shownHint
    readonly property var hintItem: ({ temp: temp, wifi: wifi, vpn: vpn, bluetooth: bluetooth, sound: speaker, battery: battery, notifications: bell, updates: updates })[hintKey] ?? null
    // Show the window one moment later, once its text (and so its size) is known.
    property bool hintVisible: false
    onHintItemChanged: { if (!hintItem) hintVisible = false; else Qt.callLater(() => hintVisible = hintItem !== null); }

    function hintText(key) {
        if (key === "temp")
            return I18n.tr("Temperature %1 °C").arg(SystemInfo.temperature) + (Computer.isPi ? " · " + Health.summary : "");
        if (key === "wifi") {
            if (Wifi.none) return Wifi.wiredConnected ? I18n.tr("Connected by cable") : I18n.tr("Not connected");
            if (!Wifi.enabled) return I18n.tr("Wi-Fi is off");
            if (Wifi.current) return "Wi-Fi: " + Wifi.current.name + " · " + ["", I18n.tr("weak signal"), I18n.tr("fair signal"), I18n.tr("strong signal")][Wifi.bars(Wifi.current)];
            return Wifi.wiredConnected ? I18n.tr("Connected by cable") : I18n.tr("Wi-Fi: not connected");
        }
        if (key === "vpn")
            return "VPN: " + Vpn.name;
        if (key === "bluetooth")
            return "Bluetooth: " + Bluetooth.connected.map(d => d.name).join(", ");
        if (key === "sound") {
            if (Audio.none) return I18n.tr("No speakers: connect them over USB, Bluetooth or a monitor's HDMI");
            if (!Audio.ready) return I18n.tr("No sound device");
            if (Audio.muted) return I18n.tr("Sound muted");
            return I18n.tr("Sound %1% · scroll to change").arg(Math.round(Audio.volume * 100));
        }
        if (key === "battery")
            return I18n.tr("Battery %1%").arg(Battery.percent) + " · " + Battery.status;
        if (key === "updates")
            return I18n.trn("1 update ready · click to install", "%1 updates ready · click to install", SoftwareUpdates.count);
        if (key === "notifications") {
            if (Notifs.doNotDisturb) return I18n.tr("Do not disturb is on");
            return Notifs.unread === 0 ? I18n.tr("No new notifications")
                : I18n.trn("1 new notification", "%1 new notifications", Notifs.unread);
        }
        return "";
    }

    PopupWindow {
        visible: root.hintVisible
        anchor.item: root.hintItem ?? status
        anchor.rect.x: (root.hintItem ? root.hintItem.width : 0) / 2
        anchor.rect.y: (root.hintItem ? root.hintItem.height : 0) + 14
        anchor.gravity: Edges.Bottom
        implicitWidth: hintLabel.implicitWidth + 20
        implicitHeight: hintLabel.implicitHeight + 12
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: Theme.glassHover          // glass, like the pills of the top bar
            border.color: Theme.glassBorder
            Text {
                id: hintLabel
                anchors.centerIn: parent
                text: root.hintText(root.hintKey)
                color: Theme.labelInk
                font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.Medium }
            }
        }
    }
}
