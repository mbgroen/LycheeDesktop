pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// All colours of Lychee Desktop live here. A theme is just a set of colours,
// so adding a new one (e.g. "Orange") means adding one entry below.
//
// Every theme can be light or dark. The mode is "light", "dark" or "auto"
// (dark from 20:00 to 7:00), kept in ~/.config/lychee/mode. In dark mode the
// soft and dark accent colours turn around: the soft one becomes a deep tint
// (backgrounds), the dark one a light tint (text on that background), so
// "accentDark on accentSoft" reads well in both. lychee-theme works these
// tints out the same way for window frames and apps.
Singleton {
    id: root

    readonly property var themes: ({
        "Lychee": {
            accent: "#B8304F", dark: "#8E1F3B", soft: "#FBE4EA",
            sky1: "#FBEDE8", sky2: "#F2D4DA", sky3: "#DCC6D8", sun: "#FFF6F2",
            hill1: "#E7A9B8", hill2: "#C86A85", hill3: "#7E2E4A",
            night: { sky1: "#171329", sky2: "#2E1C3A", sky3: "#55294A", sun: "#F7E9EC",
                     hill1: "#6E2F4B", hill2: "#4C1D35", hill3: "#2A0F20" }
        },
        "Blueberry": {
            accent: "#3559C7", dark: "#233C8C", soft: "#E1E8FA",
            sky1: "#F6D9C4", sky2: "#E9C6C9", sky3: "#B9B7D6", sun: "#FBEBDC",
            hill1: "#8F9CC4", hill2: "#5E6FA3", hill3: "#33406E",
            night: { sky1: "#0D1229", sky2: "#1B2348", sky3: "#383A6B", sun: "#EEF0FF",
                     hill1: "#3C4A80", hill2: "#28335F", hill3: "#151B3A" }
        },
        "Kiwi": {
            accent: "#11806A", dark: "#0B5E4E", soft: "#DDEFEA",
            sky1: "#F3F1DC", sky2: "#DDEBD2", sky3: "#BBD8C6", sun: "#FBFAE8",
            hill1: "#9DC8A5", hill2: "#5E9C7A", hill3: "#2C5D4A",
            night: { sky1: "#0B181E", sky2: "#132E35", sky3: "#22504D", sun: "#F3F6E6",
                     hill1: "#2D6656", hill2: "#1C483C", hill3: "#0E2822" }
        },
        "Orange": {
            accent: "#C95A14", dark: "#9A3F0A", soft: "#FCE8D8",
            sky1: "#FDF1E2", sky2: "#FADCC2", sky3: "#F0C2A8", sun: "#FFF8EC",
            hill1: "#F4B27C", hill2: "#DE7A3E", hill3: "#97401A",
            night: { sky1: "#1A1210", sky2: "#33201A", sky3: "#5A3424", sun: "#FBEFE3",
                     hill1: "#7A3E1E", hill2: "#552812", hill3: "#2E1509" }
        },
        "Plum": {
            accent: "#7B3FA0", dark: "#582A75", soft: "#EEE3F5",
            sky1: "#F6E9F0", sky2: "#E6D3EA", sky3: "#C9BCE0", sun: "#FDF4F8",
            hill1: "#C6A3D6", hill2: "#9466B2", hill3: "#4E2A68",
            night: { sky1: "#150F24", sky2: "#261A3E", sky3: "#45295E", sun: "#F3ECFA",
                     hill1: "#553478", hill2: "#3A2255", hill3: "#1F1131" }
        }
    })
    readonly property var names: Object.keys(themes)

    property string name: "Lychee"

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
        onLoaded: { const first = !root.loaded; const n = text().trim(); if (root.themes[n]) root.name = n; root.loaded = true; if (first) root.firstApply(); }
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
    onTextScaleChanged: if (loaded && modeLoaded) applyTimer.restart()
    function firstApply() { if (loaded && modeLoaded) applyTimer.restart(); }
    onNameChanged: if (loaded && modeLoaded) applyTimer.restart()
    // High contrast (Settings → Accessibility)
    readonly property bool contrast: Accessibility.highContrast
    onContrastChanged: if (loaded && modeLoaded) applyTimer.restart()
    onIsDarkChanged: if (loaded && modeLoaded) applyTimer.restart()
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
