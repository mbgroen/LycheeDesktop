pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Searching for Compass: apps, sums, pages of Settings, actions and files.
// search(text) gives a list of results; each has run(). Files come a moment later:
// Compass tells with look(text) what is typed, and search() has them once they are found.
Singleton {
    id: root

    // The groups Compass can show, the same as Market's (freedesktop.org main categories)
    readonly property var groups: [
        { key: "internet",    label: I18n.tr("Internet"),             cats: ["Network"] },
        { key: "office",      label: I18n.tr("Office"),               cats: ["Office"] },
        { key: "graphics",    label: I18n.tr("Graphics"),             cats: ["Graphics"] },
        { key: "media",       label: I18n.tr("Sound and video"),      cats: ["AudioVideo", "Audio", "Video"] },
        { key: "education",   label: I18n.tr("Learning and science"), cats: ["Education", "Science"] },
        { key: "programming", label: I18n.tr("Programming"),          cats: ["Development"] },
        { key: "games",       label: I18n.tr("Games"),                cats: ["Game"] },
        { key: "tools",       label: I18n.tr("Tools"),                cats: ["Utility", "System", "Settings"] }
    ]
    function inGroup(item, key) {
        const g = groups.find(x => x.key === key);
        return !g || (item.categories || []).some(c => g.cats.includes(c));
    }

    // Every word that is typed is the start of one of these words
    function scoreWords(q, text, base) {
        const words = (text || "").toLowerCase().split(/\s+/);
        return q.length > 1 && q.split(/\s+/).every(w => words.some(x => x.startsWith(w))) ? base : 0;
    }

    function score(q, text, base) {
        if (!text) return 0;
        const t = text.toLowerCase();
        if (t.startsWith(q)) return base;
        if (t.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return base * 0.8;
        if (t.includes(q)) return base * 0.6;
        return 0;
    }

    function appItems(q) {
        const out = [];
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay) continue;
            if (Apps.isHidden(e.id)) continue;
            const k = Apps.info(e.id);
            const name = k ? k.name : e.name;
            let s = 1;
            if (q) {
                s = Math.max(
                    score(q, name, 100),
                    score(q, e.name, 90),
                    score(q, k ? k.words : "", 70),
                    score(q, e.genericName, 60),
                    score(q, (e.keywords || []).join(" "), 50),
                    score(q, e.comment, 25));
                if (s === 0) continue;
            }
            out.push({
                kind: "app", section: I18n.tr("Apps"), score: s,
                name: name,
                sub: k && k.name !== e.name ? e.name : (e.genericName || I18n.tr("App")),
                desc: e.comment || e.genericName || "",
                desktopId: e.id, icon: e.icon, glyph: "", categories: e.categories || [],
                run: () => Apps.launch(e)
            });
        }
        out.sort((a, b) => b.score - a.score || a.name.localeCompare(b.name));
        return out;
    }

    // Simple sums such as "12*7", "(3+4)/2" or "2^10": digits and + - * / ( ) , . ^ only.
    function calcItems(q) {
        if (!/^[0-9+\-*/().,\s^]+$/.test(q) || !/[0-9]/.test(q) || !/[+\-*/^]/.test(q.replace(/^\s*-/, ""))) return [];
        let value;
        try {
            const expr = q.replace(/,/g, ".").replace(/\^/g, "**");
            value = Function('"use strict"; return (' + expr + ");")();
        } catch (err) {
            return [];
        }
        if (typeof value !== "number" || !isFinite(value)) return [];
        const text = String(Math.round(value * 1e10) / 1e10).replace(".", Qt.locale().decimalPoint);
        return [{
            kind: "calc", section: I18n.tr("Calculate"), score: 1000,
            name: "= " + text, sub: q.trim(),
            desc: I18n.tr("Press Enter to copy the result."),
            desktopId: "", icon: "", glyph: Icons.calculator,
            run: () => { Quickshell.clipboardText = text; }
        }];
    }

    function actionItems(q) {
        const actions = Theme.names.map(n => ({
            name: I18n.tr("Theme %1").arg(n), words: Apps.words("theme colour color colours look") + " " + n,
            desc: I18n.tr("Change the colours of Lychee Desktop to %1.").arg(n), glyph: Icons.palette,
            run: () => { Theme.name = n; }
        }));
        actions.push({
            name: Theme.isDark ? I18n.tr("Light mode") : I18n.tr("Dark mode"),
            words: Apps.words("dark light mode night day theme colours look"),
            desc: Theme.isDark ? I18n.tr("Light colours for the desktop and apps.") : I18n.tr("Dark colours for the desktop and apps."),
            glyph: Icons.contrast,
            run: () => Theme.setMode(Theme.isDark ? "light" : "dark")
        });
        actions.push({
            name: I18n.tr("Take a screenshot"), words: Apps.words("screenshot screen capture print"),
            desc: I18n.tr("Saves a screenshot in your pictures folder."), glyph: Icons.camera,
            run: () => Quickshell.execDetached(["sh", "-c",
                'sleep 0.4; d=$(xdg-user-dir PICTURES 2>/dev/null); [ -d "$d" ] || d="$HOME"; grim "$d/$0-$(date +%Y%m%d-%H%M%S).png"', I18n.tr("Screenshot")])
        });
        actions.push(
            { name: I18n.tr("Lock"), words: Apps.words("lock screen away password"),
              desc: I18n.tr("Locks the screen. Your password unlocks it."), glyph: Icons.lock,
              run: () => ShellState.lockRequested(), password: true },
            { name: I18n.tr("Sleep"), words: Apps.words("sleep suspend standby away"),
              desc: I18n.tr("Locks the screen and lets the computer sleep. Your apps stay open."), glyph: Icons.sleep,
              run: () => ShellState.sleepRequested(), sleep: true },
            { name: I18n.tr("Log out"), words: Apps.words("log out sign out logout session end"),
              desc: I18n.tr("Closes Lychee Desktop and goes back to the login screen."), glyph: Icons.logout,
              run: () => Quickshell.execDetached(["labwc", "--exit"]), password: true },
            { name: I18n.tr("Restart"), words: Apps.words("restart reboot"),
              desc: I18n.tr("Restarts the computer."), glyph: Icons.restart,
              run: () => Quickshell.execDetached(["systemctl", "reboot"]) },
            { name: I18n.tr("Shut down"), words: Apps.words("shut down shutdown power off turn off"),
              desc: Computer.battery ? I18n.tr("Turns the computer off.")
                                     : I18n.tr("Turns the computer off. Only unplug the power after that."), glyph: Icons.power,
              run: () => Quickshell.execDetached(["systemctl", "poweroff"]) }
        );
        if (!q) return [];
        return actions
            .filter(a => (!a.password || !Computer.stick) && (!a.sleep || Computer.canSleep))
            .map(a => ({ a: a, s: Math.max(score(q, a.name, 65), score(q, a.words, 55)) }))
            .filter(x => x.s > 0)
            .map(x => ({
                kind: "action", section: I18n.tr("Actions"), score: x.s,
                name: x.a.name, sub: I18n.tr("Action"), desc: x.a.desc,
                desktopId: "", icon: "", glyph: x.a.glyph, run: x.a.run
            }));
    }

    // ---- the pages of Settings: apps/settings/pages.json, which Settings itself reads too ----
    property var pages: []
    property var pageWords: ({})        // their names and search words in the language of the system
    function said(text) { const t = pageWords[text]; return typeof t === "string" && t !== "" ? t : text; }
    FileView {
        path: Theme.lycheeDir + "/apps/settings/pages.json"
        onLoaded: {
            try {
                const all = [];
                for (const c of JSON.parse(text()).categories)
                    for (const p of c.pages) {
                        all.push(Object.assign({}, p, { category: c.label, tint: c.tint }));
                        // A piece of a page is found by its own name and says on which page it is
                        for (const part of p.parts || []) all.push(Object.assign({}, part, { category: p.label, tint: c.tint }));
                    }
                root.pages = all;
            } catch (e) { console.warn("pages of Settings: " + e); }
        }
    }
    Process {      // the shared words of the apps first, then those of Settings
        running: I18n.languages.length > 0
        command: ["sh", "-c", 'cd "$0" && for d in common settings; do for l in "$@"; do [ -f $d/i18n/$l.json ] && cat $d/i18n/$l.json && break; done; printf "\\036"; done',
            Theme.lycheeDir + "/apps"].concat(I18n.languages)
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.pageWords = Object.assign({}, ...text.split("\x1e").filter(t => t.trim()).map(t => JSON.parse(t))); }
                catch (e) { console.warn("words of Settings: " + e); }
            }
        }
    }

    function pageItems(q) {
        if (q.length < 2) return [];
        const out = [];
        for (const p of pages) {
            if (p.needs && !Computer.has[p.needs]) continue;
            const label = p.lacking && !Computer.has[p.lacking.needs] ? p.lacking.label : p.label;
            const name = p.name || said(label);
            const words = [p].concat((p.more || []).filter(m => m.needs.some(n => Computer.has[n]))).map(x => x.words + " " + said(x.words)).join(" ");
            const s = Math.max(score(q, name, 85), score(q, label, 80), scoreWords(q, words, 45));
            if (s > 0) out.push({
                kind: "setting", section: I18n.tr("Settings"), score: s,
                name: name, sub: I18n.tr("Settings") + (p.category === label ? "" : " · " + said(p.category)), desc: "",
                desktopId: "", icon: "", glyph: p.icon, tint: p.tint,
                run: () => Quickshell.execDetached(["python3", Theme.lycheeDir + "/apps/settings/settings.py", "--" + p.key])
            });
        }
        return out.sort((a, b) => b.score - a.score).slice(0, 6);
    }

    // ---- files and folders in your home folder: session/lychee-find-files ----
    // It runs while something is searched for and ends with Compass, and its memory with it.
    property string asked: ""           // the last search it was given
    property var found: ({ q: "", files: [] })
    readonly property bool looking: asked !== "" && found.q !== asked
    readonly property bool open: ShellState.compassOpen
    onOpenChanged: if (!open) { ask.stop(); finder.running = false; asked = ""; found = { q: "", files: [] }; }
    Process {
        id: finder
        command: ["python3", "-B", Theme.lycheeDir + "/session/lychee-find-files"]
        stdinEnabled: true
        onStarted: if (root.asked) write(root.asked + "\n")
        stdout: SplitParser {
            onRead: line => {
                try { const answer = JSON.parse(line); if (root.open && answer.q === root.asked) root.found = answer; }
                catch (e) { console.warn("lychee-find-files: " + e); }
            }
        }
        onExited: if (root.open && root.asked) root.found = { q: root.asked, files: [] };      // it stopped by itself
    }
    Timer {
        id: ask
        interval: 120            // not for every letter while you type on
        onTriggered: if (finder.running) finder.write(root.asked + "\n"); else finder.running = true
    }
    function look(text) {
        const q = text.trim();
        const want = q.length > 1 && calcItems(q).length === 0 ? q : "";
        if (want === asked) return;
        asked = want;
        if (want) ask.restart(); else ask.stop();
    }

    function fileItems(q) {
        // Until the answer is there: what was found before and still fits
        const files = found.q === asked ? found.files : found.files.filter(f => f.name.toLowerCase().includes(q));
        return asked === "" ? [] : files.map(f => ({
            kind: f.kind, section: I18n.tr("Files and folders"), score: 0,
            name: f.name, sub: f.folder ? f.folder.replace(/\//g, " › ") : I18n.tr("Home folder"), desc: "",
            desktopId: "", icon: "", glyph: Icons.forFile(f.name, f.kind === "folder"),
            run: () => Quickshell.execDetached([f.kind === "folder" ? "nemo" : "xdg-open", f.path])
        }));
    }

    function search(text) {
        const q = text.trim().toLowerCase();
        if (!q) return appItems(q);

        // The best match gets its own section at the top. Files are always last, because they come
        // later: what you are about to choose never changes under your hands.
        const all = calcItems(text).concat(appItems(q), pageItems(q), actionItems(q)).sort((a, b) => b.score - a.score);
        const best = all.slice(0, 1).map(r => Object.assign({}, r, { section: I18n.tr("Best match") }));
        const rest = all.slice(1);
        const order = [I18n.tr("Calculate"), I18n.tr("Apps"), I18n.tr("Settings"), I18n.tr("Actions")];
        rest.sort((a, b) => order.indexOf(a.section) - order.indexOf(b.section) || b.score - a.score);
        return best.concat(rest, fileItems(q));
    }
}
