pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// How Lychee Desktop shows well-known apps: a friendly name, our own icon and colour,
// and extra search words. Used by the shelf and by Compass.
// Apps that are not listed here keep their own name and icon.
Singleton {
    id: root

    readonly property var known: ({
        "nemo":              { name: I18n.tr("Files"),       icon: Icons.folder,   tint: "#4F7BD9", words: words("files folders file manager explorer") },
        "chromium":          { name: I18n.tr("Web"),         icon: Icons.globe,    tint: "accent",  words: words("web internet browser chromium") },
        "org.xfce.mousepad": { name: I18n.tr("Text editor"), icon: Icons.note,     tint: "#D9A23A", words: words("text editor notepad notes mousepad") },
        "lxterminal":        { name: I18n.tr("Terminal"),    icon: Icons.terminal, tint: "#2B3050", words: words("terminal console command shell command line") },
        "code":              { name: "VS Code",                icon: Icons.code,     tint: "#2F7D5B", words: words("python programming code editor vscode visual studio") },
        "geany":             { name: I18n.tr("Code"),        icon: Icons.code,     tint: "#2F7D5B", words: words("python programming code editor geany") },
        "vlc":               { name: I18n.tr("Media"),       icon: Icons.play,     tint: "#E0784F", words: words("video music film movie media player vlc") },
        "lychee-music":      { name: I18n.tr("Music"),       icon: Icons.music,    tint: "#D9506A", words: words("music radio stations songs albums player dlna upnp nas airplay") },
        "lychee-pilab":      { name: "Pi Lab",                 icon: Icons.chip,     tint: "#2F7D5B", words: words("pi lab gpio pins electronics led button sensor maker") },
        "org.gnome.Geary":   { name: I18n.tr("Mail"),        icon: Icons.mail,     tint: "#2F8FB8", words: words("mail email e-mail inbox geary icloud gmail outlook") },
        "org.gnome.Calendar": { name: I18n.tr("Calendar"),   icon: Icons.calendar, tint: "#C9506E", words: words("calendar agenda appointments events schedule") },
        "lychee-market":     { name: I18n.tr("Market"),      icon: Icons.store,    tint: "#6A6FD8", words: words("apps install software market store packages updates") },
        "lychee-backup":     { name: I18n.tr("Backup"),      icon: Icons.disks,    tint: "#C9822B", words: words("backup copy restore home folder usb clone sd card ssd whole system my files whole computer") },
        "lychee-drives":     { name: I18n.tr("Drives"),      icon: Icons.drive,    tint: "#2B8C8C", words: words("drives usb stick disk memory card eject format storage name rename partition health") },
        "lychee-assistant":  { name: "Pit Crew",               icon: Icons.wrench,   tint: "#4A6FA5", words: words("ai assistant chat ask question help claude chatgpt goose agent") },
        "lychee-camera":     { name: "Camera Studio",          icon: Icons.camera,   tint: "#8A5BB8", words: words("camera webcam photo picture video film record timelapse selfie") },
        "lychee-photos":     { name: I18n.tr("Photos"),      icon: Icons.photos,   tint: "#D9822F", words: words("photos pictures images album library gallery edit crop import viewer") },
        "org.gnome.FileRoller": { name: I18n.tr("Archive manager"), icon: Icons.archive, tint: "#A9744F", words: words("archive zip unzip pack unpack extract compress tar 7z rar file roller") },
        "lxtask":            { name: I18n.tr("Task manager"), icon: Icons.pulse,    tint: "#3F8F5F", words: words("task manager processes running apps stop busy memory processor lxtask") },
        "lychee-settings":   { name: I18n.tr("Settings"),    icon: Icons.sliders,  tint: "#5B6072", words: words("settings preferences control centre screen resolution theme language keyboard name login") }
    })

    // Tools that come with Raspberry Pi OS but that Lychee Desktop does itself,
    // or that would undo its look: not shown in Compass and the search of the Dock.
    // - Qt5/Qt6 settings, Openbox settings, LXSession default apps, screen settings
    //   (lxrandr), the shutdown dialog: Settings and the top bar do this, and
    //   lychee-theme writes the Qt, GTK and window settings again at every login
    //   and theme change
    // - Zutty (a terminal that needs a screen with OpenGL), Run (gui-runcmd: Compass
    //   runs commands), the settings of Mousepad (they are in its own menu),
    //   ImageMagick's viewer (opens with a file, not on its own)
    // - PCManFM, which comes along with rpd-common: Files is Nemo (since 2.0.0)
    // - Htop and GNOME's Screenshot, which come along with Raspberry Pi OS and were asked by nobody:
    //   htop is for the Terminal, and Compass has "Take a screenshot" of its own
    readonly property var hidden: ["htop", "org.gnome.Screenshot", "qt5ct", "qt6ct", "obconf", "lxsession-default-apps", "lxsession-edit",
        "lxrandr", "pishutdown", "zutty", "gui-runcmd", "org.xfce.mousepad-settings",
        "display-im7.q16", "display-im6.q16", "lxappearance", "lxinput", "pcmanfm"]
    function isHidden(id) { return hidden.includes(id) || missing.includes(id) || useless.includes(id); }

    // Apps for something this computer does not have
    readonly property var useless: Computer.gpio ? [] : ["lychee-pilab"]

    // Menu entries of apps that are not installed (Raspberry Pi OS ships entries for
    // its whole menu): session/lychee-missing-apps lists them, again when apps are
    // installed or removed
    property var missing: []
    Process {
        id: missingCheck
        command: ["python3", Theme.lycheeDir + "/session/lychee-missing-apps"]
        stdout: StdioCollector { onStreamFinished: root.missing = text.split("\n").filter(l => l !== "") }
    }
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { missingSoon.restart(); }
    }
    Timer { id: missingSoon; interval: 500; onTriggered: { missingCheck.running = true; iconCheck.running = true; } }
    Component.onCompleted: { missingCheck.running = true; iconCheck.running = true; }

    // The icon files of apps, by icon name, for apps installed after the shell
    // started: Qt does not see their icons until the next login (AppIcon)
    property var iconFiles: ({})
    Process {
        id: iconCheck
        command: ["python3", Theme.lycheeDir + "/session/lychee-app-icons"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};    // QML has no Object.fromEntries
                for (const line of text.split("\n")) if (line !== "") found[line.split("\t")[0]] = line.split("\t")[1];
                root.iconFiles = found;
            }
        }
    }

    // Opens a file with its default app, the same one as in Files (Nemo). xdg-open only looks for exactly this kind
    // of file: it finds nothing for notes.md or README, where gio sees that they are plain text. What no app
    // opens is left to xdg-open, which tries the browser.
    function openFile(path) {
        return ["sh", "-c", 'gio open "$1" 2>/dev/null || exec xdg-open "$1"', "sh", path];
    }

    // The standard apps in the Dock, in this order.
    // For code: Visual Studio Code when it is installed, otherwise Geany (lighter, always there).
    readonly property string codeEditor: DesktopEntries.byId("code") ? "code" : "geany"
    readonly property var standard: ["nemo", "chromium", "org.xfce.mousepad", "lxterminal", codeEditor, "lychee-pilab", "lychee-photos", "lychee-music", "vlc", "org.gnome.Geary", "org.gnome.Calendar", "lychee-market"]

    // The Dock of this user: ~/.config/lychee/dock, one app (desktop id) per line.
    // No file, or "default" in it (Settings > Appearance > Reset the Dock): the standard apps.
    property var saved: null
    readonly property var pinned: saved ?? standard
    // What the Dock shows: the pinned apps that are installed
    readonly property var docked: {
        DesktopEntries.applications.values;    // look again when apps are installed or removed
        return pinned.filter(id => DesktopEntries.byId(id) !== null && !missing.includes(id) && !useless.includes(id));
    }
    FileView {
        id: dockFile
        path: Theme.home + "/.config/lychee/dock"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const t = text().trim();
            // Files was PCManFM before 2.0.0: Nemo takes its place in the Dock
            root.saved = t === "default" ? null : t.split("\n").map(l => l.trim()).map(l => l === "pcmanfm" ? "nemo" : l)
                .filter((l, i, all) => l !== "" && all.indexOf(l) === i);
        }
        onLoadFailed: root.saved = null
    }
    function save(list) {
        saved = list;
        dockFile.setText(list.join("\n") + "\n");
    }
    function isDocked(id) { return pinned.includes(id); }
    function dock(id) { if (id && !isDocked(id)) save(pinned.concat([id])); }
    function undock(id) { save(pinned.filter(x => x !== id)); }
    // Put an app at place `to` of the Dock as you see it (apps that are not
    // installed keep their place at the end, for when they come back)
    function moveTo(id, to) {
        const shown = docked.filter(x => x !== id);
        shown.splice(Math.max(0, Math.min(to, shown.length)), 0, id);
        save(shown.concat(pinned.filter(x => !shown.includes(x))));
    }
    // The Wastebasket at the end of the Dock: ~/.config/lychee/dock-trash says "on"
    // (Settings > Appearance)
    property bool dockTrash: false
    FileView {
        path: Theme.home + "/.config/lychee/dock-trash"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.dockTrash = text().trim() === "on"
        onLoadFailed: root.dockTrash = false
    }
    // The Wastebasket as an icon on the desktop: on, unless ~/.config/lychee/desktop-trash
    // says "off" (Settings > Appearance)
    property bool desktopTrash: true
    FileView {
        path: Theme.home + "/.config/lychee/desktop-trash"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.desktopTrash = text().trim() !== "off"
        onLoadFailed: root.desktopTrash = true
    }

    function reset() { saved = null; dockFile.setText("default\n"); }

    // Search words in English and in the system language, so both work
    function words(english) { const t = I18n.tr(english); return t === english ? english : english + " " + t; }

    function info(id) { return known[id] ?? null; }

    // Start an app. Quickshell's execute() ignores Terminal=true, so apps that
    // live in a terminal (htop, alsamixer, mc...) would
    // not open: those start in LXTerminal (or the system's terminal), with the
    // field codes (%f, %U ...) left out, as nothing is opened with them.
    function launch(entry) {
        if (!entry) return;
        // Each terminal window on its own: LXTerminal reads its colours when it starts,
        // and a new window of a running one would keep the colours of before (lychee-terminal)
        if (entry.id === "lxterminal") { Quickshell.execDetached(["lxterminal", "--no-remote"]); return; }
        if (!entry.runInTerminal) { entry.execute(); return; }
        const cmd = entry.execString.replace(/\s+%[a-zA-Z]/g, "").replace(/%%/g, "%").trim();
        Quickshell.execDetached(["sh", "-c",
            'if command -v lxterminal >/dev/null; then exec lxterminal --no-remote --command="$0"; else exec x-terminal-emulator -e sh -c "$0"; fi',
            cmd]);
    }

    // The window app ids that count as this app: "org.xfce.mousepad" also
    // matches a window of "mousepad"; appId is the window's own id, if known.
    function idsFor(desktopId, appId) {
        return [appId, desktopId, desktopId.split(".").pop()].filter(x => x).map(x => x.toLowerCase());
    }

    // A colour for an app without an icon of its own: always the same one for the same app
    readonly property var spare: ["#4F7BD9", "#C9822B", "#2B8C8C", "#6A6FD8", "#A9744F", "#3F8F5F", "#C9506E", "#2F8FB8"]
    function spareTint(key) {
        let sum = 0;
        for (let i = 0; i < key.length; i++) sum = (sum * 31 + key.charCodeAt(i)) % 100003;
        return spare[sum % spare.length];
    }

    function tintFor(id) {
        const k = known[id];
        if (!k) return Theme.accent;
        return k.tint === "accent" ? Theme.accent : k.tint;
    }
}
