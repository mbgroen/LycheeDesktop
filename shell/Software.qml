pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Whether Market is installing software, and restarting, turning off or logging out without breaking that
// off: apps/market/jobs.py waits until the app that is busy is done, and says so in a notification.
Singleton {
    id: root

    property string busy: ""            // what is being done, in words; "" when nothing is
    readonly property string meaning: busy === "" ? "" : I18n.tr("That is finished first. What waits after it is left out.")
    readonly property string jobs: Quickshell.shellDir + "/../apps/market/jobs.py"

    function look() { asker.running = true; }
    // action: "reboot", "poweroff" or "logout"
    function leave(action) {
        const plain = action === "logout" ? "labwc --exit" : "systemctl " + action;
        Quickshell.execDetached(["sh", "-c", 'python3 -B "$0" then "$1" || ' + plain, jobs, action]);
    }
    Process {
        id: asker
        command: ["python3", "-B", root.jobs, "busy"]
        stdout: StdioCollector { onStreamFinished: root.busy = text.trim() }
    }
}
