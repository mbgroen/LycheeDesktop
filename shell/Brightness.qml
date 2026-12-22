pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The brightness of a screen with a backlight the Pi controls, such as the
// official Raspberry Pi touch displays (/sys/class/backlight). HDMI screens
// have none: then there is no slider.
//
// Writing needs no root: the udev rule of brightness-udev (a package of
// Raspberry Pi OS) lets the video group write the brightness, and the user
// of the Pi is in that group.
//
// For testing without such a screen: LYCHEE_BACKLIGHT_DIR=<folder with
// <name>/brightness and <name>/max_brightness>.
Singleton {
    id: root

    readonly property string dir: Quickshell.env("LYCHEE_BACKLIGHT_DIR") || "/sys/class/backlight"

    property string device: ""     // folder of the backlight, "" when there is none
    property int maximum: 0
    property real value: 0         // 0 to 1
    readonly property bool available: (Computer.backlight || Quickshell.env("LYCHEE_BACKLIGHT_DIR")) && device !== "" && maximum > 0

    // Find the first backlight we may write to, and read how bright it is.
    Process {
        id: reader
        command: ["sh", "-c",
            'for d in "$1"/*/; do d=${d%/}; [ -r "$d/max_brightness" ] && [ -w "$d/brightness" ] || continue; ' +
            'echo "$d $(cat "$d/max_brightness") $(cat "$d/brightness")"; exit; done', "sh", root.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.trim().match(/^(.*) (\d+) (\d+)$/);
                if (!m || writer.running || pending.running) {
                    if (!m) { root.device = ""; root.maximum = 0; }
                    return;
                }
                root.device = m[1];
                root.maximum = parseInt(m[2]);
                root.value = root.maximum > 0 ? parseInt(m[3]) / root.maximum : 0;
            }
        }
    }
    function refresh() { if (!reader.running) reader.running = true; }
    Component.onCompleted: refresh()
    Connections {
        target: ShellState
        function onQuickOpenChanged() { if (ShellState.quickOpen) root.refresh(); }
    }

    // Never quite 0: on many screens that turns the backlight off.
    function set(v) {
        if (!available) return;
        value = Math.max(0.02, Math.min(1, v));
        pending.restart();
    }

    // While the slider moves, write at most every 60 ms.
    Timer { id: pending; interval: 60; onTriggered: root.write() }
    function write() {
        if (writer.running) { pending.restart(); return; }
        const level = Math.max(1, Math.round(value * maximum));
        writer.command = ["sh", "-c", 'printf "%s" "$1" > "$2"', "sh", String(level), device + "/brightness"];
        writer.running = true;
    }
    Process {
        id: writer
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("brightness:", text.trim()) }
    }
}
