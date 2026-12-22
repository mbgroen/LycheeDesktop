pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Pi-gezondheid: is the power supply good enough and is the Pi not too hot?
// The firmware keeps track of this (vcgencmd get_throttled), but Raspberry Pi OS
// hardly shows it. A weak power supply is the most common cause of vague problems.
//
// Also: clock speed, fan speed and (Pi 5) power use and supply voltage. Another computer
// has only the clock and the fan: the warnings are about a Raspberry Pi.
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


    function bit(n) { return (flags >> n) & 1; }

    // Everything that is not right, worst first. level 2 = problem now, 1 = pay attention.
    readonly property var problems: {
        const p = [];
        if (!Computer.isPi) return p;
        const t = SystemInfo.temperature;
        if (bit(0))
            p.push({ group: "power", level: 2, title: I18n.tr("Too little power"),
                     advice: I18n.tr("The power supply is not giving enough power now, so the Pi may stall or damage files. Use the official Raspberry Pi power supply (27 W for the Pi 5, 15 W for the Pi 4) and a short cable.") });
        else if (bit(16))
            p.push({ group: "power", level: 1, title: I18n.tr("Briefly too little power"),
                     advice: I18n.tr("Since it started, the Pi had too little power for a moment. If that happens more often, use the official Raspberry Pi power supply or unplug heavy USB devices.") });

        if (t >= 80 || (bit(2) && !bit(0)))
            p.push({ group: "heat", level: 2, title: bit(2) ? I18n.tr("Too hot: the Pi slows down") : I18n.tr("Too hot"),
                     advice: I18n.tr("The Pi is %1 °C and works more slowly to cool down. Give it some air, or use a cooler or a case with a fan.").arg(t) });
        else if (t >= 70 || bit(3))
            p.push({ group: "heat", level: 1, title: I18n.tr("Warm"),
                     advice: I18n.tr("The Pi is %1 °C. Above 80 °C it starts working more slowly. A cooler or fan helps.").arg(t) });
        else if (bit(18) && !bit(16))
            p.push({ group: "heat", level: 1, title: I18n.tr("Slowed down by heat earlier"),
                     advice: I18n.tr("Since it started, the Pi was too hot for a while and worked more slowly. It is fine again now.") });

        if (usbLimited)
            p.push({ group: "usb", level: 1, title: I18n.tr("USB ports get less power"),
                     advice: I18n.tr("The power supply does not offer 5 A, so the USB ports give 0.6 A at most together. With the official 27 W Raspberry Pi power supply that is 1.6 A.") });

        return p.sort((a, b) => b.level - a.level);
    }
    readonly property int level: problems.length ? problems[0].level : 0
    readonly property string summary: level === 0 ? I18n.tr("All good") : problems[0].title

    // ---------- Reading the values ----------

    Process {
        id: reader
        command: ["sh", "-c",
            "echo T=$(vcgencmd get_throttled 2>/dev/null | cut -d= -f2);" +
            "echo C=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq 2>/dev/null);" +
            "for f in /sys/class/hwmon/hwmon*/fan1_input; do [ -r \"$f\" ] && echo F=$(cat \"$f\") && break; done;" +
            "vcgencmd pmic_read_adc 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }

    Process {
        id: usbCheck
        command: ["vcgencmd", "get_config", "usb_max_current_enable"]
        stdout: StdioCollector {
            onStreamFinished: root.usbLimited = Computer.pi5 && text.trim() === "usb_max_current_enable=0"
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
        root.fanRpm = Computer.fan ? fan : -1;
        // Power of the Pi itself (without USB devices): current × voltage of each rail.
        let w = 0, any = false;
        for (const k in amps) if (volts[k] !== undefined) { w += amps[k] * volts[k]; any = true; }
        root.watts = any && Computer.isPi ? w : -1;
        root.supplyVolts = volts["EXT5V"] ?? -1;
    }

    Timer {
        interval: 5000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: reader.running = true
    }
    readonly property bool pi5: Computer.pi5      // known a moment after the start
    onPi5Changed: if (pi5) usbCheck.running = true

    // ---------- Notifications ----------

    // Highest level we already warned about, per group, so we warn once and not every 5 seconds.
    property var warned: ({})
    onProblemsChanged: {
        const w = Object.assign({}, warned);
        for (const p of problems) {
            if ((w[p.group] ?? 0) >= p.level) continue;
            w[p.group] = p.level;
            Quickshell.execDetached(["notify-send", "-a", I18n.tr("Pi health"), "-i", "dialog-warning",
                                     "-u", p.level === 2 ? "critical" : "normal", p.title, p.advice]);
        }
        warned = w;
    }

    function format(n, digits) { return n.toFixed(digits).replace(".", Qt.locale().decimalPoint); }
}
