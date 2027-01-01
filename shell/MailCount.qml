pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The unread mails of Mail (Geary), for its icon in the Dock. Mail keeps its mails in a database of its own;
// session/lychee-unread-mail counts there, only after the kernel said that the file changed, so nothing
// runs while no mail comes in or is read.
Singleton {
    id: root

    readonly property string app: "org.gnome.Geary"
    property int count: -1                     // -1: not known, then the notifications of Mail are counted
    property var watched: []
    readonly property bool installed: { DesktopEntries.applications.values; return DesktopEntries.byId(app) !== null; }
    onInstalledChanged: look()
    Component.onCompleted: look()

    // While Mail fetches a lot its database changes all the time: one look a second after the first
    // change, and then one in five seconds at most
    property double last: 0
    function look() {
        if (!installed) { count = -1; watched = []; return; }
        if (soon.running) return;
        soon.interval = Math.max(1000, last + 5000 - Date.now());
        soon.start();
    }
    Timer { id: soon; onTriggered: if (reader.running) start(); else { root.last = Date.now(); reader.running = true; } }

    Process {
        id: reader
        command: ["python3", Theme.lycheeDir + "/session/lychee-unread-mail"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text === "") return;       // busy: the number of before still counts
                try {
                    const found = JSON.parse(text);
                    root.count = typeof found.count === "number" ? found.count : -1;
                    if (JSON.stringify(found.watch) !== JSON.stringify(root.watched)) root.watched = found.watch;
                } catch (e) { console.warn("lychee-unread-mail:", e); }
            }
        }
    }

    Variants {
        model: root.watched
        FileView {                             // only watched, never read here
            required property string modelData
            path: modelData
            preload: false
            printErrors: false
            watchChanges: true
            onFileChanged: root.look()
        }
    }
}
