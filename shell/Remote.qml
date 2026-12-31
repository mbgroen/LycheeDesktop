pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Op afstand: reach this Pi from another computer or phone.
// SSH and VNC are switched through a small root helper (lychee-access),
// Raspberry Pi Connect with its own command. Also the name, address and a QR code.
Singleton {
    id: root

    property bool ssh: false
    property bool vnc: false
    property bool connectInstalled: false
    property bool connect: false          // Raspberry Pi Connect is running
    property bool connectSignedIn: false
    property string networkName: ""       // pi5.lan or pi5.local: apps/common/netname.py
    property string ip: ""
    property string user: ""
    property var busy: ({})               // services being switched right now

    readonly property bool anyOn: ssh || vnc || connect
    readonly property string summary: {
        const on = [];
        if (ssh) on.push("SSH");
        if (vnc) on.push("VNC");
        if (connect) on.push("Connect");
        return on.length ? on.join(" · ") : I18n.tr("Off");
    }

    // What the QR code holds: the easiest way in from a phone or tablet.
    readonly property string qrText: !ip ? "" : vnc ? "vnc://" + ip : ssh ? "ssh://" + user + "@" + ip : ""
    readonly property string qrLabel: vnc ? I18n.tr("Scan for VNC") : ssh ? I18n.tr("Scan for SSH") : ""
    readonly property string qrFile: Quickshell.env("HOME") + "/.cache/lychee/remote-qr.svg"
    property int qrVersion: 0

    // Read how things are now
    Process {
        id: reader
        command: ["sh", "-c",
            "echo ssh=$(systemctl is-active ssh 2>/dev/null);" +
            "echo vnc=$(systemctl is-active wayvnc 2>/dev/null);" +
            "echo name=$(python3 -B \"$1\");" +
            "echo ip=$(hostname -I 2>/dev/null | cut -d' ' -f1);" +
            "echo user=$(id -un);" +
            "if command -v rpi-connect >/dev/null; then echo connect-installed=yes; rpi-connect status 2>&1; fi",
            "sh", Theme.lycheeDir + "/apps/common/netname.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = {};
                for (const line of text.split("\n")) {
                    const m = line.match(/^([\w-]+)=(.*)$/);
                    if (m) v[m[1]] = m[2].trim();
                }
                root.ssh = v["ssh"] === "active";
                root.vnc = v["vnc"] === "active";
                root.networkName = v["name"] ?? "";
                root.ip = v["ip"] ?? "";
                root.user = v["user"] ?? "";
                root.connectInstalled = v["connect-installed"] === "yes";
                root.connect = root.connectInstalled && text.indexOf("not running") < 0 && /Signed in:/i.test(text);
                root.connectSignedIn = /Signed in:\s*yes/i.test(text);
            }
        }
    }

    // Make the QR code (an SVG file) whenever what it holds changes.
    onQrTextChanged: if (qrText) { qr.command = ["qrencode", "-t", "SVG", "-m", "1", "-o", qrFile, qrText]; qr.running = true; }
    Process {
        id: qr
        onExited: (code) => { if (code === 0) root.qrVersion += 1; }
    }

    function refresh() { reader.running = true; }

    // Refresh now and then while its page is open.
    Timer {
        interval: 5000; repeat: true; triggeredOnStart: true
        running: ShellState.quickOpen && ["computer", "remote"].includes(ShellState.quickPage)
        onTriggered: root.refresh()
    }
    Component.onCompleted: refresh()

    // ---------- Switching ----------

    function setBusy(service, on) {
        const b = Object.assign({}, busy);
        if (on) b[service] = true; else delete b[service];
        busy = b;
    }

    function set(service, on) {
        if (busy[service]) return;
        setBusy(service, true);
        let cmd;
        if (service === "connect") cmd = ["rpi-connect", on ? "on" : "off"];
        else cmd = ["sudo", "-n", "/usr/libexec/lychee/lychee-access", service, on ? "on" : "off"];
        const p = switcher.createObject(root, { command: cmd, service: service });
        p.running = true;
    }

    Component {
        id: switcher
        Process {
            property string service
            stderr: StdioCollector { id: err }
            onExited: (code) => {
                root.setBusy(service, false);
                if (code !== 0)
                    Quickshell.execDetached(["notify-send", "-a", I18n.tr("Remote access"), "-i", "dialog-warning",
                        I18n.tr("That did not work"), (err.text || I18n.tr("Turning it on or off failed.")).trim()]);
                root.refresh();
                destroy();
            }
        }
    }

    // Sign in to Raspberry Pi Connect: it prints a web address, which we open in the browser.
    Process {
        id: signin
        command: ["rpi-connect", "signin"]
        stdout: SplitParser {
            onRead: line => {
                const m = line.match(/https:\/\/\S+/);
                if (m) Qt.openUrlExternally(m[0]);
            }
        }
        onExited: root.refresh()
    }
    function signIn() { if (!signin.running) signin.running = true; }
}
