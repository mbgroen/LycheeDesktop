pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// All colours of Lychee Desktop live here. A theme is just a set of colours,
// kept in one list that the apps read too (see builtIn).
//
// Every theme can be light or dark. The mode is "light", "dark" or "auto"
// (dark from 20:00 to 7:00), kept in ~/.config/lychee/mode. In dark mode the
// soft and dark accent colours turn around: the soft one becomes a deep tint
// (backgrounds), the dark one a light tint (text on that background), so
// "accentDark on accentSoft" reads well in both. lychee-theme works these
// tints out the same way for window frames and apps.
Singleton {
    id: root

    // The built-in themes: themes/themes.json, which the apps and the login screen read too
    property var builtIn: read(builtInFile.text(), {})
    FileView {
        id: builtInFile
        path: root.lycheeDir + "/themes/themes.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { const t = root.read(text(), {}); if (t["Lychee"]) root.builtIn = t; }
    }
    // Your own, added in Settings → Appearance from a theme file (docs/themes.md).
    // Settings checks a theme before it adds it (apps/common/themes.py).
    property var own: ({})
    property bool ownLoaded: false
    FileView {
        path: root.home + "/.config/lychee/themes.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.useOwn(root.read(text(), root.builtIn))
        onLoadFailed: root.useOwn({})
    }
    readonly property var themes: Object.assign({}, builtIn, own)
    readonly property var names: Object.keys(themes)

    // A list of themes as name: colours, without what is not a theme or in `taken`
    function read(text, taken) {
        const colour = /^#[0-9A-Fa-f]{6}$/, scene = ["sky1", "sky2", "sky3", "sun", "hill1", "hill2", "hill3"], found = {};
        try {
            for (const t of JSON.parse(text))
                if (t.name && !taken[t.name] && ["accent", "dark", "soft", ...scene].every(k => colour.test(t[k]))
                    && scene.every(k => colour.test(t.night[k]))) found[t.name] = t;
        } catch (e) { console.warn("theme: cannot read the list of themes: " + e); }
        return found;
    }
    function useOwn(found) {
        const before = JSON.stringify(own[name]), first = !ownLoaded;
        own = found;
        ownLoaded = true;
        if (names.includes(wanted)) name = wanted;       // the file with the name was read before this one
        else if (!names.includes(name)) name = "Lychee"; // the theme in use was removed
        if (first) firstApply();
        else if (JSON.stringify(own[name]) !== before) applyTimer.restart();   // other colours, same name
    }

    property string name: "Lychee"
    property string wanted: "Lychee"      // what ~/.config/lychee/theme says

    // ---- light, dark or automatic ----
    readonly property var modes: ["light", "dark", "auto"]
    property string mode: "light"
    property int hour: new Date().getHours()
    Timer { interval: 60000; running: root.mode === "auto"; repeat: true; triggeredOnStart: true; onTriggered: root.hour = new Date().getHours() }
    readonly property bool isDark: mode === "dark" || (mode === "auto" && (hour >= 20 || hour < 7))

    // The choices are remembered in ~/.config/lychee/theme and .../mode (written by
    // lychee-theme and Settings). Window frames and apps follow via lychee-theme.
    readonly property string home: Quickshell.env("HOME")
    readonly property string lycheeDir: Quickshell.env("LYCHEE_DIR") || "/usr/share/lychee"
    property bool loaded: false
    property bool modeLoaded: false
    FileView {
        path: root.home + "/.config/lychee/theme"
        watchChanges: true                 // Settings writes the theme here too
        onFileChanged: reload()
        // The first time: apply the saved theme. After that a new name applies itself (onNameChanged).
        onLoaded: { const first = !root.loaded; root.wanted = text().trim(); if (root.names.includes(root.wanted)) root.name = root.wanted; root.loaded = true; if (first) root.firstApply(); }
        onLoadFailed: { root.loaded = true; root.firstApply(); }
    }
    FileView {
        path: root.home + "/.config/lychee/mode"
        watchChanges: true                 // Settings writes the mode here
        onFileChanged: reload()
        onLoaded: { const first = !root.modeLoaded; const m = text().trim(); root.mode = root.modes.includes(m) ? m : "light"; root.modeLoaded = true; if (first) root.firstApply(); }
        onLoadFailed: { root.mode = "light"; root.modeLoaded = true; root.firstApply(); }
    }
    // Text size (Settings → Appearance): every font size of the shell is multiplied
    // by it; lychee-theme passes it on to GTK and Qt apps and the window titles.
    property real textScale: 1.0
    FileView {
        path: root.home + "/.config/lychee/text-size"
        watchChanges: true                 // Settings writes the text size here
        onFileChanged: reload()
        onLoaded: { const v = parseFloat(text()); root.textScale = (v >= 0.8 && v <= 1.6) ? v : 1.0; }
        onLoadFailed: root.textScale = 1.0
    }
    onTextScaleChanged: if (ready) applyTimer.restart()
    readonly property bool ready: loaded && modeLoaded && ownLoaded
    function firstApply() { if (ready) applyTimer.restart(); }
    onNameChanged: { wanted = name; if (ready) applyTimer.restart(); }
    // High contrast (Settings → Accessibility)
    readonly property bool contrast: Accessibility.highContrast
    onContrastChanged: if (ready) applyTimer.restart()
    onIsDarkChanged: if (ready) applyTimer.restart()
    // A theme and a mode chosen together give one run of lychee-theme, with both
    Timer { id: applyTimer; interval: 150; onTriggered: root.apply() }
    function apply() {
        const t = themes[name] ?? themes["Lychee"];   // not `current`: that may not be updated yet
        Quickshell.execDetached(["sh", lycheeDir + "/session/lychee-theme", name, t.accent, t.dark, t.soft, isDark ? "dark" : "light"]);
    }
    // Change the mode (the quick panel, Compass): saved, so Settings and the next start agree
    function setMode(m) {
        if (!modes.includes(m)) return;
        mode = m;
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$HOME/.config/lychee" && echo "$0" > "$HOME/.config/lychee/mode"', m]);
    }

    readonly property var current: themes[name] ?? themes["Lychee"]
    // The landscape: the day colours, or the night ones (a dark sky with stars and a moon)
    readonly property var landscape: isDark ? current.night : current

    // mix(a, b, p): colour a with p (0…1) of colour b. lychee-theme does the same.
    function mix(a, b, p) {
        const x = Qt.lighter(a, 1.0), y = Qt.lighter(b, 1.0);   // a colour object from a name
        return Qt.rgba(x.r * (1 - p) + y.r * p, x.g * (1 - p) + y.g * p, x.b * (1 - p) + y.b * p, 1);
    }

    // Colours that change with the theme
    readonly property color accent: current.accent
    readonly property color accentDark: isDark ? mix(current.accent, "#FFFFFF", contrast ? 0.75 : 0.55) : contrast ? mix(current.dark, "#000000", 0.35) : current.dark
    readonly property color accentSoft: isDark ? (contrast ? mix(current.accent, "#000000", 0.65) : mix(current.accent, "#1E2033", 0.70)) : current.soft
    readonly property color accentDeep: current.dark      // under white text (a button under the mouse), in both modes

    // Colours that change with light or dark (the same in every theme)
    readonly property color ink: contrast ? (isDark ? "#FFFFFF" : "#000000") : isDark ? "#E8E9F0" : "#1C2033"            // text
    readonly property color inkMuted: contrast ? (isDark ? "#E3E5EE" : "#2B2E3B") : isDark ? "#A6AABB" : "#5B6072"       // quieter text
    // Labels (the shelf, the top bar) are glass with ink text for now; still to
    // decide: glass, or the theme colour with white text (docs/technical-design.md).
    readonly property color labelInk: ink
    readonly property color faint: contrast ? (isDark ? "#C9CCDA" : "#454959") : isDark ? "#767B90" : "#A0A3B1"          // hints, disabled
    readonly property color card: contrast ? (isDark ? "#000000" : "#FFFFFF") : isDark ? "#2A2D44" : "#FFFFFF"           // a card on a panel
    readonly property color subtle: contrast ? (isDark ? "#14151F" : "#F1F1F5") : isDark ? "#30334B" : "#F3F4F8"         // fields, quiet blocks
    readonly property color hover: contrast ? (isDark ? "#2A2C3C" : "#DFE1E8") : isDark ? "#393C56" : "#ECEEF3"          // under the mouse
    readonly property color line: contrast ? (isDark ? "#8F94AC" : "#6A6E80") : isDark ? "#393C55" : "#E6E8EE"           // separators
    readonly property color track: contrast ? (isDark ? "#7C8196" : "#6A6E80") : isDark ? "#4A4E68" : "#D5D8E0"          // switches and sliders that are off
    readonly property color panel: contrast ? (isDark ? "#0B0C14" : "#FFFFFF") : isDark ? Qt.rgba(32 / 255, 34 / 255, 51 / 255, 0.97) : Qt.rgba(250 / 255, 250 / 255, 252 / 255, 0.97)
    readonly property color glass: contrast ? (isDark ? "#0B0C14" : "#FFFFFF") : isDark ? Qt.rgba(30 / 255, 32 / 255, 48 / 255, 0.84) : Qt.rgba(250 / 255, 250 / 255, 252 / 255, 0.86)
    readonly property color glassHover: contrast ? (isDark ? "#2A2C3C" : "#EDEEF3") : isDark ? Qt.rgba(44 / 255, 47 / 255, 68 / 255, 0.95) : Qt.rgba(1, 1, 1, 0.95)
    readonly property color glassBorder: contrast ? (isDark ? "#C9CCDA" : "#3A3D4B") : isDark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.7)
    readonly property color warnSoft: isDark ? "#4A3A1E" : "#FBF0DA"
    readonly property color dangerSoft: isDark ? "#4D2428" : "#FBE3E3"
    readonly property color leaf: "#4C8A5B"

    readonly property string font: "Inter"

    function next() {
        const i = names.indexOf(name);
        name = names[(i + 1) % names.length];
    }
}
