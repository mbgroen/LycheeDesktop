pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// How the computer is doing: clock speed and fan speed, and on a Raspberry Pi also Pi
// health (pi/PiHealth.qml, from the package lychee-pi): warnings about power and heat,
// power use and supply voltage.
Singleton {
    id: root

    // For testing: a fake value of the Pi's firmware, e.g. "0x50005". Empty = the real value.
    property string simulated: ""

    property int clockMHz: 0
    property int fanRpm: -1          // -1 = no fan found

    // Only on a Raspberry Pi; elsewhere the file is not even installed
    LazyLoader {
        id: piHealth
        source: Computer.surelyPi ? Qt.resolvedUrl("pi/PiHealth.qml") : ""
        active: source != ""
    }
    readonly property var pi: piHealth.item
    readonly property int throttled: pi?.throttled ?? 0
    readonly property real watts: pi?.watts ?? -1               // -1 = unknown
    readonly property real supplyVolts: pi?.supplyVolts ?? -1   // -1 = unknown

    // Everything that is not right, worst first. level 2 = problem now, 1 = pay attention.
    readonly property var problems: pi?.problems ?? []
    readonly property int level: problems.length ? problems[0].level : 0
    readonly property string summary: level === 0 ? I18n.tr("All good") : problems[0].title

    // ---------- Reading the values ----------

    Process {
        id: reader
        command: ["sh", "-c",
            "echo C=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq 2>/dev/null);" +
            "for f in /sys/class/hwmon/hwmon*/fan1_input; do [ -r \"$f\" ] && echo F=$(cat \"$f\") && break; done"]
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }

    function parse(text) {
        let fan = -1;
        for (const line of text.split("\n")) {
            let m;
            if ((m = line.match(/^C=(\d+)/))) root.clockMHz = Math.round(parseInt(m[1]) / 1000);
            else if ((m = line.match(/^F=(\d+)/))) fan = parseInt(m[1]);
        }
        root.fanRpm = Computer.fan ? fan : -1;
    }

    Timer {
        interval: 5000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: reader.running = true
    }

    // ---------- Notifications ----------

    // Highest level we already warned about, per group, so we warn once and not every 5 seconds.
    property var warned: ({})
    onProblemsChanged: {
        const w = Object.assign({}, warned);
        for (const p of problems) {
            if ((w[p.group] ?? 0) >= p.level) continue;
            w[p.group] = p.level;
            Quickshell.execDetached(["notify-send", "-a", I18n.tr("Computer health"), "-i", "dialog-warning",
                                     "-u", p.level === 2 ? "critical" : "normal", p.title, p.advice]);
        }
        warned = w;
    }

    function format(n, digits) { return n.toFixed(digits).replace(".", Qt.locale().decimalPoint); }
}
