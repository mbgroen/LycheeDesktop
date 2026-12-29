pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What this computer has: GPIO pins, a touchpad, a fan… The shell asks it here and never
// looks at the model itself. apps/common/hardware.py finds it out, for the apps and the
// root helpers too, and explains every word. For tests: LYCHEE_COMPUTER=pi4.
Singleton {
    id: root

    // Until the answer is there (a moment after the start) it is a Raspberry Pi, so nothing
    // disappears from the Dock and comes back
    property var has: ({ name: "", kind: "pi", pi: "", generation: 0, pi5: false, gpio: true, bootloader: true,
                         nvmeBoot: false, backlight: true, touchpad: false, touchscreen: false, fan: false,
                         sensor: "/sys/class/thermal/thermal_zone0/temp" })

    readonly property string name: has.name
    readonly property bool isPi: has.kind === "pi"
    // The same, but only once the answer is there (one look at "has", so never half an answer)
    readonly property bool surelyPi: has.kind === "pi" && has.name !== ""
    readonly property bool pi5: has.pi5
    readonly property bool gpio: has.gpio
    readonly property bool bootloader: has.bootloader
    readonly property bool backlight: has.backlight
    readonly property bool touchpad: has.touchpad
    readonly property bool touchscreen: has.touchscreen === true
    readonly property bool fan: has.fan
    readonly property string sensor: has.sensor     // the file with the temperature; "" without one

    Process {
        id: reader
        command: ["python3", "-B", Theme.lycheeDir + "/apps/common/hardware.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.has = JSON.parse(text); }
                catch (e) { console.warn("hardware.py gave no answer"); }
            }
        }
    }
    function refresh() { if (!reader.running) reader.running = true; }
    Component.onCompleted: refresh()
    Connections {       // a touch screen that is plugged in: its touch comes a moment after the picture
        target: Quickshell
        function onScreensChanged() { later.restart(); }
    }
    Timer { id: later; interval: 3000; onTriggered: root.refresh() }
    // Something may have been plugged in, or a driver was late
    Connections {
        target: ShellState
        function onQuickOpenChanged() { if (ShellState.quickOpen) root.refresh(); }
    }
}
