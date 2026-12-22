import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// Backup: your home folder to a USB drive, and back; and the whole system to another disk.
SettingsPage {
    id: page
    readonly property var bk: boot.backup
    // the chosen drive in the list of Drives, to eject it
    readonly property var plugged: bk.connected ? drives.drives.find(d => d.device === bk.disk) : undefined
    readonly property bool working: boot.busy !== "" || drives.busy.id !== undefined
    property bool confirmRestore: false
    property string target: ""        // the disk to copy the system to
    readonly property var targetDisk: boot.targets.find(t => t.value === target)
    property bool confirmCopy: false
    onTargetDiskChanged: if (!targetDisk) confirmCopy = false      // it was taken out
    onConfirmCopyChanged: secret.text = ""                         // a password never stays in a field
    Component.onCompleted: { boot.refreshDrives(); drives.open(); }
    Connections { target: drives; function onRead() { boot.refreshDrives() } }   // one was plugged in or taken out

    component Bar: Rectangle {
        property real value: 0
        height: 6; radius: 3; color: theme.field
        Rectangle { width: parent.width * Math.max(0, Math.min(1, parent.value)); height: parent.height; radius: 3; color: theme.accent }
    }
    component Value: Text {
        font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink
        horizontalAlignment: Text.AlignRight
    }

    Setting {
        title: qsTr("Backup drive")
        hint: boot.drives.length === 0 && !bk.drive ? qsTr("Connect a USB stick or disk. It is not the drive the computer starts from.")
            : bk.drive && !bk.connected ? qsTr("%1 is not connected.").arg(bk.label)
            : qsTr("Your home folder goes into the folder “Lychee backup” on it.") + (bk.free ? " " + bk.free + "." : "")
        Column {
            spacing: 8
            Choice {
                visible: boot.drives.length > 0
                width: 260
                options: boot.drives
                value: bk.connected ? bk.drive : ""
                placeholder: qsTr("Choose a drive")
                busy: boot.busy !== ""
                onPicked: (v) => boot.chooseDrive(v)
            }
            Btn {
                anchors.right: parent.right
                visible: page.plugged !== undefined
                opacity: page.working ? 0.5 : 1
                label: qsTr("Eject")
                onClicked: if (!page.working) drives.eject(page.plugged.id)
            }
        }
    }
    Setting {
        title: qsTr("Last backup")
        hint: boot.busy === "backup" ? qsTr("Backing up… %1 %").arg(boot.progress)
            : qsTr("Copies your home folder. Files you removed are also removed from the backup; temporary files are skipped.")
        Column {
            spacing: 8
            Value { anchors.right: parent.right; text: bk.last || qsTr("Never") }
            Bar { visible: boot.busy === "backup"; width: 200; value: boot.progress / 100 }
            Btn {
                anchors.right: parent.right
                visible: bk.connected && boot.busy !== "backup"
                opacity: boot.busy !== "" ? 0.5 : 1
                primary: true
                label: qsTr("Back up now")
                onClicked: if (!page.working) boot.backUp()
            }
        }
    }
    Setting {
        visible: bk.connected && bk.hasBackup
        title: qsTr("Restore")
        hint: page.confirmRestore
            ? qsTr("Bring back the files from the backup? Files that are newer on the computer are kept, and nothing is removed.")
            : boot.busy === "restore" ? qsTr("Restoring… %1 %").arg(boot.progress)
            : qsTr("Bring back files from the backup on this drive.")
        Row {
            spacing: 8
            Btn { visible: page.confirmRestore; label: qsTr("Cancel"); onClicked: page.confirmRestore = false }
            Btn {
                visible: boot.busy !== "restore"
                opacity: boot.busy !== "" ? 0.5 : 1
                primary: page.confirmRestore
                label: page.confirmRestore ? qsTr("Restore") : qsTr("Restore…")
                onClicked: {
                    if (page.working) return;
                    if (page.confirmRestore) { page.confirmRestore = false; boot.restore(); }
                    else page.confirmRestore = true;
                }
            }
        }
    }

    // ---- the whole system ------------------------------------------------------
    // So far only for how a Raspberry Pi starts (session/lychee-copy)
    Text {
        visible: computer.has.kind === "pi"
        topPadding: 18
        bottomPadding: 2
        text: qsTr("Whole system")
        font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); font.weight: Font.Bold
        font.capitalization: Font.AllUppercase; font.letterSpacing: 0.6
        color: theme.muted
    }
    Setting {
        visible: computer.has.kind === "pi"
        title: qsTr("Copy to an SSD or USB drive")
        hint: boot.busy === "copy"
              ? (boot.copying.stage === "system" ? qsTr("Copying the system… %1 %.").arg(boot.progress)
                 : boot.copying.stage === "boot" || boot.copying.stage === "check" ? qsTr("Almost done: writing the last data and checking the copy…")
                 : qsTr("Getting the disk ready…")) + " " + qsTr("Keep Settings open. You can go on working, but new changes may not be in the copy.")
            : boot.copying.result === "done" ? qsTr("The copy is ready. To start from it, choose the SSD or USB drive under Try first in Startup and restart, or switch the computer off and take the SD card out.")
            : boot.targets.length === 0 ? qsTr("The system, your apps and all files, on a disk the computer can start from. Connect an SSD or USB drive.")
            : qsTr("The system, your apps and all files, on a disk the computer can start from. Everything that is on that disk now is erased.")
        Column {
            spacing: 8
            Choice {
                visible: boot.targets.length > 0 && boot.busy !== "copy"
                width: 260
                name: qsTr("Copy to")
                options: boot.targets
                value: page.targetDisk ? page.target : ""
                placeholder: qsTr("Choose a disk")
                busy: page.working
                onPicked: (v) => { page.target = v; page.confirmCopy = false; }
            }
            Bar { visible: boot.busy === "copy"; width: 200; value: boot.progress / 100 }
            Btn {
                anchors.right: parent.right
                visible: boot.busy === "copy"
                label: qsTr("Stop")
                onClicked: boot.stopCopy()
            }
            Btn {
                anchors.right: parent.right
                visible: page.targetDisk !== undefined && !page.confirmCopy && boot.busy !== "copy"
                opacity: page.working ? 0.5 : 1
                label: qsTr("Copy…")
                onClicked: if (!page.working) { page.confirmCopy = true; secret.forceActiveFocus(); }
            }
        }
    }
    Setting {
        visible: page.confirmCopy && page.targetDisk !== undefined
        title: page.targetDisk ? qsTr("Erase %1?").arg(page.targetDisk.label) : ""
        hint: (page.targetDisk && page.targetDisk.holds ? qsTr("On it now: %1.").arg(page.targetDisk.holds) + " " : "")
              + qsTr("Everything on this disk is lost and cannot be brought back. Type your password to go on.")
        Column {
            spacing: 8
            function go() {
                if (page.working || secret.text === "") return;
                const word = secret.text;
                page.confirmCopy = false;
                boot.copySystem(page.target, word);
            }
            id: confirm
            TextField {
                id: secret
                width: 260; height: 36
                echoMode: TextInput.Password
                placeholderText: qsTr("Your password")
                Accessible.name: placeholderText
                font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.ink
                placeholderTextColor: theme.muted
                background: Rectangle { radius: 11; color: theme.field; border.width: secret.activeFocus ? 2 : 0; border.color: theme.accent }
                onAccepted: confirm.go()
            }
            Row {
                anchors.right: parent.right
                spacing: 8
                Btn { label: qsTr("Cancel"); onClicked: page.confirmCopy = false }
                Btn { primary: true; opacity: secret.text === "" || page.working ? 0.5 : 1; label: qsTr("Erase and copy"); onClicked: confirm.go() }
            }
        }
    }
}
