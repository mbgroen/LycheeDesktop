pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Date and time settings for the calendar under the clock: whether the time
// comes from the internet, the time zone, and setting the time by hand.
// Reading uses timedatectl; changing goes through the small root helper
// lychee-time (see session/).
Singleton {
    id: root

    property bool automatic: true      // time from the internet (NTP)
    property bool synced: false        // the clock is in step with the internet
    property string zone: ""           // e.g. Europe/Amsterdam
    property string offset: ""         // e.g. CET, +01:00
    property var zones: []             // every time zone, for the list
    property bool busy: false

    Process {
        id: reader
        command: ["sh", "-c", "timedatectl show -p NTP -p NTPSynchronized -p Timezone; echo Offset=$(date +'%Z, %:z')"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = {};
                for (const line of text.split("\n")) {
                    const i = line.indexOf("=");
                    if (i > 0) v[line.slice(0, i)] = line.slice(i + 1).trim();
                }
                root.automatic = v["NTP"] === "yes";
                root.synced = v["NTPSynchronized"] === "yes";
                root.zone = v["Timezone"] ?? "";
                root.offset = v["Offset"] ?? "";
            }
        }
    }
    function refresh() { reader.running = true; }

    Process {
        id: zoneList
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector { onStreamFinished: root.zones = text.split("\n").filter(z => z.length > 0) }
    }
    function loadZones() { if (zones.length === 0 && !zoneList.running) zoneList.running = true; }

    Timer {
        interval: 5000; repeat: true; triggeredOnStart: true
        running: ShellState.calendarOpen
        onTriggered: root.refresh()
    }

    // ---------- Changing ----------

    function run(args, onDone) {
        if (busy) return;
        busy = true;
        const p = runner.createObject(root, { command: ["sudo", "-n", "/usr/libexec/lychee/lychee-time"].concat(args), done: onDone ?? null });
        p.running = true;
    }
    function setAutomatic(on) { automatic = on; run(["automatic", on ? "on" : "off"]); }
    function setZone(z) { run(["zone", z]); }
    // date as "JJJJ-MM-DD", time as "UU:MM"
    function setTime(date, time) { run(["set", date, time]); }

    Component {
        id: runner
        Process {
            property var done: null
            stderr: StdioCollector { id: err }
            onExited: (code) => {
                root.busy = false;
                if (code !== 0)
                    Quickshell.execDetached(["notify-send", "-a", I18n.tr("Date and time"), "-i", "dialog-warning",
                        I18n.tr("That did not work"), (err.text || I18n.tr("Setting the time failed.")).trim()]);
                root.refresh();
                if (done) done(code === 0);
                destroy();
            }
        }
    }

    // ---------- Calendar arithmetic ----------

    // ISO week number (week 1 holds the first Thursday of the year)
    function weekNumber(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        const day = (t.getUTCDay() + 6) % 7;          // monday = 0
        t.setUTCDate(t.getUTCDate() - day + 3);       // the thursday of this week
        const yearStart = Date.UTC(t.getUTCFullYear(), 0, 1);
        return Math.ceil(((t - yearStart) / 86400000 + 1) / 7);
    }

    // 6 weeks × 7 days for a month, each week starting on firstDay (0 = Sunday).
    // A week has the number of its Thursday: right also when it starts on Sunday or Saturday.
    function monthGrid(year, month, firstDay) {
        const first = new Date(year, month, 1);
        const start = new Date(year, month, 1 - ((first.getDay() - firstDay + 7) % 7));
        const weeks = [];
        for (let w = 0; w < 6; w++) {
            const days = [];
            for (let i = 0; i < 7; i++) {
                const d = new Date(start.getFullYear(), start.getMonth(), start.getDate() + w * 7 + i);
                days.push(d);
            }
            weeks.push({ week: weekNumber(days.find(d => d.getDay() === 4)), days: days });
        }
        return weeks;
    }
}
