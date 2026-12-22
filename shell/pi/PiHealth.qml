import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Pi health: is the power supply good enough and is the Pi not too hot?
// The firmware keeps track of this (vcgencmd get_throttled), but Raspberry Pi OS
// hardly shows it. A weak power supply is the most common cause of vague problems.
//
// Everything here is about a Raspberry Pi, and comes with the package lychee-pi.
// Health.qml loads it, only on a Raspberry Pi, and the rest of the shell asks Health.
Scope {
    id: root

    // What the firmware reports. Bits 0–3 are "now", bits 16–19 "since boot".
    property int throttled: 0
    readonly property int flags: Health.simulated !== "" ? parseInt(Health.simulated) : throttled
    property real watts: -1          // -1 = unknown (only the Pi 5 can measure this)
    property real supplyVolts: -1    // -1 = unknown
    property bool usbLimited: false  // Pi 5: the power supply did not offer 5 A

    function bit(n) { return (flags >> n) & 1; }

    // Everything that is not right, worst first. level 2 = problem now, 1 = pay attention.
    readonly property var problems: {
        const p = [];
        const t = SystemInfo.temperature;
        if (bit(0))
            p.push({ group: "power", level: 2, title: I18n.tr("Too little power"),
                     advice: I18n.tr("The power supply is not giving enough power now, so the computer may stall or damage files. Use the official Raspberry Pi power supply (27 W for the Pi 5, 15 W for the Pi 4) and a short cable.") });
        else if (bit(16))
            p.push({ group: "power", level: 1, title: I18n.tr("Briefly too little power"),
                     advice: I18n.tr("Since it started, the computer had too little power for a moment. If that happens more often, use the official Raspberry Pi power supply or unplug heavy USB devices.") });

        if (t >= 80 || (bit(2) && !bit(0)))
            p.push({ group: "heat", level: 2, title: bit(2) ? I18n.tr("Too hot: the computer slows down") : I18n.tr("Too hot"),
                     advice: I18n.tr("The computer is %1 °C and works more slowly to cool down. Give it some air, or use a cooler or a case with a fan.").arg(t) });
        else if (t >= 70 || bit(3))
            p.push({ group: "heat", level: 1, title: I18n.tr("Warm"),
                     advice: I18n.tr("The computer is %1 °C. Above 80 °C it starts working more slowly. A cooler or fan helps.").arg(t) });
        else if (bit(18) && !bit(16))
            p.push({ group: "heat", level: 1, title: I18n.tr("Slowed down by heat earlier"),
                     advice: I18n.tr("Since it started, the computer was too hot for a while and worked more slowly. It is fine again now.") });

        if (usbLimited)
            p.push({ group: "usb", level: 1, title: I18n.tr("USB ports get less power"),
                     advice: I18n.tr("The power supply does not offer 5 A, so the USB ports give 0.6 A at most together. With the official 27 W Raspberry Pi power supply that is 1.6 A.") });

        return p.sort((a, b) => b.level - a.level);
    }

    Process {
        id: reader
        command: ["sh", "-c",
            "echo T=$(vcgencmd get_throttled 2>/dev/null | cut -d= -f2);" +
            "vcgencmd pmic_read_adc 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }

    Process {
        running: Computer.pi5
        command: ["vcgencmd", "get_config", "usb_max_current_enable"]
        stdout: StdioCollector {
            onStreamFinished: root.usbLimited = text.trim() === "usb_max_current_enable=0"
        }
    }

    function parse(text) {
        const amps = {}, volts = {};
        for (const line of text.split("\n")) {
            let m;
            if ((m = line.match(/^T=(0x[0-9a-fA-F]+)/))) root.throttled = parseInt(m[1]);
            else if ((m = line.match(/^\s*(\S+)_A current\(\d+\)=([\d.]+)A/))) amps[m[1]] = parseFloat(m[2]);
            else if ((m = line.match(/^\s*(\S+)_V volt\(\d+\)=([\d.]+)V/))) volts[m[1]] = parseFloat(m[2]);
        }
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
}
