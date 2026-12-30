pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Several people on one Pi, each with their own desktop: whether this desktop is the one on the screen now,
// who else is still logged in, and the way to the login screen (docs/technical-design.md §3.2, Switch person).
// The shell and the lock screen (lock.qml, a program of its own) both use it. It only listens to the login
// system when more than one person can log in, so on most Pis it does nothing.
Singleton {
    id: root

    // ---- who can log in: people with an account of their own and a login shell ----
    property var names: ({})                // user name → name to show
    readonly property bool several: Object.keys(names).length > 1
    readonly property string me: Quickshell.env("USER") || ""
    // LightDM started this desktop, so it can also open its login screen next to it
    readonly property bool canSwitch: several && seatPath !== "" && sessionId !== ""
    readonly property string seatPath: Quickshell.env("XDG_SEAT_PATH") || ""
    readonly property string sessionId: Quickshell.env("XDG_SESSION_ID") || ""
    FileView {
        id: accounts
        path: Quickshell.env("LYCHEE_TEST") && Quickshell.env("LYCHEE_PASSWD") || "/etc/passwd"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const found = {};
            for (const line of text().split("\n")) {
                const f = line.split(":");
                if (f.length < 7 || Number(f[2]) < 1000 || Number(f[2]) >= 60000 || /\/(nologin|false)$/.test(f[6])) continue;
                found[f[0]] = f[4].split(",")[0].trim() || f[0];
            }
            root.names = found;
        }
    }

    // ---- is this desktop on the screen? ------------------------------------------
    // Told by logind. Someone else's desktop, the login screen or a text console: then it is not.
    property bool active: true
    // Whether sound belongs to this desktop. At the login screen nobody else is there yet: the music goes on, and
    // goes on too when the same person comes back. Only when someone else has logged in is it theirs, until this
    // desktop is on the screen again.
    property bool mine: true
    signal unlockAsked()        // LightDM: the password was right on the login screen (see lock.qml)
    onActiveChanged: { if (active) { mine = true; look(); } else holder.running = true; }
    onCanSwitchChanged: if (canSwitch) { look(); listener.running = true; }

    property string sessionPath: ""
    function hear(line) {
        if (line.startsWith("path ")) sessionPath = line.slice(5);
        else if (line.includes(" is owned by ")) { state.running = true; holder.running = true; }    // it listens now: how is it at this moment
        else if (line.includes("'ActiveSession': <")) { holder.running = false; holder.running = true; }     // of the seat
        else if (!line.startsWith(sessionPath + ": ")) return;               // the session of someone else
        else if (line.includes("login1.Session.Unlock ")) unlockAsked();
        else if (line.includes("PropertiesChanged") && /'Active': <(true|false)>/.test(line)) active = line.includes("'Active': <true>");
    }
    Process {
        id: listener
        command: ["sh", "-c", 'p=$(busctl call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager GetSession s "$0" | cut -d\'"\' -f2)\n' +
            'echo "path $p"; exec setpriv --pdeathsig TERM gdbus monitor --system --dest org.freedesktop.login1', root.sessionId]
        stdout: SplitParser { onRead: line => root.hear(line) }
        onExited: again.start()
    }
    Timer { id: again; interval: 3000; onTriggered: listener.running = root.canSwitch }
    Process {
        id: state
        command: ["busctl", "get-property", "org.freedesktop.login1", root.sessionPath, "org.freedesktop.login1.Session", "Active"]
        stdout: StdioCollector { onStreamFinished: if (/^b (true|false)/.test(text)) root.active = text.startsWith("b true") }
    }
    // Who is at the screen: a person, the login screen ("greeter"), or nobody for a moment
    Process {
        id: holder
        command: ["sh", "-c", 's=$(loginctl show-seat "$0" -p ActiveSession --value); [ -n "$s" ] && loginctl show-session "$s" -p Name -p Class', Quickshell.env("XDG_SEAT") || "seat0"]
        stdout: StdioCollector {
            onStreamFinished: {
                const who = (/^Name=(.+)$/m.exec(text) || ["", ""])[1];
                if (who !== "" && /^Class=user/m.test(text)) root.mine = who === root.me;
            }
        }
    }

    // ---- who else has a desktop open ---------------------------------------------
    // That only changes while someone else is at the screen, so look when this desktop comes back
    // (in a test LYCHEE_OTHERS="Bob" pretends)
    property var others: (Quickshell.env("LYCHEE_TEST") && Quickshell.env("LYCHEE_OTHERS") || "").split(",").filter(n => n !== "")
    readonly property string stillHere: others.length === 0 ? "" : I18n.tr("Still logged in: %1.").arg(others.join(", "))
    readonly property string whatCloses: others.length === 0 ? "" : I18n.tr("Programs that are open there will be closed.")
    function look() { if (canSwitch) sessions.running = true; }
    Process {
        id: sessions
        // One block of lines for each session. "closing": logged out, only a leftover helper still runs
        command: ["sh", "-c", 'loginctl show-session $(loginctl list-sessions --no-legend | awk "{ print \\$1 }") -p Name -p Seat -p Class -p State']
        stdout: StdioCollector {
            onStreamFinished: {
                const users = text.split("\n\n").filter(s => /^Seat=./m.test(s) && /^Class=user$/m.test(s) && !/^State=closing$/m.test(s))
                    .map(s => (/^Name=(.*)$/m.exec(s) || ["", ""])[1]).filter(n => n !== "" && n !== root.me);
                root.others = users.filter((u, i) => users.indexOf(u) === i).map(u => root.names[u] || u).sort();
            }
        }
    }

    // ---- to the login screen -----------------------------------------------------
    signal switchFailed()
    function toLogin() { if (canSwitch) opener.running = true; }
    Process {
        id: opener
        command: ["busctl", "call", "org.freedesktop.DisplayManager", root.seatPath, "org.freedesktop.DisplayManager.Seat", "SwitchToGreeter"]
        onExited: code => { if (code !== 0) root.switchFailed(); }
    }
}
