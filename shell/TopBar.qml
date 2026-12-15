import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// The top of the screen: three floating pills instead of a full menu bar.
// Left: the LycheeOS button. Middle: date and time. Right: status.
PanelWindow {
    id: root

    WlrLayershell.namespace: "lychee-topbar"
    anchors { top: true; left: true; right: true }
    implicitHeight: 50
    exclusiveZone: 46
    color: "transparent"

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // CPU temperature, read every 5 seconds.
    property int temperature: 0
    FileView { id: tempFile; path: "/sys/class/thermal/thermal_zone0/temp" }
    Timer {
        interval: 5000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { tempFile.reload(); root.temperature = Math.round(parseInt(tempFile.text()) / 1000) || 0; }
    }

    // Left: logo. For now a click cycles through the colour themes;
    // later it opens Kompas (search and launch).
    Pill {
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        padding: 12
        clickable: true
        onClicked: Theme.next()
        Logo { size: 22 }
        Text {
            text: "LycheeOS"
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

    // Right: status.
    Pill {
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        padding: 12
        Row {
            spacing: 3
            anchors.verticalCenter: parent.verticalCenter
            Icon { path: Icons.thermometer; color: Theme.accentDark; size: 16 }
            Text {
                text: root.temperature + "°"
                font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
                color: Theme.accentDark
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        Icon { path: Icons.wifi; size: 17 }
        Icon { path: Icons.volume; size: 17 }
        Icon { path: Icons.bell; size: 17 }
    }
}
