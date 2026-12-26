pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Whether a VPN is connected (NetworkManager): the shield in the top bar. Connecting is in
// Settings → VPN (apps/settings/vpn.py). nmcli tells when something changes; then we look.
//
// For testing without one: LYCHEE_VPN="Name"
Singleton {
    id: root

    readonly property string simulated: Quickshell.env("LYCHEE_VPN") || ""
    property var names: []
    readonly property string name: simulated || names.join(", ")
    readonly property bool connected: name !== ""

    Process {
        id: watch
        running: root.simulated === ""
        command: ["setpriv", "--pdeathsig", "TERM", "nmcli", "monitor"]      // it ends with the shell, also when that is killed
        stdout: SplitParser { onRead: soon.restart() }
        onExited: again.start()
    }
    Timer { id: again; interval: 30000; onTriggered: { watch.running = true; soon.restart(); } }
    Timer { id: soon; interval: 300; running: root.simulated === ""; onTriggered: look.running = true }
    Process {
        id: look
        command: ["nmcli", "-t", "-f", "TYPE,STATE,NAME", "connection", "show", "--active"]
        stdout: StdioCollector {
            onStreamFinished: root.names = text.split("\n").map(l => l.match(/^(?:vpn|wireguard):activated:(.+)$/))
                .filter(m => m).map(m => m[1].replace(/\\(.)/g, "$1"))
        }
    }
}
