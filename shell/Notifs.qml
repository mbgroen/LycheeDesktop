pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Receives notifications from apps (the standard desktop notification service).
Singleton {
    id: root

    property bool doNotDisturb: false
    property int unread: 0
    // Notifications that are shown as a pop-up right now.
    property var popups: []
    // When each notification arrived, by its id.
    property var times: ({})
    // Ticks every half minute so "2 min" stays up to date.
    property date now: new Date()
    Timer { interval: 30000; running: true; repeat: true; onTriggered: root.now = new Date() }

    readonly property var list: server.trackedNotifications.values.slice().reverse()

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
            n.tracked = true;
            root.times[n.id] = new Date();
            if (!n.transient) root.unread += 1;
            if (!root.doNotDisturb && !ShellState.quickOpen) root.popups = root.popups.concat([n]);
            root.playAlert(n);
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
        return Qt.formatTime(date, "HH:mm");
    }
}
