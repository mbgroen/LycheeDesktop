pragma Singleton

import QtQuick
import Quickshell

// Searching for Compass and the search field in the shelf: apps, sums and
// actions. search(text) gives a list of results; each has run().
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
                command: e.execString,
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
            command: "", desktopId: "", icon: "", glyph: Icons.calculator,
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
                command: "", desktopId: "", icon: "", glyph: x.a.glyph, run: x.a.run
            }));
    }

    function search(text) {
        const q = text.trim().toLowerCase();
        const calc = calcItems(text);
        const apps = appItems(q);
        const actions = actionItems(q);
        if (!q) return apps.map(a => Object.assign({}, a, { section: I18n.tr("All apps") }));

        // The best match gets its own section at the top.
        const all = calc.concat(apps, actions).sort((a, b) => b.score - a.score);
        if (all.length === 0) return [];
        const best = Object.assign({}, all[0], { section: I18n.tr("Best match") });
        const rest = all.slice(1);
        const order = [I18n.tr("Calculate"), I18n.tr("Apps"), I18n.tr("Actions")];
        rest.sort((a, b) => order.indexOf(a.section) - order.indexOf(b.section) || b.score - a.score);
        return [best].concat(rest);
    }

}
