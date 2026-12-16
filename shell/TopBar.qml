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

    // Left: logo. A click opens Kompas (search and launch).
    Pill {
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        padding: 12
        clickable: true
        onClicked: ShellState.toggleKompas()
        Logo { size: 22 }
        Text {
            text: "Lychee"
            font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold }
            color: Theme.ink
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // Middle: date and time.
    Pill {
        anchors.centerIn: parent
        Text {
            text: Qt.locale("nl_NL").toString(clock.date, "ddd d MMM")
            font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
            color: Theme.ink
            anchors.verticalCenter: parent.verticalCenter
        }
        Rectangle { width: 4; height: 4; radius: 2; color: Theme.inkMuted; anchors.verticalCenter: parent.verticalCenter }
        Text {
            text: Qt.formatTime(clock.date, "HH:mm")
            font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
            color: Theme.ink
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // Right: status. A click opens the quick panel.
    Pill {
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        padding: 12
        clickable: true
        color: ShellState.quickOpen ? "white" : (hovered ? Qt.rgba(1, 1, 1, 0.95) : Theme.glass)
        onClicked: ShellState.toggleQuick()

        Row {
            spacing: 3
            anchors.verticalCenter: parent.verticalCenter
            readonly property color tint: Health.level === 2 ? "#C93C3C" : Health.level === 1 ? "#B7791F" : Theme.accentDark
            Icon { path: Health.level > 0 ? Icons.warning : Icons.thermometer; color: parent.tint; size: 16 }
            Text {
                text: SystemInfo.temperature + "°"
                font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
                color: parent.tint
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        Icon {
            path: !Wifi.enabled ? Icons.wifiOff : Wifi.current ? Icons.wifi : Wifi.wiredConnected ? Icons.cable : Icons.wifiOff
            opacity: Wifi.enabled && !Wifi.current && !Wifi.wiredConnected ? 0.45 : 1
            size: 17
        }
        Icon { path: Audio.muted || (Audio.ready && Audio.volume === 0) ? Icons.volumeOff : Icons.volume; size: 17 }
        Item {
            width: 17; height: 17
            anchors.verticalCenter: parent.verticalCenter
            Icon { anchors.centerIn: parent; path: Notifs.doNotDisturb ? Icons.moon : Icons.bell; size: 17 }
            Rectangle {   // number of new notifications
                visible: Notifs.unread > 0 && !Notifs.doNotDisturb
                x: 9; y: -5
                width: Math.max(16, badge.implicitWidth + 8); height: 16; radius: 8
                color: Theme.accent
                border.color: "white"
                Text { id: badge; anchors.centerIn: parent; text: Notifs.unread > 9 ? "9+" : Notifs.unread; color: "white"; font { family: Theme.font; pixelSize: 10; weight: Font.Bold } }
            }
        }
    }
}
