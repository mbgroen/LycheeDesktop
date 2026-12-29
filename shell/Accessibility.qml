pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Accessibility (Settings → Accessibility): the choices are kept in
// ~/.config/lychee/accessibility.json, which Settings writes too:
//   { "highContrast", "screenReader", "keyboard", "keyboardTouch", "stickyKeys", "lessMotion": true or false,
//     "magnifier": "lens" or "screen" }
// The shell applies high contrast (Theme.qml, lychee-theme) and runs the screen
// reader (Orca) and the on-screen keyboard (wvkbd). Sticky keys and the magnifier
// are labwc's (lychee-labwc); slow keys are a system service (lychee-keys).
Singleton {
    id: root

    property bool highContrast: false
    property bool screenReader: false
    property bool keyboard: false
    property bool keyboardTouch: false    // on by itself when there is a touch screen
    readonly property bool keyboardOn: keyboard || (keyboardTouch && Computer.touchscreen)
    property bool lessMotion: false       // Theme.qml: movements take no time

    // For the two shortcuts:  qs -p <folder> ipc call accessibility toggle keyboard
    IpcHandler {
        target: "accessibility"
        function toggle(what: string): string {
            if (!["highContrast", "screenReader", "keyboard", "lessMotion"].includes(what)) return "Choose from: highContrast, screenReader, keyboard, lessMotion";
            // On for the touch screen: the shortcut only hides it, or shows it again
            if (what === "keyboard" && root.keyboardTouch && Computer.touchscreen) { root.toggleKeyboard(); return "keyboard: " + root.keyboardShown; }
            root.set(what, !root[what]);
            return what + ": " + root[what];
        }
        function status(): string {
            return "highContrast=" + root.highContrast + " screenReader=" + root.screenReader + (reader.running ? " (running)" : "")
                + " keyboard=" + root.keyboardOn + (keys.running ? " (running)" : "") + " lessMotion=" + root.lessMotion + " (" + Theme.fast + " ms)";
        }
    }

    // ---- the choices ---------------------------------------------------------
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.config/lychee/accessibility.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.read(text())
        onLoadFailed: root.read("")
    }
    function parse(text) {
        try { const c = JSON.parse(text); return c && typeof c === "object" ? c : {}; } catch (e) { return {}; }
    }
    function read(text) {
        const c = parse(text);
        highContrast = c.highContrast === true;
        screenReader = c.screenReader === true;
        keyboard = c.keyboard === true;
        keyboardTouch = c.keyboardTouch === true;
        lessMotion = c.lessMotion === true;
    }
    function set(what, on) {
        const c = parse(file.text());
        c[what] = on;
        root[what] = on;
        file.setText(JSON.stringify(c, null, 2));
    }

    // Settings installs what is missing; a shortcut can only say so
    function ifThere(command) { return ["sh", "-c", 'command -v "$0" >/dev/null || exit 127; exec "$0" "$@"'].concat(command); }
    function missing(what) {
        set(what, false);
        if (what === "keyboard") set("keyboardTouch", false);
        Quickshell.execDetached(["notify-send", "-a", I18n.tr("Accessibility"), I18n.tr("Not installed yet"),
                                 I18n.tr("Turn it on once in Settings → Accessibility, which installs it.")]);
    }

    // Other apps, and Chromium for web pages, listen to GNOME's setting
    onLessMotionChanged: Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "enable-animations", String(!lessMotion)])

    // ---- the screen reader -----------------------------------------------------
    // Apps only tell what is on the screen while the desktop says somebody listens
    onScreenReaderChanged: listen.running = true
    Process {
        id: listen
        command: ["sh", "-c", 'gsettings set org.gnome.desktop.interface toolkit-accessibility "$0"; '
            + 'gsettings set org.gnome.desktop.a11y.applications screen-reader-enabled "$0"; '
            + 'for p in IsEnabled ScreenReaderEnabled; do busctl --user set-property org.a11y.Bus /org/a11y/bus org.a11y.Status $p b "$0"; done', String(root.screenReader)]
    }
    Process {
        id: reader
        command: root.ifThere(["orca", "--replace"])
        running: root.screenReader && !readerPause.running
        onExited: code => {
            if (code === 127) root.missing("screenReader");
            else if (root.screenReader) readerPause.restart();   // stopped by itself: again, but not in a hurry
        }
    }
    Timer { id: readerPause; interval: 5000 }

    // ---- the on-screen keyboard --------------------------------------------------
    property bool keyboardShown: true     // the button in the top bar hides it for a moment
    onKeyboardOnChanged: keyboardShown = true
    function toggleKeyboard() {
        if (!keys.running) return;
        keyboardShown = !keyboardShown;
        keys.signal(keyboardShown ? 12 : 10);     // SIGUSR2 shows it, SIGUSR1 hides it
    }
    function hex(c) { return ("" + c).slice(-6); }
    readonly property var keyColours: ["--bg", hex(Theme.subtle), "--fg", hex(Theme.card), "--fg-sp", hex(Theme.hover),
        "--press", hex(Theme.accent), "--press-sp", hex(Theme.accent), "--text", hex(Theme.ink), "--text-sp", hex(Theme.ink)]
    Process {
        id: keys
        command: root.ifThere(["wvkbd-mobintl", "-L", "260", "-H", "300", "-R", "8", "--fn", "Inter " + Math.round(16 * Theme.textScale)].concat(root.keyColours))
        running: root.keyboardOn && !keysPause.running
        onCommandChanged: if (running) { root.keyboardShown = true; keysPause.restart(); }   // another theme: start again
        onExited: code => {
            if (code === 127) root.missing("keyboard");
            else if (root.keyboardOn) { root.keyboardShown = true; keysPause.restart(); }
        }
    }
    Timer { id: keysPause; interval: 1000 }
}
