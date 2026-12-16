pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// All colours of Lychee Desktop live here. A theme is just a set of colours,
// so adding a new one (e.g. "Orange") means adding one entry below.
Singleton {
    id: root

    readonly property var themes: ({
        "Lychee": {
            accent: "#B8304F", dark: "#8E1F3B", soft: "#FBE4EA",
            sky1: "#FBEDE8", sky2: "#F2D4DA", sky3: "#DCC6D8", sun: "#FFF6F2",
            hill1: "#E7A9B8", hill2: "#C86A85", hill3: "#7E2E4A"
        },
        "Blueberry": {
            accent: "#3559C7", dark: "#233C8C", soft: "#E1E8FA",
            sky1: "#F6D9C4", sky2: "#E9C6C9", sky3: "#B9B7D6", sun: "#FBEBDC",
            hill1: "#8F9CC4", hill2: "#5E6FA3", hill3: "#33406E"
        },
        "Kiwi": {
            accent: "#11806A", dark: "#0B5E4E", soft: "#DDEFEA",
            sky1: "#F3F1DC", sky2: "#DDEBD2", sky3: "#BBD8C6", sun: "#FBFAE8",
            hill1: "#9DC8A5", hill2: "#5E9C7A", hill3: "#2C5D4A"
        }
    })
    readonly property var names: Object.keys(themes)

    property string name: "Lychee"

    // The choice is remembered in ~/.config/lychee/theme (written by
    // lychee-theme). Window frames and apps follow via that same script.
    readonly property string home: Quickshell.env("HOME")
    readonly property string lycheeDir: Quickshell.env("LYCHEE_DIR") || "/usr/share/lychee"
    property bool loaded: false
    FileView {
        path: root.home + "/.config/lychee/theme"
        watchChanges: true                 // Settings writes the theme here too
        onFileChanged: reload()
        // The first time: apply the saved theme. After that a new name applies itself (onNameChanged).
        onLoaded: { const first = !root.loaded; const n = text().trim(); if (root.themes[n]) root.name = n; root.loaded = true; if (first) Qt.callLater(root.apply); }
        onLoadFailed: { root.loaded = true; Qt.callLater(root.apply); }
    }
    onNameChanged: if (loaded) apply()
    function apply() {
        const t = themes[name] ?? themes["Lychee"];   // not `current`: that may not be updated yet
        Quickshell.execDetached(["sh", lycheeDir + "/session/lychee-theme", name, t.accent, t.dark, t.soft]);
    }
    readonly property var current: themes[name] ?? themes["Lychee"]

    // Colours that change with the theme
    readonly property color accent: current.accent
    readonly property color accentDark: current.dark
    readonly property color accentSoft: current.soft

    // Colours that stay the same in every theme
    readonly property color ink: "#1C2033"
    readonly property color inkMuted: "#5B6072"
    readonly property color glass: Qt.rgba(250 / 255, 250 / 255, 252 / 255, 0.86)
    readonly property color glassBorder: Qt.rgba(1, 1, 1, 0.7)
    readonly property color leaf: "#4C8A5B"

    readonly property string font: "Inter"

    function next() {
        const i = names.indexOf(name);
        name = names[(i + 1) % names.length];
    }
}
