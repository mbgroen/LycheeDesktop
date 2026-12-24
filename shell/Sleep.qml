import QtQuick
import Quickshell
import Quickshell.Io

// Sleep, and what closing the lid does. A part of LockScreen.qml, which reads the
// choices of Settings → Power and lock and knows whether the lock screen shows.
//
// Every way to sleep (Compass, quick panel, power button, sleep key, idle time, lid)
// comes to sleep(): it locks, waits until the lock screen really covers every screen
// (lock.qml says so) and only then asks logind to sleep. So the desktop is never what
// you see first after waking. When something else asks (systemctl suspend), swayidle
// holds logind back until the lock screen shows (LockScreen.qml, before-sleep).
//
// The lid: logind normally handles it, but our own systemd-inhibit (LockScreen.qml)
// stops that while Lychee runs. UPower tells when the lid moves; logind how it is now.
//
// Testing:  qs -p <folder> ipc call power sleep     (or status)
Scope {
    id: root

    required property var lock          // LockScreen.qml: lock(), covered, turnOff(), turnOn()
    // From Settings: "sleep", "lock" or "nothing"; with another screen "screen" (go on
    // there) or "same" (as without another screen)
    property string lidChoice: "sleep"
    property string lidExternal: "screen"
    property int unit: 60               // seconds in a minute; 1 in a test

    readonly property bool can: Computer.canSleep
    // On the stick of the installer nothing can be locked, and the installation must go on
    readonly property string lidDoes: Computer.stick ? "nothing" : lidChoice === "sleep" && !can ? "lock" : lidChoice

    // ---- going to sleep ----------------------------------------------------------
    property bool going: false          // from the request until just after waking
    property bool waiting: false        // for the lock screen
    property string why: ""

    function sleep(reason) {
        if (!can || going) return;
        why = reason;
        going = true;
        waiting = true;
        lock.lock();
        tooLong.restart();
        whenCovered();
    }
    function whenCovered() {
        if (!waiting || !lock.covered) return;
        waiting = false;
        tooLong.stop();
        suspend.running = true;
    }
    Connections {
        target: root.lock
        function onCoveredChanged() { root.whenCovered(); }
    }
    function stop() { going = false; waiting = false; tooLong.stop(); settle.stop(); }
    // Never asleep with the desktop in sight: without a lock screen it stays awake
    Timer {
        id: tooLong
        interval: 15000
        onTriggered: { console.warn("sleep: the lock screen did not come, so the computer stays awake"); root.stop(); root.lidStill(); }
    }
    Process {
        id: suspend
        command: ["systemctl", "suspend"]
        onExited: code => {
            if (code === 0) { settle.interval = 20000; settle.restart(); }
            else { console.warn("sleep: systemctl suspend failed (" + code + ")"); root.stop(); root.lidStill(); }
        }
    }
    // The press that wakes the computer does not count as a press of the power button.
    // These timers stand still while it sleeps.
    Timer { id: settle; onTriggered: root.stop() }

    // swayidle tells these two, also when something else let the computer sleep
    function sleeping() { going = true; settle.interval = 20000; settle.restart(); }
    function awake() {
        settle.interval = 3000;
        settle.restart();
        if (idle) { again.interval = Math.max(1, sleepMinutes) * unit * 1000; again.restart(); }
        if (Computer.lid) lidNow.running = true;
        lidStill();
    }

    // ---- after the idle time -----------------------------------------------------
    property int sleepMinutes: 0        // 0 = never
    property bool idle: false
    function idleLongEnough() { idle = true; playing.running = true; }
    function used() { idle = false; again.stop(); }
    // Not while music or a film plays: look again every minute
    Process {
        id: playing
        command: ["sh", "-c", "LC_ALL=C pactl list sink-inputs 2>/dev/null | grep -q 'Corked: no'"]
        onExited: code => {
            if (!root.idle) return;
            if (code === 0) { again.interval = root.unit * 1000; again.restart(); }
            else root.sleep("idle");
        }
    }
    Timer { id: again; onTriggered: if (root.idle) playing.running = true }

    // ---- the lid -----------------------------------------------------------------
    property bool closed: false
    property bool lidKnown: false       // the first answer is how the lid is, not a movement
    function lidIs(shut) {
        const moved = lidKnown && shut !== closed;
        lidKnown = true;
        closed = shut;
        if (!shut) {
            stillClosed.stop();
            undocked.stop();
            if (waiting && why === "lid") stop();      // opened again before it slept
            if (moved) lock.turnOn();
        }
        arrange();
        if (moved && shut && !goesOn) act();
    }
    function act() {
        if (lidDoes === "sleep") sleep("lid");
        else if (lidDoes === "lock") { lock.lock(); lock.turnOff(); }
    }

    // Another screen than the one in the lid. Virtual ones (NOOP, HEADLESS) do not
    // count, nor the one without a name that Qt makes up when there is no screen at all
    readonly property string testOwn: Quickshell.env("LYCHEE_TEST") ? (Quickshell.env("LYCHEE_LID_SCREEN") || "") : ""
    function isOwn(name) { return testOwn ? name === testOwn : /^(eDP|LVDS|DSI)-/.test(name); }
    readonly property bool external: Quickshell.screens.some(s => s.name !== "" && !isOwn(s.name) && (testOwn || !/^(NOOP|HEADLESS)-/.test(s.name)))
    readonly property bool ownOn: Quickshell.screens.some(s => isOwn(s.name))
    readonly property bool goesOn: external && lidExternal === "screen"    // closed, it goes on with the other screen

    // With the lid closed the other screen is the only one, so no window is out of sight
    function arrange() {
        const helper = Theme.lycheeDir + "/session/lychee-lid-screen";
        if (closed && goesOn) { if (ownOn) Quickshell.execDetached(["python3", "-B", helper, "off"]); }
        else Quickshell.execDetached(["python3", "-B", helper, "on"]);      // does nothing when it was not off
    }
    Timer { id: arrangeSoon; interval: 1500; onTriggered: root.arrange() }
    onOwnOnChanged: if (closed) arrangeSoon.restart()
    // The other screen was unplugged with the lid closed. Not at once: a screen can be
    // away for a moment, and after waking it takes a while to come back
    onGoesOnChanged: {
        if (!closed) return;
        if (goesOn) { undocked.stop(); arrangeSoon.restart(); }
        else { arrange(); undocked.restart(); }
    }
    Timer { id: undocked; interval: root.unit === 1 ? 3000 : 10000; onTriggered: if (root.closed && !root.external) root.act() }

    // Awake while the lid is closed (something else woke it, or it could not sleep):
    // a computer in a bag must not stay on
    function lidStill() { if (closed && lidDoes === "sleep") stillClosed.restart(); }
    Timer {
        id: stillClosed
        interval: root.unit === 1 ? 6000 : 30000
        onTriggered: if (root.closed && !root.external && root.lidDoes === "sleep") { if (root.going) restart(); else root.sleep("lid"); }
    }

    Process {
        id: lidNow
        command: ["busctl", "get-property", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "LidClosed"]
        running: Computer.lid
        stdout: SplitParser { onRead: line => { if (/^b (true|false)$/.test(line)) root.lidIs(line === "b true"); } }
    }
    Process {
        id: lidMoves
        // cat stops when the shell does, and then gdbus too
        command: ["sh", "-c", "gdbus monitor --system --dest org.freedesktop.UPower --object-path /org/freedesktop/UPower & "
                  + "trap 'kill $!' EXIT; trap exit TERM INT; cat > /dev/null"]
        stdinEnabled: true
        running: Computer.lid
        stdout: SplitParser {
            onRead: line => {
                const m = line.match(/'LidIsClosed': <(true|false)>/);
                if (m) root.lidIs(m[1] === "true");
            }
        }
        onExited: if (Computer.lid) watchAgain.start()
    }
    Timer { id: watchAgain; interval: 5000; onTriggered: if (Computer.lid) { lidMoves.running = true; lidNow.running = true; } }

    readonly property string status: "can=" + can + " going=" + going + " idle=" + idle + " lid=" + (!lidKnown ? "unknown" : closed ? "closed" : "open")
        + " external=" + external + " screens=" + Quickshell.screens.map(s => s.name).join("+") + " does=" + lidDoes
}
