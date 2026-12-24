pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// The battery of this computer (UPower): how full it is, how long it lasts,
// warnings when it is low, and the power profiles (power-profiles-daemon).
// Nothing of it shows on a computer without a battery (Computer.battery).
//
// For testing without one: LYCHEE_BATTERY="<percent> <state> <seconds>", with
// state charging, discharging, full or plugged, together with a computer that
// has a battery (LYCHEE_COMPUTER=laptop), or:
//   qs -p <folder> ipc call battery simulate "8 discharging 1200"    ("" = the real one)
Singleton {
    id: root

    property string simulated: Quickshell.env("LYCHEE_BATTERY") || ""
    readonly property var pretend: {
        const m = simulated.match(/^(\d+) (charging|discharging|full|plugged)(?: (\d+))?$/);
        return m ? { percent: parseInt(m[1]), state: m[2], seconds: parseInt(m[3] || "0") } : null;
    }

    // UPower puts all batteries of the computer together in one "display device";
    // the one in a mouse or a phone is not part of it
    readonly property var device: UPower.displayDevice
    readonly property bool real: !!device && device.ready && device.isLaptopBattery && device.isPresent
    readonly property bool available: Computer.battery && (pretend !== null || real)

    readonly property int percent: !available ? 0 : pretend ? pretend.percent : Math.round(device.percentage * 100)
    readonly property string state: !available ? "" : pretend ? pretend.state
        : device.state === UPowerDeviceState.Charging ? "charging"
        : device.state === UPowerDeviceState.FullyCharged ? "full"
        : device.state === UPowerDeviceState.PendingCharge ? "plugged"     // on mains, not charging
        : "discharging"
    readonly property bool charging: state === "charging"
    // Seconds until empty or full; 0 while UPower does not know yet
    readonly property real seconds: !available ? 0 : pretend ? pretend.seconds
        : charging ? device.timeToFull : state === "discharging" ? device.timeToEmpty : 0

    // 2 = almost empty, 1 = low, 0 = fine (or on mains)
    readonly property int level: state !== "discharging" ? 0 : percent <= 10 ? 2 : percent <= 20 ? 1 : 0

    function duration(s) {
        const minutes = Math.max(1, Math.round(s / 60));
        return minutes < 60 ? I18n.tr("%1 min").arg(minutes)
            : I18n.tr("%1 h %2 min").arg(Math.floor(minutes / 60)).arg(minutes % 60);
    }
    // One line about what is going on: "2 h 10 min left", "Fully charged"…
    readonly property string status: state === "full" ? I18n.tr("Fully charged")
        : state === "plugged" ? I18n.tr("Plugged in, not charging")
        : charging ? (seconds > 0 ? I18n.tr("Charging · %1 until full").arg(duration(seconds)) : I18n.tr("Charging"))
        : seconds > 0 ? I18n.tr("%1 left").arg(duration(seconds)) : I18n.tr("On battery")

    // ---------- Warnings ----------

    // One at 20%, one at 10% and one at 5%; again only after it was on mains
    readonly property int warning: state !== "discharging" ? 0 : percent <= 5 ? 3 : level
    property int warned: 0
    onWarningChanged: warnLater.restart()
    onStateChanged: if (state !== "" && state !== "discharging") warned = 0
    // A moment later, so the time left belongs to the same reading
    Timer { id: warnLater; interval: 1000; onTriggered: root.warn() }
    function warn() {
        if (warning <= warned) return;
        warned = warning;
        const title = warning === 1 ? I18n.tr("Battery low: %1%").arg(percent) : I18n.tr("Battery almost empty: %1%").arg(percent);
        const advice = warning === 3 ? I18n.tr("Plug in the charger now, or save your work and turn the computer off.")
                                     : I18n.tr("Plug in the charger soon.");
        Quickshell.execDetached(["notify-send", "-a", I18n.tr("Battery"), "-i", "battery-caution",
                                 "-u", warning === 1 ? "normal" : "critical", "-h", "boolean:lychee-battery:true", title, advice]);
    }

    // ---------- Power profiles ----------

    property var profiles: []        // of "power-saver", "balanced" and "performance"; [] without the service
    property string profile: ""

    Process {
        id: reader
        command: ["sh", "-c", "LC_ALL=C powerprofilesctl list 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = [];
                let active = "";
                for (const line of text.split("\n")) {
                    const m = line.match(/^(\*?)\s*(power-saver|balanced|performance):\s*$/);
                    if (!m) continue;
                    found.push(m[2]);
                    if (m[1]) active = m[2];
                }
                root.profiles = ["power-saver", "balanced", "performance"].filter(p => found.includes(p));
                root.profile = active;
            }
        }
    }
    function refresh() { if (available && !reader.running) reader.running = true; }
    onAvailableChanged: refresh()
    Component.onCompleted: refresh()
    // Something else may have changed it, like Settings
    Connections {
        target: ShellState
        function onQuickOpenChanged() { if (ShellState.quickOpen) root.refresh(); }
    }

    function setProfile(name) {
        if (!profiles.includes(name) || writer.running) return;
        profile = name;
        writer.command = ["powerprofilesctl", "set", name];
        writer.running = true;
    }
    Process {
        id: writer
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("powerprofilesctl:", text.trim()) }
        onExited: root.refresh()
    }
}
