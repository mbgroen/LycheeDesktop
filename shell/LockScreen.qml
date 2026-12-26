import QtQuick
import Quickshell
import Quickshell.Io

// Locking the screen, turning it off and locking when idle, and the power button.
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
//
// Only real screens are turned off, never the virtual one labwc makes when no
// monitor is connected (NOOP-1, seen over VNC). It has no panel to save, and
// wayvnc takes over the power of a screen while somebody is watching it, so
// wlopm could no longer turn it on again.
//
// The power button: labwc sends it here (qs ... ipc call power button); the
// shell keeps logind from switching the computer off by itself. Sleep and the
// lid are in Sleep.qml.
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
        // Never on the stick of the installer: nobody knows the password there
        if (keep.locked || Computer.stick) return;
        ShellState.compassOpen = false;
        ShellState.quickOpen = false;
        ShellState.calendarOpen = false;
        ShellState.powerOpen = false;
        keep.locked = true;
    }

    Connections {
        target: ShellState
        function onLockRequested() { root.lock(); }
        function onSleepRequested() { sleeper.sleep("menu"); }
    }

    IpcHandler {
        target: "lock"
        function lock(): void { root.lock(); }
        function isLocked(): bool { return keep.locked; }
        // the lock screen covers every screen (on the installer's stick it never will)
        function isCovered(): bool { return root.covered || Computer.stick; }
    }

    // ---- the power button ----------------------------------------------------
    // Settings → Power and lock: "ask", "shutdown", "sleep", "lock", "off" (the screen) or "nothing"
    property string powerButton: "ask"
    IpcHandler {
        target: "power"
        function button(): void { root.pressed(); }
        function choice(): string { return root.powerButton; }
        function sleep(): void { sleeper.sleep("key"); }
        // swayidle: long enough not used, used again, about to sleep, awake again
        function idle(): void { sleeper.idleLongEnough(); }
        function used(): void { sleeper.used(); }
        function sleeping(): void { root.lock(); sleeper.sleeping(); }
        function awake(): void { sleeper.awake(); }
        function status(): string { return sleeper.status; }
    }
    function pressed() {
        if (powerButton === "nothing" || sleeper.going) return;     // going to sleep, or this press woke it
        if (powerButton === "shutdown") Quickshell.execDetached(["systemctl", "poweroff"]);
        else if (powerButton === "sleep" && sleeper.can) sleeper.sleep("button");
        else if (keep.locked) screenOff.running = true;   // nothing can be asked on a locked screen
        else if (powerButton === "lock") lock();
        else if (powerButton === "off") screenOff.running = true;
        else if (ShellState.powerOpen) Quickshell.execDetached(["systemctl", "poweroff"]);   // pressed twice
        else ShellState.openPower();
    }
    // Turns off every screen but a virtual one (see the top)
    readonly property string screensOff: 'wlopm | while read -r name _; do case $name in NOOP-*|HEADLESS-*) ;; *) wlopm --off "$name" ;; esac; done'
    // Screen off until the mouse or a key is used; not when this press woke it
    Process {
        id: screenOff
        command: ["sh", "-c", '[ -e "$XDG_RUNTIME_DIR/lychee-blank" ] || exec swayidle -w timeout 1 "$1" resume "wlopm --on \'*\'; kill \\$PPID"', "sh", root.screensOff]
    }
    // A screen still off when the shell starts (it stopped while the screen was
    // off) goes on: the new swayidle never saw the idle, so it would not wake it
    Process {
        command: ["sh", "-c", 'wlopm --on \'*\'; rm -f "$XDG_RUNTIME_DIR/lychee-blank"']
        running: true
    }
    function turnOff() { screenOff.running = true; }
    function turnOn() {      // the lid opened, which does not count as using the mouse or a key
        screenOff.running = false;
        Quickshell.execDetached(["sh", "-c", "wlopm --on '*'; rm -f \"$XDG_RUNTIME_DIR/lychee-blank\""]);
    }
    // Without this logind switches the computer off at once when the button is pressed,
    // and lets it sleep when the lid closes, whatever Settings says
    Process {
        command: ["systemd-inhibit", "--what=handle-power-key:handle-suspend-key:handle-lid-switch", "--who=Lychee Desktop",
                  "--why=The power button and the lid do what Settings says", "cat"]
        stdinEnabled: true     // cat stops when the shell does, so nothing stays blocked after logging out
        running: !Quickshell.env("LYCHEE_TEST")
    }

    // ---- the lock screen --------------------------------------------------------
    // The colours of the theme, light or dark (at night the landscape of the night)
    readonly property var lockColors: Object.assign({}, Theme.current, Theme.isDark ? Theme.current.night : {}, {
        night: Theme.isDark, dark: "" + Theme.accentDark, soft: "" + Theme.accentSoft, deep: Theme.current.dark,
        subtle: "" + Theme.subtle, ink: "" + Theme.ink, muted: "" + Theme.inkMuted, faint: "" + Theme.faint, card: "" + Theme.card, field: "" + Theme.field, danger: "" + Theme.danger, still: Theme.still,
        high: Theme.contrast, border: "" + Theme.line, hover: "" + Theme.hover, textScale: Theme.textScale,
        textSmall: Theme.textSmall, textBody: Theme.textBody, textLarge: Theme.textLarge, textTitle: Theme.textTitle, textDisplay: Theme.textDisplay,
        heightControl: Theme.heightControl, heightField: Theme.heightField, radiusControl: Theme.radiusControl, radiusCard: Theme.radiusCard, radiusPanel: Theme.radiusPanel
    })
    property bool unlocked: false   // the lock screen said the password was right
    property bool covered: false    // the lock screen said it shows on every screen
    function hear(line) {
        if (line.includes("lychee-lock: unlocked")) { unlocked = true; covered = false; }
        else if (line.includes("lychee-lock: shown")) covered = true;
    }
    Binding { target: Notifs; property: "locked"; value: keep.locked }
    Process {
        id: locker
        running: keep.locked
        // Drawn in software, in the colours of the theme
        command: ["env", "QT_QUICK_BACKEND=software", "LYCHEE_LOCK_COLORS=" + JSON.stringify(root.lockColors),
                  "LYCHEE_LOCK_NOTES=" + Notifs.lockNotesPath, "LYCHEE_LOCK_READER=" + (Accessibility.screenReader ? 1 : 0), "LYCHEE_LOCK_KEYS=" + (Accessibility.keyboard ? 1 : 0),
                  "qs", "-p", Quickshell.shellDir + "/lock.qml"]
        onStarted: { root.unlocked = false; root.covered = false; }
        stdout: SplitParser { onRead: line => root.hear(line) }
        stderr: SplitParser { onRead: line => root.hear(line) }
        onExited: code => {
            root.covered = false;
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
    // Choices from Settings → Power and lock: { "blank": minutes (0 = never),
    // "lock": minutes (0 = when the screen turns off, -1 = never),
    // "lockAtStart": ask for the password after logging in automatically,
    // "grace": seconds between the screen turning off and locking (with "lock": 0),
    // "powerButton": see above,
    // "sleep": minutes before the computer sleeps (0 = never),
    // "lid" and "lidExternal": what closing the lid does (see Sleep.qml) }
    property int blankMinutes: 10
    property int lockMinutes: 0
    property bool lockAtStart: false
    property int graceSeconds: 0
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
            root.graceSeconds = typeof c.grace === "number" && c.grace >= 0 ? c.grace : 0;
            root.powerButton = ["ask", "shutdown", "sleep", "lock", "off", "nothing"].includes(c.powerButton) ? c.powerButton : "ask";
            sleeper.sleepMinutes = typeof c.sleep === "number" && c.sleep >= 0 ? c.sleep : 0;
            sleeper.lidChoice = ["sleep", "lock", "nothing"].includes(c.lid) ? c.lid : "sleep";
            sleeper.lidExternal = c.lidExternal === "same" ? "same" : "screen";
            root.choicesRead = true;
        }
        onLoadFailed: {   // not there: the defaults
            root.blankMinutes = 10;
            root.lockMinutes = 0;
            root.lockAtStart = false;
            root.graceSeconds = 0;
            root.powerButton = "ask";
            sleeper.sleepMinutes = 0;
            sleeper.lidChoice = "sleep";
            sleeper.lidExternal = "screen";
            root.choicesRead = true;
        }
    }

    Sleep { id: sleeper; lock: root; unit: root.unit }

    // The idle times in seconds; in the test window LYCHEE_LOCK_SECONDS=1 makes
    // them seconds instead of minutes, for testing.
    readonly property int unit: Quickshell.env("LYCHEE_TEST") && Quickshell.env("LYCHEE_LOCK_SECONDS") ? 1 : 60
    // In seconds (in a test the minutes become seconds, the grace stays)
    readonly property int lockAfter: lockMinutes === -1 ? 0
        : lockMinutes > 0 ? lockMinutes * unit
        : blankMinutes > 0 ? blankMinutes * unit + graceSeconds : 0
    readonly property string ipc: "qs -p '" + Quickshell.shellDir + "' ipc call "
    readonly property string lockCommand: ipc + "lock lock"
    readonly property var idleCommand: {
        const c = ["swayidle", "-w"];
        // Locking comes first, so the screen is locked before it turns off
        if (lockAfter > 0) c.push("timeout", String(lockAfter), lockCommand);
        if (blankMinutes > 0) c.push("timeout", String(blankMinutes * unit),
            screensOff + "; touch \"$XDG_RUNTIME_DIR/lychee-blank\"",
            "resume", "wlopm --on '*'; sleep 1; rm -f \"$XDG_RUNTIME_DIR/lychee-blank\"");
        if (sleeper.can && sleeper.sleepMinutes > 0)
            c.push("timeout", String(sleeper.sleepMinutes * unit), ipc + "power idle", "resume", ipc + "power used");
        // Before the computer sleeps, whoever asked for it: logind waits (five seconds at
        // most) until the lock screen shows. After waking the screens are on.
        c.push("before-sleep", ipc + "power sleeping; i=0; until [ \"$(" + ipc + "lock isCovered)\" = true ] || [ $i -ge 45 ]; do sleep 0.1; i=$((i+1)); done",
               "after-resume", "wlopm --on '*'; rm -f \"$XDG_RUNTIME_DIR/lychee-blank\"; " + ipc + "power awake");
        // When the system asks (loginctl lock-session)
        c.push("lock", lockCommand);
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
