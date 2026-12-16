pragma Singleton

import QtQuick
import Quickshell

// How Lychee Desktop shows well-known apps: a Dutch name, our own icon and colour,
// and extra search words. Used by the shelf and by Compass.
// Apps that are not listed here keep their own name and icon.
Singleton {
    id: root

    readonly property var known: ({
        "pcmanfm":           { name: "Bestanden",   icon: Icons.folder,   tint: "#4F7BD9", words: "bestanden verkenner mappen files" },
        "chromium":          { name: "Web",         icon: Icons.globe,    tint: "accent",  words: "web internet browser chromium surfen" },
        "org.xfce.mousepad": { name: "Teksteditor", icon: Icons.note,     tint: "#D9A23A", words: "tekst editor kladblok notities mousepad" },
        "lxterminal":        { name: "Terminal",    icon: Icons.terminal, tint: "#2B3050", words: "terminal console commando shell opdrachtregel" },
        "code":              { name: "VS Code",     icon: Icons.code,     tint: "#2F7D5B", words: "python programmeren code editor vscode visual studio" },
        "geany":             { name: "Code",        icon: Icons.code,     tint: "#2F7D5B", words: "python programmeren code editor geany" },
        "vlc":               { name: "Media",       icon: Icons.play,     tint: "#E0784F", words: "video muziek film media speler vlc" },
        "lychee-pilab":      { name: "Pi Lab",      icon: Icons.chip,     tint: "#2F7D5B", words: "pi lab gpio pinnen elektronica led knop sensor maker" },
        "rp-prefapps":       { name: "Werkplaats",  icon: Icons.bag,      tint: "#6A6FD8", words: "apps installeren software werkplaats winkel" }
    })

    // The apps in the shelf, in this order.
    // For code: Visual Studio Code when it is installed, otherwise Geany (lighter, always there).
    readonly property string codeEditor: DesktopEntries.byId("code") ? "code" : "geany"
    readonly property var pinned: ["pcmanfm", "chromium", "org.xfce.mousepad", "lxterminal", codeEditor, "lychee-pilab", "vlc", "rp-prefapps"]

    function info(id) { return known[id] ?? null; }

    function tintFor(id) {
        const k = known[id];
        if (!k) return Theme.accent;
        return k.tint === "accent" ? Theme.accent : k.tint;
    }
}
