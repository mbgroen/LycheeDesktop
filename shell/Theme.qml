pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// All colours of Lychee Desktop live here. A theme is just a set of colours,
// kept in one list that the apps read too (see builtIn).
//
// Every theme can be light or dark. The mode is "light", "dark" or "auto"
// (dark from sunset to sunrise), kept in ~/.config/lychee/mode. In dark mode the
// soft and dark accent colours turn around: the soft one becomes a deep tint
// (backgrounds), the dark one a light tint (text on that background). What is
// the same in every theme (neutral colours, letter sizes, corners, movement) is
// in themes/design.json; nothing in the shell has sizes or colours of its own
// (tools/design-test.py checks that).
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
        id: ownFile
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
    // Read before the first picture, or you see another theme for a moment after logging in:
    // asking for the text waits for the file (blockLoading), and runs its onLoaded
    Component.onCompleted: { for (const f of [ownFile, themeFile, modeFile, sunFile]) f.text(); }

    // ---- light, dark or automatic ----
    readonly property var modes: ["light", "dark", "auto"]
    property string mode: "light"
    // The same clock as the time in the top bar: a QML Timer goes with the animations of the windows
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property int minute: clock.hours * 60 + clock.minutes
    // The first and last minute with light today, at the place of the time zone (sun.py).
    // The last is the smaller one when the sun sets after midnight. Until it is known: the ones
    // of the last time, which differ a few minutes at most, or else 7:00 to 20:00.
    property int sunrise: 7 * 60
    property int sunset: 20 * 60
    function useSun(text) {
        const t = text.trim().split(" ").map(Number);
        if (t.length !== 2 || !t.every(n => n >= 0 && n <= 1440)) return false;
        sunrise = t[0]; sunset = t[1];
        return true;
    }
    FileView {
        id: sunFile
        path: root.home + "/.cache/lychee/sun"
        blockLoading: true
        printErrors: false
        onLoaded: if (!root.sunLoaded) root.useSun(text())
    }
    property bool sunLoaded: false
    readonly property bool isNight: sunrise <= sunset ? minute < sunrise || minute >= sunset : minute >= sunset && minute < sunrise
    readonly property bool isDark: mode === "dark" || (mode === "auto" && isNight)
    Process {
        id: sun
        command: ["python3", "-B", root.lycheeDir + "/apps/common/sun.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: if (root.useSun(text)) sunFile.setText(text)
        }
        onExited: { root.sunLoaded = true; root.firstApply(); }
    }
    // Every hour: another day, another time zone, or the right date from the internet
    Connections { target: clock; function onHoursChanged() { sun.running = true; } }
    Connections { target: TimeSettings; function onZoneChanged() { sun.running = true; } }

    // The choices are remembered in ~/.config/lychee/theme and .../mode (written by
    // lychee-theme and Settings). Window frames and apps follow via lychee-theme.
    readonly property string home: Quickshell.env("HOME")
    readonly property string lycheeDir: Quickshell.env("LYCHEE_DIR") || "/usr/share/lychee"
    property bool loaded: false
    property bool modeLoaded: false
    FileView {
        id: themeFile
        path: root.home + "/.config/lychee/theme"
        blockLoading: true
        watchChanges: true                 // Settings writes the theme here too
        onFileChanged: reload()
        // The first time: apply the saved theme. After that a new name applies itself (onNameChanged).
        onLoaded: { const first = !root.loaded; root.wanted = text().trim(); if (root.names.includes(root.wanted)) root.name = root.wanted; root.loaded = true; if (first) root.firstApply(); }
        onLoadFailed: { root.loaded = true; root.firstApply(); }
    }
    FileView {
        id: modeFile
        path: root.home + "/.config/lychee/mode"
        blockLoading: true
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
    readonly property bool ready: loaded && modeLoaded && ownLoaded && sunLoaded
    function firstApply() { if (ready) applyTimer.restart(); }
    onNameChanged: { wanted = name; if (ready) applyTimer.restart(); }
    // High contrast (Settings → Accessibility)
    readonly property bool contrast: Accessibility.highContrast
    onContrastChanged: if (ready) applyTimer.restart()
    onIsDarkChanged: if (ready) applyTimer.restart()
    onModeChanged: if (ready) applyTimer.restart()       // the login screen has to know "auto", also when the colours stay
    // A theme and a mode chosen together give one run of lychee-theme, with both
    Timer { id: applyTimer; interval: 150; onTriggered: root.apply() }
    function apply() {
        const t = themes[name] ?? themes["Lychee"];   // not `current`: that may not be updated yet
        Quickshell.execDetached(["sh", lycheeDir + "/session/lychee-theme", name, t.accent, t.dark, t.soft, isDark ? "dark" : "light", mode]);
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

    // ---- the design language: themes/design.json, which the apps and lychee-theme read too ----
    property var design: JSON.parse(designFile.text())
    FileView { id: designFile; path: root.lycheeDir + "/themes/design.json"; blockLoading: true }
    readonly property string way: (isDark ? "dark" : "light") + (contrast ? " high" : "")

    // The accents. "accentDark on accentSoft" reads well in light and in dark.
    function accentOf(key, day) { const m = design.accents[way][key]; return m ? mix(isDark ? current.accent : day, m[0], m[1]) : day; }
    readonly property color accent: current.accent
    readonly property color accentDark: accentOf("dark", current.dark)
    readonly property color accentSoft: accentOf("soft", current.soft)
    readonly property color accentDeep: current.dark      // under white text (a button under the mouse), in both modes

    // The neutral colours take a little of the theme along: [colour, part of the tint, how solid]
    readonly property color tint: isDark ? current.accent : current.soft
    function neutral(key) {
        const c = design.colours[way][key], m = mix(c[0], tint, c[1] || 0);
        return c.length > 2 ? Qt.rgba(m.r, m.g, m.b, c[2]) : m;
    }
    readonly property color ink: neutral("ink")           // text
    readonly property color inkMuted: neutral("muted")    // quieter text
    readonly property color faint: neutral("faint")       // hints, disabled
    readonly property color window: neutral("window")     // behind cards
    readonly property color card: neutral("card")         // a card on a panel
    readonly property color subtle: neutral("subtle")     // quiet blocks
    readonly property color field: neutral("field")       // fields and buttons
    readonly property color hover: neutral("hover")       // under the mouse
    readonly property color line: neutral("line")         // separators
    readonly property color track: neutral("track")       // switches and sliders that are off
    readonly property color panel: neutral("panel")       // the quick panel, Compass …
    readonly property color glass: neutral("glass")       // the Dock and the top bar
    readonly property color glassHover: neutral("glassHover")
    readonly property color glassBorder: neutral("glassBorder")
    readonly property color ok: neutral("ok")             // good news
    readonly property color warn: neutral("warn")         // take care
    readonly property color danger: neutral("danger")     // it goes wrong
    readonly property color okSoft: neutral("okSoft")
    readonly property color warnSoft: neutral("warnSoft")
    readonly property color dangerSoft: neutral("dangerSoft")
    // Labels (the shelf, the top bar) are glass with ink text
    readonly property color labelInk: ink
    readonly property color leaf: "#4C8A5B"

    // Letter sizes, in the text size of Settings; corners; heights
    function letters(n) { return Math.round(n * textScale); }
    readonly property int textTiny: letters(design.text.tiny)         // a number in a badge
    readonly property int textSmall: letters(design.text.small)       // labels under things
    readonly property int textHint: letters(design.text.hint)         // explanations
    readonly property int textBody: letters(design.text.body)
    readonly property int textLarge: letters(design.text.large)       // headings on a page
    readonly property int textTitle: letters(design.text.title)
    readonly property int textDisplay: letters(design.text.display)
    readonly property int radiusSmall: design.radius.small            // rows and small things
    readonly property int radiusControl: design.radius.control        // fields and buttons
    readonly property int radiusCard: design.radius.card
    readonly property int radiusPanel: design.radius.panel            // panels and dialogs
    readonly property int heightCompact: design.height.compact
    readonly property int heightControl: design.height.control
    readonly property int heightField: design.height.field

    // How long a movement takes, in milliseconds: 0 with Less motion (Settings → Accessibility)
    readonly property bool still: Accessibility.lessMotion
    readonly property int fast: still ? 0 : design.motion.fast        // a colour under the mouse
    readonly property int normal: still ? 0 : design.motion.normal    // something moves or appears
    readonly property int slow: still ? 0 : design.motion.slow        // a whole panel or screen

    readonly property string font: "Inter"

    function next() {
        const i = names.indexOf(name);
        name = names[(i + 1) % names.length];
    }
}
