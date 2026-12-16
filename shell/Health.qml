pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Pi-gezondheid: is the power supply good enough and is the Pi not too hot?
// The firmware keeps track of this (vcgencmd get_throttled), but Raspberry Pi OS
// hardly shows it. A weak power supply is the most common cause of vague problems.
//
// Also: clock speed, fan speed and (Pi 5) power use and supply voltage.
Singleton {
    id: root

    // What the firmware reports. Bits 0–3 are "now", bits 16–19 "since boot".
    property int throttled: 0
    // For testing: a fake value, e.g. "0x50005". Empty = the real value.
    property string simulated: ""
    readonly property int flags: simulated !== "" ? parseInt(simulated) : throttled

    property int clockMHz: 0
    property int fanRpm: -1          // -1 = no fan found
    property real watts: -1          // -1 = unknown (only the Pi 5 can measure this)
    property real supplyVolts: -1    // -1 = unknown
    property bool usbLimited: false  // Pi 5: the power supply did not offer 5 A

    readonly property bool isPi5: SystemInfo.model.indexOf("Pi 5") >= 0 || SystemInfo.model.indexOf("Pi 500") >= 0

    function bit(n) { return (flags >> n) & 1; }

    // Everything that is not right, worst first. level 2 = problem now, 1 = pay attention.
    readonly property var problems: {
        const p = [];
        const t = SystemInfo.temperature;
        if (bit(0))
            p.push({ group: "stroom", level: 2, title: "Te weinig stroom",
                     advice: "De voeding levert nu te weinig stroom, waardoor de Pi kan haperen of bestanden kan beschadigen. Gebruik de officiële voeding van Raspberry Pi (27 W voor de Pi 5, 15 W voor de Pi 4) en een korte kabel." });
        else if (bit(16))
            p.push({ group: "stroom", level: 1, title: "Even te weinig stroom gehad",
                     advice: "Sinds het opstarten was de stroom een moment te laag. Gebeurt dat vaker, gebruik dan de officiële voeding van Raspberry Pi of koppel zware USB-apparaten los." });

        if (t >= 80 || (bit(2) && !bit(0)))
            p.push({ group: "warmte", level: 2, title: bit(2) ? "Te warm: de Pi remt af" : "Te warm",
                     advice: "De Pi is " + t + " °C en werkt langzamer om af te koelen. Zorg dat er lucht bij kan, of gebruik een koeler of behuizing met ventilator." });
        else if (t >= 70 || bit(3))
            p.push({ group: "warmte", level: 1, title: "Warm",
                     advice: "De Pi is " + t + " °C. Boven 80 °C gaat hij langzamer werken. Een koeler of ventilator helpt." });
        else if (bit(18) && !bit(16))
            p.push({ group: "warmte", level: 1, title: "Eerder afgeremd door warmte",
                     advice: "Sinds het opstarten was de Pi een tijdje te warm en werkte hij langzamer. Nu is het weer in orde." });

        if (usbLimited)
            p.push({ group: "usb", level: 1, title: "USB-poorten krijgen minder stroom",
                     advice: "De voeding geeft geen 5 A, dus de USB-poorten leveren samen maximaal 0,6 A. Met de officiële 27 W-voeding van Raspberry Pi is dat 1,6 A." });

        return p.sort((a, b) => b.level - a.level);
    }
    readonly property int level: problems.length ? problems[0].level : 0
    readonly property string summary: level === 0 ? "Alles in orde" : problems[0].title

    // ---------- Reading the values ----------

    Process {
        id: reader
        command: ["sh", "-c",
            "echo T=$(vcgencmd get_throttled 2>/dev/null | cut -d= -f2);" +
            "echo C=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq 2>/dev/null);" +
            "for h in /sys/class/hwmon/hwmon*; do [ \"$(cat $h/name)\" = pwmfan ] && echo F=$(cat $h/fan1_input); done;" +
            "vcgencmd pmic_read_adc 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }

    Process {
        id: usbCheck
        command: ["vcgencmd", "get_config", "usb_max_current_enable"]
        stdout: StdioCollector {
            onStreamFinished: root.usbLimited = root.isPi5 && text.trim() === "usb_max_current_enable=0"
        }
    }

    function parse(text) {
        const amps = {}, volts = {};
        let fan = -1;
        for (const line of text.split("\n")) {
            let m;
            if ((m = line.match(/^T=(0x[0-9a-fA-F]+)/))) root.throttled = parseInt(m[1]);
            else if ((m = line.match(/^C=(\d+)/))) root.clockMHz = Math.round(parseInt(m[1]) / 1000);
            else if ((m = line.match(/^F=(\d+)/))) fan = parseInt(m[1]);
            else if ((m = line.match(/^\s*(\S+)_A current\(\d+\)=([\d.]+)A/))) amps[m[1]] = parseFloat(m[2]);
            else if ((m = line.match(/^\s*(\S+)_V volt\(\d+\)=([\d.]+)V/))) volts[m[1]] = parseFloat(m[2]);
        }
        root.fanRpm = fan;
        // Power of the Pi itself (without USB devices): current × voltage of each rail.
        let w = 0, any = false;
        for (const k in amps) if (volts[k] !== undefined) { w += amps[k] * volts[k]; any = true; }
        root.watts = any ? w : -1;
        root.supplyVolts = volts["EXT5V"] ?? -1;
    }

    Timer {
        interval: 5000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: reader.running = true
    }
    Component.onCompleted: usbCheck.running = true

    // ---------- Notifications ----------

    // Highest level we already warned about, per group, so we warn once and not every 5 seconds.
    property var warned: ({})
    onProblemsChanged: {
        const w = Object.assign({}, warned);
        for (const p of problems) {
            if ((w[p.group] ?? 0) >= p.level) continue;
            w[p.group] = p.level;
            Quickshell.execDetached(["notify-send", "-a", "Pi-gezondheid", "-i", "dialog-warning",
                                     "-u", p.level === 2 ? "critical" : "normal", p.title, p.advice]);
        }
        warned = w;
    }

    function format(n, digits) { return n.toFixed(digits).replace(".", ","); }
}
