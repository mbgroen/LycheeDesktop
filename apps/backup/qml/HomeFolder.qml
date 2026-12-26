import QtQuick
import "../../common/qml"

// Your files (the home folder) to another drive, and back. One step at a time:
// connect a disk, choose it, back up.
SettingsPage {
    id: page
    readonly property var state: home.state
    readonly property bool working: tasks.what !== "" && tasks.what !== "drive"     // asking about a drive is quick
    property bool confirm: false
    property bool changing: false                    // choosing another disk than the chosen one
    readonly property bool choosing: !state.connected || changing
    readonly property string why: qsTr("A backup on another disk keeps your files safe when this computer breaks or is lost, or when you remove something by mistake.")
    readonly property string away: state.drive && !state.connected
        ? qsTr("%1 is not connected.").arg(state.label) + (state.last ? " " + qsTr("Last backup: %1.").arg(state.last) : "") : ""

    function choose(value) {
        confirm = false;
        changing = false;
        home.choose(value);
        Qt.callLater(() => backUpButton.forceActiveFocus());
    }

    component Small: Text {
        width: parent ? parent.width : implicitWidth
        wrapMode: Text.WordWrap
        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }

    // ---- no disk yet -----------------------------------------------------------
    ConnectCard {
        visible: page.choosing && home.drives.length === 0
        title: page.away ? qsTr("Connect your backup disk") : qsTr("Connect a USB disk")
        text: (page.away || page.why) + "\n\n" + qsTr("Connect a USB stick or disk, or use a second disk in the computer. The disk the computer starts from cannot be chosen.")
    }

    // ---- which disk ------------------------------------------------------------
    Column {
        visible: page.choosing && home.drives.length > 0
        width: parent.width
        spacing: 8
        Step { text: qsTr("Step 1: choose a disk") }
        Small { text: page.why; bottomPadding: 6 }
        Small { visible: page.away !== ""; text: page.away; bottomPadding: 6 }
        Repeater {
            model: home.drives
            delegate: DiskRow {
                required property var modelData
                width: parent.width
                contents: false
                disk: modelData
                chosen: page.state.connected && page.state.drive === modelData.value
                busy: page.working
                onPicked: page.choose(modelData.value)
            }
        }
        Btn { visible: page.changing; label: qsTr("Cancel"); onClicked: page.changing = false }
    }

    // ---- the chosen disk -------------------------------------------------------
    Column {
        visible: !page.choosing
        width: parent.width

        Rectangle {
            width: parent.width
            height: card.implicitHeight + 32
            radius: theme.radiusCard
            color: theme.subtle
            border.color: theme.line
            Column {
                id: card
                x: 16; y: 16
                width: parent.width - 32
                spacing: 10
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: page.state.label
                    font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
                    Accessible.role: Accessible.Heading
                    Accessible.name: text
                }
                ProgressBar { visible: tasks.what !== "backup" && page.state.fraction >= 0; width: parent.width; value: page.state.fraction }
                ProgressBar { visible: tasks.what === "backup"; width: parent.width; value: tasks.percent / 100 }
                Small {
                    text: tasks.what === "backup" ? qsTr("Backing up… %1 %").arg(tasks.percent)
                        : (page.state.free ? page.state.free + ". " : "") + qsTr("Your files go into the folder “Lychee backup” on it.")
                          + (page.state.internal ? " " + qsTr("This disk is inside the computer: if the computer breaks or is stolen, the backup is lost too.") : "")
                }
                Btn {
                    id: backUpButton
                    visible: tasks.what !== "backup"
                    opacity: page.working ? 0.5 : 1
                    primary: true
                    label: qsTr("Back up now")
                    onClicked: if (!page.working) home.backUp()
                }
            }
        }

        Setting {
            title: qsTr("Last backup")
            hint: qsTr("Copies your documents, pictures, music and app settings. Files you removed are also removed from the backup; temporary files are skipped.")
            Text {
                text: page.state.last || qsTr("Never")
                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
            }
        }
        Setting {
            visible: page.state.hasBackup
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
        Setting {
            visible: !page.state.internal || home.drives.length > 1
            title: qsTr("Backup drive")
            Row {
                spacing: 8
                Btn {
                    visible: home.drives.length > 1
                    opacity: page.working ? 0.5 : 1
                    label: qsTr("Choose another disk…")
                    onClicked: if (!page.working) { page.confirm = false; page.changing = true; }
                }
                Btn {
                    visible: !page.state.internal
                    opacity: page.working ? 0.5 : 1
                    label: qsTr("Eject")
                    onClicked: if (!page.working) home.eject()
                }
            }
        }
    }
}
