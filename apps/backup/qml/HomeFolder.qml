import QtQuick
import "../../common/qml"

// Your home folder to another drive, and back.
SettingsPage {
    id: page
    readonly property var state: home.state
    readonly property bool working: tasks.what !== "" && tasks.what !== "drive"     // asking about a drive is quick
    property bool confirm: false

    Setting {
        title: qsTr("Backup drive")
        hint: home.drives.length === 0 && !page.state.drive ? qsTr("Connect a USB stick or disk, or use a second disk in the computer. The disk the computer starts from cannot be chosen.")
            : page.state.drive && !page.state.connected ? qsTr("%1 is not connected.").arg(page.state.label)
            : qsTr("Your home folder goes into the folder “Lychee backup” on it.") + (page.state.free ? " " + page.state.free + "." : "")
              + (page.state.internal ? " " + qsTr("This disk is inside the computer: if the computer breaks or is stolen, the backup is lost too.") : "")
        Column {
            spacing: 8
            Choice {
                visible: home.drives.length > 0
                width: 260
                options: home.drives
                value: page.state.connected ? page.state.drive : ""
                placeholder: qsTr("Choose a drive")
                busy: page.working
                onPicked: (v) => { page.confirm = false; home.choose(v); }
            }
            Btn {
                anchors.right: parent.right
                visible: page.state.connected && !page.state.internal
                opacity: page.working ? 0.5 : 1
                label: qsTr("Eject")
                onClicked: if (!page.working) home.eject()
            }
        }
    }
    Setting {
        title: qsTr("Last backup")
        hint: tasks.what === "backup" ? qsTr("Backing up… %1 %").arg(tasks.percent)
            : qsTr("Copies your home folder. Files you removed are also removed from the backup; temporary files are skipped.")
        Column {
            spacing: 8
            Text {
                anchors.right: parent.right
                text: page.state.last || qsTr("Never")
                font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink
            }
            ProgressBar { visible: tasks.what === "backup"; width: 200; value: tasks.percent / 100 }
            Btn {
                anchors.right: parent.right
                visible: page.state.connected && tasks.what !== "backup"
                opacity: page.working ? 0.5 : 1
                primary: true
                label: qsTr("Back up now")
                onClicked: if (!page.working) home.backUp()
            }
        }
    }
    Setting {
        visible: page.state.connected && page.state.hasBackup
        title: qsTr("Restore")
        hint: page.confirm
            ? qsTr("Bring back the files from the backup? Files that are newer on the computer are kept, and nothing is removed.")
            : tasks.what === "restore" ? qsTr("Restoring… %1 %").arg(tasks.percent)
            : qsTr("Bring back files from the backup on this drive.")
        Row {
            spacing: 8
            ProgressBar { visible: tasks.what === "restore"; width: 200; value: tasks.percent / 100 }
            Btn { visible: page.confirm; label: qsTr("Cancel"); onClicked: page.confirm = false }
            Btn {
                visible: tasks.what !== "restore"
                opacity: page.working ? 0.5 : 1
                primary: page.confirm
                label: page.confirm ? qsTr("Restore") : qsTr("Restore…")
                onClicked: {
                    if (page.working) return;
                    if (page.confirm) { page.confirm = false; home.restore(); }
                    else page.confirm = true;
                }
            }
        }
    }
}
