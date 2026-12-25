import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// The whole system on another disk that the computer can start from.
SettingsPage {
    id: page
    readonly property bool working: tasks.what !== "" && tasks.what !== "drive"
    readonly property bool copying: tasks.what === "copy"
    readonly property bool pi: computer.has.kind === "pi"
    property string target: ""        // the disk to copy to
    readonly property var disk: system.targets.find(t => t.value === target)
    property string use: "same"       // for this computer, or for a second one
    property bool confirm: false
    onDiskChanged: if (!disk) page.confirm = false      // it was taken out
    onConfirmChanged: secret.text = ""             // a password never stays in a field

    component Small: Text {
        width: parent.width
        wrapMode: Text.WordWrap
        font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.muted
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }

    Small {
        bottomPadding: 14
        text: qsTr("Copies the system, your apps and all files to another disk that the computer can start from. For example to move to a larger or faster disk, or to have a spare one.")
    }
    Rectangle {      // this system cannot be copied, and why
        visible: system.system.problem !== ""
        width: parent.width
        height: visible ? why.implicitHeight + 24 : 0
        radius: 12
        color: theme.soft
        Text {
            id: why
            x: 14; width: parent.width - 28; anchors.verticalCenter: parent.verticalCenter
            wrapMode: Text.WordWrap
            text: system.system.problem
            font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); font.weight: Font.DemiBold; color: theme.dark
            Accessible.role: Accessible.StaticText
            Accessible.name: text
        }
    }
    Column {
        visible: !system.system.loading && system.system.problem === ""
        width: parent.width

        // ---- while it copies ---------------------------------------------------
        Setting {
            visible: page.copying
            title: system.stage === "system" ? qsTr("Copying the system… %1 %").arg(tasks.percent)
                 : system.stage === "boot" || system.stage === "check" ? qsTr("Almost done: writing the last data and checking the copy…")
                 : qsTr("Getting the disk ready…")
            hint: qsTr("Keep this window open. You can go on working, but new changes may not be in the copy.")
            Column {
                spacing: 10
                ProgressBar { width: 200; value: tasks.percent / 100 }
                Btn { anchors.right: parent.right; label: qsTr("Stop"); onClicked: system.stop() }
            }
        }
        Setting {
            visible: system.ready !== "" && !page.copying
            title: qsTr("The copy is ready.")
            hint: (!page.pi ? qsTr("To start from it, restart and open the start menu of the computer itself, often with F12, F11, F8 or Esc, and choose the disk there. In another computer it starts by itself when it is the only disk.")
                 : system.ready === "sd" ? qsTr("A computer that looks at the SD card first starts from the copy at the next restart. Take the card out if you do not want that.")
                 : qsTr("To start from it, choose the SSD or USB drive under Try first in Settings → Startup and restart, or switch the computer off and take the SD card out."))
        }

        // ---- to which disk -----------------------------------------------------
        Text {
            topPadding: 10; bottomPadding: 8
            text: qsTr("Copy to")
            font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink
        }
        Small {
            visible: system.targets.length === 0
            bottomPadding: 10
            text: qsTr("Connect an SSD, a USB drive or a memory card of at least %1.").arg(system.system.need)
        }
        Column {
            width: parent.width
            spacing: 8
            Repeater {
                model: system.targets
                delegate: DiskRow {
                    required property var modelData
                    width: parent.width
                    disk: modelData
                    chosen: page.target === modelData.value
                    busy: page.working
                    problem: modelData.small ? qsTr("Too small: your system needs a disk of at least %1.").arg(system.system.need) : ""
                    onPicked: { page.target = modelData.value; page.confirm = false; }
                }
            }
        }

        // ---- for which computer ------------------------------------------------
        Setting {
            visible: page.disk !== undefined && !page.copying
            title: qsTr("Use the copy in")
            hint: page.use === "same"
                ? qsTr("The copy takes the place of this system, or is a spare one. Do not use both on the same network at the same time.")
                : qsTr("The copy gets an identity of its own on the network, and VPN connections do not start by themselves. Give the second computer another name in Settings → Network.")
            Seg {
                width: Math.max(300, implicitWidth)
                options: [{ value: "same", label: qsTr("This computer") }, { value: "second", label: qsTr("A second one") }]
                value: page.use
                onPicked: (v) => { if (!page.working) page.use = v }
            }
        }
        Item {
            visible: page.disk !== undefined && !page.confirm && !page.copying
            width: parent.width; height: visible ? 58 : 0
            Btn {
                anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 8 }
                opacity: page.working ? 0.5 : 1
                primary: true
                label: qsTr("Copy…")
                onClicked: if (!page.working) { page.confirm = true; secret.forceActiveFocus(); }
            }
        }

        // ---- really? -----------------------------------------------------------
        Setting {
            id: sure
            visible: page.confirm && page.disk !== undefined
            title: page.disk ? qsTr("Erase %1?").arg(page.disk.full + " (" + page.disk.size + ")") : ""
            hint: (page.disk && page.disk.holds ? qsTr("On it now: %1.").arg(page.disk.holds) + " " : "")
                  + qsTr("Everything on this disk is lost and cannot be brought back. Type your password to go on.")
            function go() {
                if (page.working || secret.text === "" || !page.disk) return;
                const word = secret.text;
                page.confirm = false;
                system.copy(page.target, page.use === "second", word);
            }
            Column {
                spacing: 8
                TextField {
                    id: secret
                    width: 260; height: 36
                    echoMode: TextInput.Password
                    placeholderText: qsTr("Your password")
                    Accessible.name: placeholderText
                    font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.ink
                    placeholderTextColor: theme.muted
                    background: Rectangle { radius: 11; color: theme.field; border.width: secret.activeFocus ? 2 : 0; border.color: theme.accent }
                    onAccepted: sure.go()
                }
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    Btn { label: qsTr("Cancel"); onClicked: page.confirm = false }
                    Btn { primary: true; opacity: secret.text === "" || page.working ? 0.5 : 1; label: qsTr("Erase and copy"); onClicked: sure.go() }
                }
            }
        }
    }
}
