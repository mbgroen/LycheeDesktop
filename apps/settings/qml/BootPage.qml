import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// Boot and storage: what the Pi starts from, the bootloader, the disks and a
// backup of your home folder to a USB drive.
SettingsPage {
    id: page
    readonly property var s: boot.state
    readonly property var fw: boot.firmware
    readonly property var bk: boot.backup
    property bool confirmRestore: false
    Component.onCompleted: boot.refresh()

    component Heading: Text {
        topPadding: 18
        bottomPadding: 2
        font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); font.weight: Font.Bold
        font.capitalization: Font.AllUppercase; font.letterSpacing: 0.6
        color: theme.muted
    }
    component Value: Text {
        font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink
        horizontalAlignment: Text.AlignRight
    }
    component Bar: Rectangle {
        property real value: 0
        height: 6; radius: 3; color: theme.field
        Rectangle { width: parent.width * Math.max(0, Math.min(1, parent.value)); height: parent.height; radius: 3; color: theme.accent }
    }

    // ---- starting -----------------------------------------------------------
    Heading { text: qsTr("Starting") }
    Setting {
        title: qsTr("Starts from")
        hint: fw.loading ? qsTr("Checking…")
            : fw.orderList && fw.orderList.length ? qsTr("The order it tries: %1.").arg(fw.orderList.join(" → ")) : ""
        Value { text: s.runsFrom || s.startedFrom || "—" }
    }
    Setting {
        title: qsTr("Try first")
        hint: boot.busy === "order" ? qsTr("Writing the new order to the bootloader… This takes a few seconds.")
              : (fw.pendingList && fw.pendingList.length
               ? qsTr("From the next restart: %1.").arg(fw.pendingList.join(" → ")) + " " : "")
              + qsTr("Works from the next restart. When the first one has no system on it, the Pi starts from the next one, so the other drive stays a fallback.")
        Seg {
            width: 300
            opacity: boot.busy === "order" || fw.loading ? 0.5 : 1
            options: [{ value: "sd", label: qsTr("SD card") },
                      { value: "usb", label: s.pi5 ? qsTr("SSD or USB drive") : qsTr("USB drive") }]
            value: fw.pendingChoice || fw.choice || ""
            onPicked: (v) => { if (boot.busy === "" && !fw.loading) boot.setOrder(v) }
        }
    }

    // ---- the bootloader -------------------------------------------------------
    Heading { text: qsTr("Bootloader") }
    Setting {
        title: qsTr("Bootloader (EEPROM)")
        hint: fw.loading ? qsTr("Checking for updates…")
            : fw.written ? qsTr("A change is written to the bootloader and works when the Pi starts again.")
            : fw.pending ? qsTr("A change to the bootloader is installed when the Pi starts again. Do not switch it off while it starts.")
            : fw.available ? qsTr("A newer version is ready: %1.").arg(fw.latest)
            : qsTr("This is the newest version.")
        Value { text: fw.current || "—" }
    }
    Setting {
        // a Pi 5 writes the bootloader at once: then there is nothing left to cancel
        visible: !fw.loading && ((fw.pending && !fw.written) || (fw.available && !fw.pending))
        title: fw.pending ? qsTr("Waiting for the next restart") : qsTr("Update the bootloader")
        hint: fw.pending ? qsTr("Cancel also cancels a new boot order that is waiting.")
                         : qsTr("Your settings, like the boot order, are kept.")
        Btn {
            opacity: boot.busy === "firmware" ? 0.5 : 1
            primary: !fw.pending
            label: fw.pending ? qsTr("Cancel") : qsTr("Install at next restart")
            onClicked: if (boot.busy === "") { fw.pending ? boot.cancelFirmware() : boot.installFirmware() }
        }
    }

    // ---- disks -----------------------------------------------------------------
    Heading { text: qsTr("Storage") }
    Repeater {
        model: boot.disks
        delegate: Item {
            required property var modelData
            width: parent.width
            implicitHeight: diskColumn.implicitHeight + 24
            Column {
                id: diskColumn
                y: 12
                width: parent.width
                spacing: 8
                Row {
                    spacing: 8
                    Text { text: modelData.title; font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink }
                    Text { text: modelData.size; font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.muted }
                    Rectangle {
                        visible: modelData.system
                        width: sysText.implicitWidth + 14; height: 20; radius: 10; color: theme.soft
                        anchors.verticalCenter: parent.verticalCenter
                        Text { id: sysText; anchors.centerIn: parent; text: qsTr("System"); font.family: "Inter"; font.pixelSize: Math.round(11 * theme.textScale); font.weight: Font.DemiBold; color: theme.dark }
                    }
                }
                Repeater {
                    model: modelData.parts
                    delegate: Item {
                        required property var modelData
                        width: diskColumn.width
                        height: 34
                        Text {
                            id: partName
                            width: 200
                            elide: Text.ElideRight
                            text: modelData.name + (modelData.fstype ? "  ·  " + modelData.fstype : "")
                            font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.ink
                        }
                        Text {
                            anchors.top: partName.bottom
                            anchors.topMargin: 1
                            width: 200
                            elide: Text.ElideRight
                            text: modelData.mount || qsTr("not in use")
                            font.family: "Inter"; font.pixelSize: Math.round(11 * theme.textScale); color: theme.muted
                        }
                        Bar {
                            visible: modelData.fraction >= 0
                            anchors.left: partName.right
                            anchors.leftMargin: 16
                            anchors.right: usage.left
                            anchors.rightMargin: 16
                            anchors.verticalCenter: parent.verticalCenter
                            value: modelData.fraction
                        }
                        Text {
                            id: usage
                            width: 170
                            horizontalAlignment: Text.AlignRight
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.usage || modelData.size
                            font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
                        }
                    }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: theme.line }
        }
    }
    Text {
        width: parent.width
        topPadding: 10
        wrapMode: Text.WordWrap
        text: qsTr("Copying this SD card to an SSD is not in Lychee yet. Raspberry Pi's SD Card Copier or rpi-clone can do it.")
        font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
    }

    // ---- backup ----------------------------------------------------------------
    Heading { text: qsTr("Backup") }
    Setting {
        title: qsTr("Backup drive")
        hint: boot.drives.length === 0 && !bk.drive ? qsTr("Connect a USB stick or disk. It is not the drive the Pi starts from.")
            : bk.drive && !bk.connected ? qsTr("%1 is not connected.").arg(bk.label)
            : qsTr("Your home folder goes into the folder “Lychee backup” on it.") + (bk.free ? " " + bk.free + "." : "")
        Choice {
            visible: boot.drives.length > 0
            width: 260
            options: boot.drives
            value: bk.connected ? bk.drive : ""
            busy: boot.busy !== ""
            onPicked: (v) => boot.chooseDrive(v)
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
                onClicked: if (boot.busy === "") boot.backUp()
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
                    if (boot.busy !== "") return;
                    if (page.confirmRestore) { page.confirmRestore = false; boot.restore(); }
                    else page.confirmRestore = true;
                }
            }
        }
    }
}
