pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// The numbers on the icons in the Dock. Three sources, the best one first:
// 1. Mail: its unread mails (MailCount)
// 2. an app that gives a number itself, with the signal that Ubuntu's launcher made the standard
//    (com.canonical.Unity.LauncherEntry): chat apps, Thunderbird, everything made with Qt 6
// 3. every other app: its notifications since you last had it in front or opened the quick panel
// No numbers with Do not disturb, like the bell, nor for an app that may not notify (Settings → Notifications).
Singleton {
    id: root

    // ---- Which app is it? The id of its menu entry, in small letters ----

    function appOf(hint, name) {
        const entry = id => DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id);
        const id = (hint || "").split("/").pop().replace(/\.desktop$/, "");
        if (id && entry(id)) return entry(id).id.toLowerCase();
        if (name) {
            for (const k in Apps.known) if (Apps.known[k].name === name || k === name) return k.toLowerCase();
            const named = DesktopEntries.applications.values.find(e => e.name === name) ?? entry(name);
            if (named) return named.id.toLowerCase();
        }
        return id.toLowerCase();
    }

    // ---- Notifications that you have not seen yet ----

    property var fresh: []       // { note, app }
    readonly property var front: ToplevelManager.activeToplevel
    readonly property string frontApp: front && front.appId ? appOf(front.appId, "") : ""

    function add(note) {
        const app = appOf(note.desktopEntry, note.appName);
        if (app !== "" && (Notifs.locked || app !== frontApp)) fresh = fresh.concat([{ note: note, app: app }]);
    }
    function gone(note) { if (fresh.some(f => f.note === note)) fresh = fresh.filter(f => f.note !== note); }
    function seenAll() { fresh = []; }
    function seen(app) { if (app !== "" && !Notifs.locked && fresh.some(f => f.app === app)) fresh = fresh.filter(f => f.app !== app); }
    onFrontAppChanged: seen(frontApp)
    Connections {
        target: Notifs
        function onLockedChanged() { root.seen(root.frontApp); }
    }

    // ---- Apps that give a number themselves ----

    property var own: ({})       // app → { count, visible, sender }

    // busctl sleeps until such a signal comes, or until a program leaves the bus: the number of an app that stopped goes away
    Process {
        id: bus
        running: true
        command: ["setpriv", "--pdeathsig", "TERM", "busctl", "--user", "--json=short",
            "--match", "type='signal',interface='com.canonical.Unity.LauncherEntry',member='Update'",
            "--match", "type='signal',sender='org.freedesktop.DBus',member='NameOwnerChanged',arg2=''", "monitor"]
        stdout: SplitParser { onRead: line => root.heard(line) }
        onExited: again.start()
    }
    Timer { id: again; interval: 30000; onTriggered: bus.running = true }

    function heard(line) {
        let m;
        try { m = JSON.parse(line); } catch (e) { return; }
        const data = m.payload?.data ?? [];
        if (m.member === "NameOwnerChanged") {
            const left = Object.keys(own).filter(app => own[app].sender === data[0]);
            if (left.length === 0) return;
            const rest = Object.assign({}, own);
            for (const app of left) delete rest[app];
            own = rest;
        } else if (m.member === "Update") {
            const uri = /^application:\/\/(.+)\.desktop$/.exec(String(data[0]));
            const count = data[1]?.["count"]?.data, visible = data[1]?.["count-visible"]?.data;
            if (!uri || (count === undefined && visible === undefined)) return;     // only progress, for example
            const app = appOf(uri[1], "");
            const before = own[app] ?? { count: 0, visible: true };
            const now = {};
            now[app] = { sender: m.sender, count: typeof count === "number" ? Math.max(0, count) : before.count,
                visible: typeof visible === "boolean" ? visible : before.visible };
            own = Object.assign({}, own, now);
        }
    }

    // ---- The number of an app, and the same in words ----

    readonly property var silent: Notifs.offApps.map(name => appOf("", name))

    function number(id) {
        const app = id.toLowerCase();
        if (Notifs.doNotDisturb || silent.includes(app)) return 0;
        if (fromMail(app)) return MailCount.count;
        if (own[app]) return own[app].visible ? own[app].count : 0;
        return fresh.filter(f => f.app === app).length;
    }
    function fromMail(app) { return app === MailCount.app.toLowerCase() && MailCount.count >= 0; }

    function words(id) {
        const app = id.toLowerCase(), n = number(id);
        if (n === 0) return "";
        if (fromMail(app)) return I18n.trn("1 unread mail", "%1 unread mails", n);
        return own[app] ? String(n) : I18n.trn("1 new notification", "%1 new notifications", n);
    }
}
