pragma Singleton

import QtQuick
import Quickshell

// How Lychee Desktop shows well-known apps: a friendly name, our own icon and colour,
// and extra search words. Used by the shelf and by Compass.
// Apps that are not listed here keep their own name and icon.
Singleton {
    id: root

    readonly property var known: ({
        "pcmanfm":           { name: I18n.tr("Files"),       icon: Icons.folder,   tint: "#4F7BD9", words: words("files folders file manager explorer") },
        "chromium":          { name: I18n.tr("Web"),         icon: Icons.globe,    tint: "accent",  words: words("web internet browser chromium") },
        "org.xfce.mousepad": { name: I18n.tr("Text editor"), icon: Icons.note,     tint: "#D9A23A", words: words("text editor notepad notes mousepad") },
        "lxterminal":        { name: I18n.tr("Terminal"),    icon: Icons.terminal, tint: "#2B3050", words: words("terminal console command shell command line") },
        "code":              { name: "VS Code",                icon: Icons.code,     tint: "#2F7D5B", words: words("python programming code editor vscode visual studio") },
        "geany":             { name: I18n.tr("Code"),        icon: Icons.code,     tint: "#2F7D5B", words: words("python programming code editor geany") },
        "vlc":               { name: I18n.tr("Media"),       icon: Icons.play,     tint: "#E0784F", words: words("video music film movie media player vlc") },
        "lychee-pilab":      { name: "Pi Lab",                 icon: Icons.chip,     tint: "#2F7D5B", words: words("pi lab gpio pins electronics led button sensor maker") },
        "org.gnome.Geary":   { name: I18n.tr("Mail"),        icon: Icons.mail,     tint: "#2F8FB8", words: words("mail email e-mail inbox geary icloud gmail outlook") },
        "org.gnome.Calendar": { name: I18n.tr("Calendar"),   icon: Icons.calendar, tint: "#C9506E", words: words("calendar agenda appointments events schedule") },
        "lychee-market":     { name: I18n.tr("Market"),      icon: Icons.bag,      tint: "#6A6FD8", words: words("apps install software market store packages updates") },
        "lychee-settings":   { name: I18n.tr("Settings"),    icon: Icons.sliders,  tint: "#5B6072", words: words("settings preferences control centre screen resolution theme language keyboard name login") }
    })

    // The apps in the shelf, in this order.
    // For code: Visual Studio Code when it is installed, otherwise Geany (lighter, always there).
    readonly property string codeEditor: DesktopEntries.byId("code") ? "code" : "geany"
    readonly property var pinned: ["pcmanfm", "chromium", "org.xfce.mousepad", "lxterminal", codeEditor, "lychee-pilab", "vlc", "org.gnome.Geary", "org.gnome.Calendar", "lychee-market"]

    // Search words in English and in the system language, so both work
    function words(english) { const t = I18n.tr(english); return t === english ? english : english + " " + t; }

    function info(id) { return known[id] ?? null; }

    // The window app ids that count as this app: "org.xfce.mousepad" also
    // matches a window of "mousepad"; appId is the window's own id, if known.
    function idsFor(desktopId, appId) {
        return [appId, desktopId, desktopId.split(".").pop()].filter(x => x).map(x => x.toLowerCase());
    }

    function tintFor(id) {
        const k = known[id];
        if (!k) return Theme.accent;
        return k.tint === "accent" ? Theme.accent : k.tint;
    }
}
