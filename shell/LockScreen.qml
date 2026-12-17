import QtQuick
import Quickshell
import Quickshell.Io

// Locking the screen, and turning it off and locking when idle.
//
// The lock screen itself is lock.qml, a small program of its own (see there
// why). This starts it, starts it again if it ever stops without the right
// password, and keeps the screens locked when the shell reloads.
//
// Locking:   qs -p <folder> ipc call lock lock     (Compass, quick panel, Super+L,
//            idle and before suspend all come here)
// There is deliberately no IPC call to unlock: only the password does that.
//
// Turning the screen off and locking when idle is done by swayidle, started
// here with the choices from Settings (~/.config/lychee/lock.json).
Scope {
    id: root

    // Kept when the shell reloads (for example after an update of Lychee), so
    // a reload never unlocks the screen and the start check runs only once.
    PersistentProperties {
        id: keep
        reloadableId: "lychee-lock"
        property bool locked: false
        property bool startChecked: false
    }

    function lock() {
        if (keep.locked) return;
        ShellState.compassOpen = false;
        ShellState.quickOpen = false;
        ShellState.calendarOpen = false;
        keep.locked = true;
    }

    Connections {
        target: ShellState
        function onLockRequested() { root.lock(); }
    }

    IpcHandler {
        target: "lock"
        function lock(): void { root.lock(); }
        function isLocked(): bool { return keep.locked; }
    }

    // ---- the lock screen --------------------------------------------------------
    // The colours of the theme, light or dark (at night the landscape of the night)
    readonly property var lockColors: Object.assign({}, Theme.current, Theme.isDark ? Theme.current.night : {}, {
        night: Theme.isDark, dark: "" + Theme.accentDark, soft: "" + Theme.accentSoft, deep: Theme.current.dark,
        ink: "" + Theme.ink, muted: "" + Theme.inkMuted, faint: "" + Theme.faint, card: "" + Theme.card, field: "" + Theme.hover
    })
    property bool unlocked: false   // the lock screen said the password was right
    Process {
        id: locker
        running: keep.locked
        // Drawn in software, in the colours of the theme
        command: ["env", "QT_QUICK_BACKEND=software", "LYCHEE_LOCK_COLORS=" + JSON.stringify(root.lockColors),
                  "qs", "-p", Quickshell.shellDir + "/lock.qml"]
        onStarted: root.unlocked = false
        stdout: SplitParser { onRead: line => { if (line.includes("lychee-lock: unlocked")) root.unlocked = true; } }
        stderr: SplitParser { onRead: line => { if (line.includes("lychee-lock: unlocked")) root.unlocked = true; } }
        onExited: code => {
            if (root.unlocked) keep.locked = false;
            else if (keep.locked) {   // stopped without the password: the screens stay locked; start it again
                console.warn("lock: the lock screen stopped (" + code + "), starting it again");
                again.start();
            }
        }
    }
    Timer {
        id: again
        interval: 1000
        onTriggered: if (keep.locked && !locker.running) locker.running = true
    }

    // ---- turning the screen off and locking when idle -------------------------
    // Choices from Settings → Screens: { "blank": minutes (0 = never),
    // "lock": minutes (0 = when the screen turns off, -1 = never),
    // "lockAtStart": ask for the password after logging in automatically }
    property int blankMinutes: 10
    property int lockMinutes: 0
    property bool lockAtStart: false
    property bool choicesRead: false
    FileView {
        path: Quickshell.env("HOME") + "/.config/lychee/lock.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            let c = {};
            try { c = JSON.parse(text()); } catch (e) { console.warn("lock: lock.json", e); }
            root.blankMinutes = typeof c.blank === "number" && c.blank >= 0 ? c.blank : 10;
            root.lockMinutes = typeof c.lock === "number" && c.lock >= -1 ? c.lock : 0;
            root.lockAtStart = c.lockAtStart === true;
            root.choicesRead = true;
        }
        onLoadFailed: {   // not there: the defaults
            root.blankMinutes = 10;
            root.lockMinutes = 0;
            root.lockAtStart = false;
            root.choicesRead = true;
        }
    }

    // The idle times in seconds; in the test window LYCHEE_LOCK_SECONDS=1 makes
    // them seconds instead of minutes, for testing.
    readonly property int unit: Quickshell.env("LYCHEE_TEST") && Quickshell.env("LYCHEE_LOCK_SECONDS") ? 1 : 60
    readonly property int lockAfter: lockMinutes === -1 ? 0 : lockMinutes === 0 ? blankMinutes : lockMinutes
    readonly property string lockCommand: "qs -p '" + Quickshell.shellDir + "' ipc call lock lock"
    readonly property var idleCommand: {
        const c = ["swayidle", "-w"];
        // Locking comes first, so the screen is locked before it turns off
        if (lockAfter > 0) c.push("timeout", String(lockAfter * unit), lockCommand);
        if (blankMinutes > 0) c.push("timeout", String(blankMinutes * unit), "wlopm --off '*'", "resume", "wlopm --on '*'");
        // Before the Pi goes to sleep, and when the system asks (loginctl lock-session)
        c.push("before-sleep", lockCommand + "; sleep 1", "lock", lockCommand);
        return c;
    }
    Process {
        id: idle
        command: root.idleCommand
        running: root.choicesRead
        onCommandChanged: if (running) { running = false; Qt.callLater(() => { idle.running = root.choicesRead; }); }
        onExited: code => { if (code !== 0) console.warn("lock: swayidle stopped (" + code + ")"); }
    }

    // ---- asking for the password after logging in automatically ---------------
    // Only once per login: not again when the shell reloads.
    Process {
        id: autologin
        command: ["sh", "-c", 'grep -qsE "^[[:space:]]*autologin-user[[:space:]]*=[[:space:]]*$USER[[:space:]]*$" /etc/lightdm/lightdm.conf']
        onExited: code => { if (code === 0) root.lock(); }
    }
    onChoicesReadChanged: {
        if (!choicesRead || keep.startChecked) return;
        keep.startChecked = true;
        if (lockAtStart) autologin.running = true;
    }
}
