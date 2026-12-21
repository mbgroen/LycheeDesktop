import QtQuick
import "../../common/qml"

// Backup: your home folder to a USB drive, and back.
SettingsPage {
    id: page
    readonly property var bk: boot.backup
    // the chosen drive in the list of Drives, to eject it
    readonly property var plugged: bk.connected ? drives.drives.find(d => d.device === bk.disk) : undefined
    readonly property bool working: boot.busy !== "" || drives.busy.id !== undefined
    property bool confirmRestore: false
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
        hint: boot.drives.length === 0 && !bk.drive ? qsTr("Connect a USB stick or disk. It is not the drive the Pi starts from.")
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
            ? qsTr("Bring back the files from the backup? Files that are newer on the Pi are kept, and nothing is removed.")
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
    Text {
        width: parent.width
        topPadding: 14
        wrapMode: Text.WordWrap
        text: qsTr("This does not copy the system or your apps. Raspberry Pi's SD Card Copier can copy the whole card to another drive.")
        font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
    }
}
