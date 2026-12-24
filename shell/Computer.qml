pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What this computer has: GPIO pins, a battery, a lid… The shell asks it here and never
// looks at the model itself. apps/common/hardware.py finds it out, for the apps and the
// root helpers too, and explains every word. For tests: LYCHEE_COMPUTER=laptop.
Singleton {
    id: root

    // Until the answer is there (a moment after the start) it is a Raspberry Pi, so nothing
    // disappears from the Dock and comes back
    property var has: ({ name: "", kind: "pi", pi: "", generation: 0, pi5: false, gpio: true, bootloader: true,
                         nvmeBoot: false, battery: false, lid: false, backlight: true, touchpad: false, fan: false, sleep: false,
                         sensor: "/sys/class/thermal/thermal_zone0/temp", stick: false })

    readonly property string name: has.name
    readonly property bool isPi: has.kind === "pi"
    // The same, but only once the answer is there (one look at "has", so never half an answer)
    readonly property bool surelyPi: has.kind === "pi" && has.name !== ""
    readonly property bool pi5: has.pi5
    readonly property bool gpio: has.gpio
    readonly property bool bootloader: has.bootloader
    readonly property bool battery: has.battery
    readonly property bool lid: has.lid
    readonly property bool backlight: has.backlight
    readonly property bool touchpad: has.touchpad
    readonly property bool fan: has.fan
    readonly property bool canSleep: has.sleep === true && !has.stick     // the stick cannot be locked
    readonly property bool stick: has.stick         // runs from the USB stick or DVD of the installer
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
    // Something may have been plugged in, or a driver was late
    Connections {
        target: ShellState
        function onQuickOpenChanged() { if (ShellState.quickOpen) root.refresh(); }
    }
}
