//@ pragma IconTheme PiXtrix
import QtQuick
import Quickshell

// For tools/app-icons-test.sh: an app that is installed while the shell runs gets
// its own icon, and apps without one a coloured tile with their letter.
ShellRoot {
    FloatingWindow {
        implicitWidth: 420; implicitHeight: 90
        Rectangle {
            id: row
            width: 420; height: 90; color: Theme.ink
            Row {
                anchors.centerIn: parent; spacing: 16
                AppIcon { id: late; size: 64; desktopId: "late"; systemIcon: "lychee-late"; label: "Late" }
                Repeater {
                    model: ["Arduino", "Contacts", "GIMP", "Zebra"]
                    AppIcon { required property string modelData; size: 64; desktopId: modelData; label: modelData }
                }
            }
        }
    }
    function say(step) { console.log("ICONTEST", step, "files=" + Object.keys(Apps.iconFiles).length, "late=" + Apps.iconFiles["lychee-late"], "entry=" + (DesktopEntries.byId("late") !== null), "qt=[" + Quickshell.iconPath("lychee-late", true) + "] shown=[" + late.systemPath + "]"); }
    Timer { interval: 2000; running: true; onTriggered: { say("before"); Quickshell.execDetached(["sh", Quickshell.env("LYCHEE_INSTALL")]); } }
    Timer {
        interval: 6000; running: true
        onTriggered: { say("after"); row.grabToImage(r => { r.saveToFile(Quickshell.env("LYCHEE_OUT") + "/app-icons.png"); Qt.quit(); }); }
    }
}
