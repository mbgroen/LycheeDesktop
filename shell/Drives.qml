import QtQuick
import Quickshell
import Quickshell.Io

// Watches for USB drives, sticks and memory cards that are plugged in. The work
// is done by session/lychee-drives, which does what Settings → Default apps says; the
// texts of its notifications come from here, in your language.
Item {
    // Not in a test window: that would act on the real drives a second time
    // and not while someone else is at the screen: the drive is for them
    readonly property bool wanted: !Quickshell.env("LYCHEE_TEST") && Seat.active
    onWantedChanged: if (wanted) { tries = 0; start.restart(); } else watcher.running = false
    readonly property string texts: JSON.stringify({
        app: I18n.tr("Drives"),
        drive: I18n.tr("Drive"),
        ready: I18n.tr("%1 is ready to use"),
        failed: I18n.tr("%1 could not be opened"),
        open: I18n.tr("Open"),
        eject: I18n.tr("Eject"),
        out: I18n.tr("You can take %1 out"),
        stuck: I18n.tr("%1 cannot be ejected yet"),
        busy: I18n.tr("A file or folder on it is still open.")
    })
    property int tries: 0

    // A moment later, so the translations are read; when it stops, again after a
    // longer and longer wait (at most a minute)
    Timer { id: start; interval: Math.min(60000, 2000 * Math.pow(2, tries)); running: true; onTriggered: watcher.running = wanted }
    Process {
        id: watcher
        command: ["python3", Theme.lycheeDir + "/session/lychee-drives", texts]
        stdinEnabled: true
        onExited: if (wanted) { tries = Math.min(tries + 1, 5); start.restart(); }
    }
}
