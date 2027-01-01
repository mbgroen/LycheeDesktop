pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// How many software updates are waiting (a newer bootloader counts as one). The Pi
// fetches the lists of software once a day (apt-daily); this counts what is newer, every hour and whenever
// Market has checked or installed something (it writes ~/.cache/lychee/updates).
Singleton {
    id: root

    property int count: 0

    function check() { if (!counter.running) counter.running = true; }

    // Open Market on its Updates page
    function openMarket() {
        const app = DesktopEntries.byId("lychee-market");
        if (app) Quickshell.execDetached(app.command.concat(["--updates"]));
    }

    Process {
        id: counter
        // With the overlay file system on (Settings → Startup and speed) updates have to wait
        command: ["sh", "-c", "[ \"$(findmnt -no FSTYPE / | tail -n 1)\" = overlay ] && { echo 0; exit; }; "
                              + "n=$(LC_ALL=C apt-get -s -q -o Debug::NoLocking=1 upgrade --with-new-pkgs 2>/dev/null | grep -c '^Inst '); "
                              + "if [ \"$0\" = true ] && [ ! -e /run/rpi-eeprom-update-pending ] && command -v rpi-eeprom-update >/dev/null; then "
                              + "rpi-eeprom-update >/dev/null 2>&1; [ $? -eq 1 ] && n=$((n+1)); fi; "
                              // Apps from Flathub: only asked when you have any
                              + "[ -n \"$(ls \"${XDG_DATA_HOME:-$HOME/.local/share}/flatpak/app\" 2>/dev/null)\" ] && n=$((n+$(timeout 60 python3 -B \"$1\" count 2>/dev/null || echo 0))); "
                              + "echo $n", String(Computer.bootloader), Theme.lycheeDir + "/apps/market/flathub.py"]
        stdout: StdioCollector { onStreamFinished: root.count = parseInt(text) || 0 }
    }

    Timer { interval: 3600 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.check() }

    // The time of the newest list of software and of the last installation (also an
    // automatic one): a change means the count may be different
    FileView {
        path: Quickshell.env("HOME") + "/.cache/lychee/updates"
        watchChanges: true
        onFileChanged: { reload(); root.check(); }
    }
    Timer { interval: 600 * 1000; running: true; repeat: true; onTriggered: listsCheck.running = true }
    Process {
        id: listsCheck
        property string last: ""
        command: ["sh", "-c", "stat -c %Y /var/lib/apt/lists/*_Packages /var/lib/dpkg/status 2>/dev/null | sort -n | tail -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (listsCheck.last !== "" && text.trim() !== listsCheck.last) root.check();
                listsCheck.last = text.trim();
            }
        }
    }
    Component.onCompleted: listsCheck.running = true
}
