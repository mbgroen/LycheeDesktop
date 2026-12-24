import QtQuick
import Quickshell
import Quickshell.Io

// The screens: when one is plugged in or removed, apps/common/screens.py puts the arrangement
// of these screens back or chooses one, and the key for screens goes to the next arrangement.
//
// Testing:  qs -p <folder> ipc call screens next     (or status)
Scope {
    id: root

    required property var keys          // LaptopKeys.qml: show()
    readonly property string helper: Theme.lycheeDir + "/apps/common/screens.py"
    // Not in the test window: a pretend screen there is not a set to remember
    readonly property bool active: !Quickshell.env("LYCHEE_TEST") || Quickshell.env("LYCHEE_SCREENS") === "1"

    // Also when a screen is turned on or off: with the lid (Sleep.qml), or in Settings
    readonly property string connected: Quickshell.screens.map(s => s.name).sort().join(" ")
    onConnectedChanged: soon.restart()
    Component.onCompleted: soon.restart()
    // Not at once: a dock brings its screens one by one, and kanshi goes first
    Timer { id: soon; interval: 700; onTriggered: { if (!root.active) return; if (settle.running) root.again = true; else settle.running = true; } }
    property bool again: false
    Process {
        id: settle
        command: ["python3", "-B", root.helper, "settle"]
        onExited: { if (root.again) { root.again = false; soon.restart(); } }
    }

    Process {
        id: next
        command: ["python3", "-B", root.helper, "next"]
        stdout: StdioCollector {
            onStreamFinished: {
                let now;
                try { now = JSON.parse(text); } catch (e) { return; }
                const only = now.screen === "own" ? I18n.tr("Built-in screen") : now.screen;
                root.keys.show(now.kind === "mirror" ? Icons.screenMirror : now.kind === "extend" ? Icons.screens : Icons.screen,
                    now.kind === "extend" ? I18n.tr("Screens side by side")
                    : now.kind === "mirror" ? I18n.tr("The same on every screen")
                    : now.kind === "one" ? I18n.tr("No other screen")
                    : now.kind === "failed" ? I18n.tr("That did not work")
                    : only ? I18n.tr("Only this screen") : I18n.tr("Only the other screens"), -1, now.kind === "failed" ? "" : only);
            }
        }
    }
    IpcHandler {
        target: "screens"
        function next(): void { if (!next.running) next.running = true; }
        function status(): string { return root.connected + " | main " + (ShellState.mainScreen?.name ?? ""); }
    }
}
