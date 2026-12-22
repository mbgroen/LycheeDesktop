pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What is in the Wastebasket, counted once for the desktop and the Dock.
// Other apps (Files) put things in and empty it too, so it is looked at every
// few seconds while one of the two shows the Wastebasket.
Singleton {
    id: root

    property int count: 0
    readonly property bool full: count > 0

    // trash:/// also holds what was thrown away on other drives, like Files shows it;
    // without gvfs, the Wastebasket in the home folder is counted
    Process {
        id: counter
        command: ["sh", "-c",
            'if l=$(gio list -h trash:/// 2>/dev/null); then printf "%s" "$l" | grep -c ""; '
            + 'else ls -A "${XDG_DATA_HOME:-$HOME/.local/share}/Trash/files" 2>/dev/null | wc -l; fi']
        stdout: StdioCollector { onStreamFinished: root.count = parseInt(text.trim()) || 0 }
    }
    Timer {
        interval: 3000; repeat: true; triggeredOnStart: true
        running: Apps.desktopTrash || Apps.dockTrash
        onTriggered: if (!counter.running) counter.running = true
    }

    // Right after the shell itself changed something
    function look() { lookSoon.restart(); }
    Timer { id: lookSoon; interval: 600; onTriggered: if (!counter.running) counter.running = true }

    function empty() { Quickshell.execDetached(["gio", "trash", "--empty"]); look(); }
}
