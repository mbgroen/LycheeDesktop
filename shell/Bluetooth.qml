pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth as BT

// Bluetooth through BlueZ: on/off, the paired and nearby devices, pairing.
// Quickshell talks to BlueZ; for pairing that needs a code or a "yes" the
// shell runs a small agent (session/lychee-bluetooth-agent) and shows its
// questions in the quick panel.
Singleton {
    id: root

    readonly property var adapter: BT.Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: available && adapter.enabled
    readonly property bool blocked: available && adapter.state === BT.BluetoothAdapterState.Blocked
    readonly property bool busy: available && (adapter.state === BT.BluetoothAdapterState.Enabling
                                               || adapter.state === BT.BluetoothAdapterState.Disabling)
    readonly property var devices: available ? adapter.devices.values : []

    // Paired devices (connected ones first), then nearby ones that have a name.
    readonly property var paired: devices.filter(d => d.paired)
        .sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))
    readonly property var nearby: devices.filter(d => !d.paired && d.deviceName !== "")
        .sort((a, b) => a.name.localeCompare(b.name))
    readonly property var connected: paired.filter(d => d.connected)

    readonly property string summary: !enabled ? I18n.tr("Off")
        : connected.length === 1 ? connected[0].name
        : connected.length > 1 ? I18n.trn("1 device", "%1 devices", connected.length)
        : I18n.tr("On")

    // Look for nearby devices only while someone is looking at the list.
    property bool scanning: false
    readonly property bool discover: scanning && enabled
    onDiscoverChanged: if (available && adapter.discovering !== discover) adapter.discovering = discover

    function setEnabled(on) {
        if (!available) return;
        if (on && blocked) agentSend({ cmd: "unblock" });
        adapter.enabled = on;
    }

    // A kind of device, from the icon name BlueZ gives it.
    function kind(d) {
        const icon = d ? d.icon : "";
        if (icon.startsWith("input-keyboard")) return "keyboard";
        if (icon.startsWith("input-mouse") || icon.startsWith("input-tablet")) return "mouse";
        if (icon.startsWith("audio-head")) return "headphones";
        if (icon.startsWith("audio")) return "speaker";
        if (icon.startsWith("input-gaming")) return "gamepad";
        return "other";
    }

    function byPath(path) { return devices.find(d => d.dbusPath === path) ?? null; }

    // ---------- Pairing ----------

    // Devices we are pairing, by address: once paired they are trusted (so they
    // come back by themselves after a restart) and connected.
    property var wanted: ({})
    // A device we could not pair with, shown for a moment in the list.
    property string failed: ""

    function pair(d) {
        if (!d || d.pairing) return;
        failed = "";
        const w = Object.assign({}, wanted);
        w[d.address] = { started: Date.now(), seen: false };
        wanted = w;
        d.pair();
    }

    function cancel(d) {
        if (d && d.pairing) d.cancelPair();
        forgetWanted(d ? d.address : "");
    }

    function forgetWanted(address) {
        const w = Object.assign({}, wanted);
        delete w[address];
        wanted = w;
    }

    Timer {
        interval: 400; repeat: true
        running: Object.keys(root.wanted).length > 0
        onTriggered: {
            for (const address of Object.keys(root.wanted)) {
                const w = root.wanted[address];
                const d = root.devices.find(x => x.address === address);
                if (d && d.pairing) w.seen = true;
                if (d && d.paired) {
                    d.trusted = true;
                    d.connect();
                    root.forgetWanted(address);
                    if (root.request && root.request.device === d.dbusPath) root.request = null;
                } else if (!d || (!d.pairing && (w.seen || Date.now() - w.started > 5000)) || Date.now() - w.started > 90000) {
                    root.forgetWanted(address);
                    root.failed = address;
                    if (root.request && d && root.request.device === d.dbusPath) root.request = null;
                }
            }
        }
    }
    onFailedChanged: if (failed) failedTimer.restart()
    Timer { id: failedTimer; interval: 6000; onTriggered: root.failed = "" }

    // ---------- The agent ----------

    // What the agent asks right now, or null:
    // { type: "confirm" | "authorize" | "pin" | "passkey" | "display", id, device, passkey, name }
    property var request: null

    function answer(ok, value) {
        if (!request) return;
        if (request.type !== "display") agentSend({ id: request.id, ok: ok, value: value ?? "" });
        request = null;
    }

    function agentSend(msg) { if (agent.running) agent.write(JSON.stringify(msg) + "\n"); }

    Process {
        id: agent
        running: root.answers
        command: ["python3", Theme.lycheeDir + "/session/lychee-bluetooth-agent"]
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                let msg;
                try { msg = JSON.parse(line); } catch (e) { return; }
                if (msg.type === "cancel") root.request = null;
                else if (msg.type === "error") console.warn("bluetooth agent:", msg.text);
                else if (msg.type !== "ready") {
                    const d = root.byPath(msg.device);
                    msg.name = d ? d.name : I18n.tr("A device");
                    root.request = msg;
                    // Someone else started this (a phone, say): show the question.
                    if (!ShellState.quickOpen || ShellState.quickPage !== "bluetooth") {
                        ShellState.quickPage = "bluetooth";
                        ShellState.compassOpen = false;
                        ShellState.calendarOpen = false;
                        ShellState.quickOpen = true;
                    }
                }
            }
        }
        onExited: { root.request = null; restart.start(); }
    }
    Timer { id: restart; interval: 5000; onTriggered: agent.running = root.answers }
    // BlueZ asks one agent: that of who is at the screen
    readonly property bool answers: available && Seat.active
    onAnswersChanged: agent.running = answers
}
