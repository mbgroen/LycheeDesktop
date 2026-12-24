pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Receives notifications from apps (the standard desktop notification service).
Singleton {
    id: root

    // Settings → Notifications and the quick panel: ~/.config/lychee/notifications.json
    // { "dnd": do not disturb, "off": [apps that may not notify],
    //   "lockScreen": show new notifications on the lock screen }
    property bool doNotDisturb: false
    property var offApps: []
    property bool onLockScreen: false
    property int unread: 0
    // Notifications that are shown as a pop-up right now.
    property var popups: []
    // When each notification arrived, by its id.
    property var times: ({})
    // Ticks every half minute so "2 min" stays up to date.
    property date now: new Date()
    Timer { interval: 30000; running: true; repeat: true; onTriggered: root.now = new Date() }

    readonly property var list: server.trackedNotifications.values.slice().reverse()

    FileView {
        id: choicesFile
        path: Quickshell.env("HOME") + "/.config/lychee/notifications.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.readChoices(text())
        onLoadFailed: root.readChoices("")
    }
    function choices(text) {
        try { const c = JSON.parse(text); return c && typeof c === "object" ? c : {}; } catch (e) { return {}; }
    }
    function readChoices(text) {
        const c = choices(text);
        doNotDisturb = c.dnd === true;
        offApps = Array.isArray(c.off) ? c.off : [];
        onLockScreen = c.lockScreen === true;
        if (doNotDisturb) popups = [];
    }
    function setDoNotDisturb(on) {
        const c = choices(choicesFile.text());
        c.dnd = on;
        doNotDisturb = on;
        if (on) popups = [];
        choicesFile.setText(JSON.stringify(c, null, 2));
    }

    // The apps that have sent a notification, so Settings can list them
    FileView {
        id: appsFile
        path: Quickshell.env("HOME") + "/.config/lychee/notification-apps.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }
    function remember(app) {
        let apps = [];
        try { const a = JSON.parse(appsFile.text()); if (Array.isArray(a)) apps = a; } catch (e) {}
        if (app !== "" && !apps.includes(app)) appsFile.setText(JSON.stringify(apps.concat([app]).sort()));
    }

    // While the screen is locked, the new notifications (app and title, never the
    // text) go to a file in the runtime folder, which lock.qml shows
    property bool locked: false
    property var lockNotes: []
    readonly property string lockNotesPath: Quickshell.env("XDG_RUNTIME_DIR") + "/lychee-lock-notes.json"
    FileView { id: notesFile; path: root.lockNotesPath; printErrors: false }
    onLockedChanged: { lockNotes = []; notesFile.setText("[]"); }

    // The alert sound of Settings → Sound: ~/.config/lychee/alert-sound names a
    // sound of the freedesktop theme, or "off" (also when there is no file)
    property string alertSound: "off"
    FileView {
        id: alertFile
        path: Quickshell.env("HOME") + "/.config/lychee/alert-sound"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.alertSound = text().trim()
        onLoadFailed: root.alertSound = "off"
    }
    function playAlert(n) {
        if (doNotDisturb || !/^[a-z-]+$/.test(alertSound) || alertSound === "off" || n.hints["suppress-sound"]) return;
        Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/" + alertSound + ".oga"]);
    }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: n => {
            root.remember(n.appName);
            if (root.offApps.includes(n.appName)) return;   // not tracked: it is dropped
            n.tracked = true;
            root.times[n.id] = new Date();
            if (!n.transient) root.unread += 1;
            // An almost empty battery cannot wait: that warning also comes with Do not disturb
            const urgent = n.hints["lychee-battery"] === true && n.urgency === NotificationUrgency.Critical;
            if ((!root.doNotDisturb || urgent) && !ShellState.quickOpen) root.popups = root.popups.concat([n]);
            root.playAlert(n);
            if (root.locked && root.onLockScreen && !root.doNotDisturb && !n.transient) {
                root.lockNotes = [{ app: n.appName, title: n.summary }].concat(root.lockNotes).slice(0, 3);
                notesFile.setText(JSON.stringify(root.lockNotes));
            }
            n.closed.connect(() => root.hidePopup(n));
        }
    }

    function hidePopup(n) { popups = popups.filter(p => p !== n); }
    function markRead() { unread = 0; }
    function clearAll() {
        for (const n of server.trackedNotifications.values.slice()) n.dismiss();
        unread = 0;
        popups = [];
    }

    function timeAgo(date) {
        if (!date) return "";
        const s = Math.floor((root.now.getTime() - date.getTime()) / 1000);
        if (s < 60) return I18n.tr("now");
        if (s < 3600) return I18n.tr("%1 min").arg(Math.floor(s / 60));
        return Formats.time(date);
    }
}
