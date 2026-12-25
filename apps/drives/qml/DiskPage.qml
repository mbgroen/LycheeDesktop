import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// One disk: how it is divided, what is on each partition, and what you can do with it.
// Only a drive that the system does not use has an id, and buttons. A built-in one
// cannot be ejected.
SettingsPage {
    id: page

    property var disk
    readonly property bool mine: disk.id !== ""
    readonly property bool working: drives.busy.id !== undefined
    readonly property string doing: mine && drives.busy.id === disk.id ? drives.busy.what : ""
    property bool formatting: false      // the form is open
    property string fstype: "exfat"
    property string renaming: ""         // the partition whose name is being changed

    // Another drive, also one that takes the place of this one: nothing stays open
    readonly property string which: disk.device + disk.id
    onWhichChanged: { formatting = false; renaming = ""; contentY = 0; }

    Connections {
        target: drives
        function onDone(what, _text) {
            if (what === "format") page.formatting = false;
            if (what === "rename") page.renaming = "";
        }
    }

    component Small: Text {
        width: parent ? parent.width : implicitWidth
        wrapMode: Text.WordWrap
        font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    component Field: TextField {
        id: field
        height: Math.round(36 * Math.max(1, theme.textScale))
        placeholderText: qsTr("Name of the drive")
        Accessible.name: placeholderText
        font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.ink
        placeholderTextColor: theme.muted
        background: Rectangle { radius: 11; color: theme.field; border.width: field.activeFocus ? 2 : 0; border.color: theme.accent }
    }

    // ---- what you can do with the whole drive ------------------------------------
    Item {
        width: parent.width
        height: Math.max(advice.implicitHeight, buttons.height) + 14
        Small {
            id: advice
            anchors { left: parent.left; right: buttons.left; rightMargin: page.mine ? 16 : 0 }
            width: undefined
            text: page.doing === "format" ? qsTr("Formatting…")
                : page.doing === "eject" ? qsTr("Writing the last files…")
                : page.disk.internal ? qsTr("This disk is built into the computer. Formatting it erases everything on it, also another system such as Windows. You may be asked for your password.")
                : page.mine ? qsTr("Eject a drive before you take it out, so everything is written to it.")
                : page.disk.system ? qsTr("The computer runs from this disk, so here you can only look at it.")
                : qsTr("This disk is built in or in use by the system, so here you can only look at it.")
        }
        Row {
            id: buttons
            visible: page.mine
            width: visible ? implicitWidth : 0
            anchors.right: parent.right
            spacing: 8
            opacity: page.working ? 0.5 : 1
            Btn {
                id: formatButton
                objectName: "format"
                visible: !page.disk.readOnly && !page.formatting && drives.formats.length > 0
                label: qsTr("Format…")
                onClicked: if (!page.working) {
                    page.renaming = "";
                    page.fstype = drives.formats[0];
                    newName.text = "";
                    page.formatting = true;
                    kinds.forceActiveFocus();
                }
            }
            Btn { objectName: "eject"; visible: page.disk.internal !== true; label: qsTr("Eject"); onClicked: if (!page.working) drives.eject(page.disk.id) }
        }
    }

    // ---- formatting: a form, so it never happens with one click --------------------
    Item {
        visible: page.formatting && page.mine
        width: parent.width
        height: visible ? form.implicitHeight + 46 : 0
        Rectangle {
            width: parent.width
            height: form.implicitHeight + 32
            radius: 14
            color: theme.subtle
            border.color: theme.line
            Column {
                id: form
                x: 16; y: 16
                width: parent.width - 32
                spacing: 12
                function close() { page.formatting = false; formatButton.forceActiveFocus(); }
                Keys.onEscapePressed: if (!page.working) close()
                Seg {
                    id: kinds
                    objectName: "kinds"
                    name: qsTr("Kind of file system")
                    width: parent.width
                    options: drives.formats.map(f => ({ value: f, label: ({ exfat: "exFAT", vfat: "FAT32", ext4: "ext4" })[f] }))
                    value: page.fstype
                    onPicked: (v) => { if (!page.working) page.fstype = v }
                }
                Small {
                    text: page.fstype === "exfat" ? qsTr("Works on Windows, Mac and Linux. The best choice for most drives.")
                        : page.fstype === "vfat" ? qsTr("Works on almost everything, also old devices. No files larger than 4 GB.")
                        : qsTr("Only for Linux, such as this computer. Best for a drive that stays connected.")
                }
                Field {
                    id: newName
                    objectName: "newName"
                    width: 280
                    enabled: !page.working
                    maximumLength: drives.longestName(page.fstype)
                }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: qsTr("Erase %1?").arg(page.disk.title + " (" + page.disk.size + ")")
                    font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                }
                Small {
                    text: {
                        const on = page.disk.parts.map(p => p.name + " (" + p.size + ")").join(", ");
                        return (on ? qsTr("On it now: %1.").arg(on) + " " : "") + qsTr("Everything on this drive is lost and cannot be brought back.");
                    }
                }
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    opacity: page.working ? 0.5 : 1
                    Btn { label: qsTr("Cancel"); onClicked: if (!page.working) form.close() }
                    Btn {
                        objectName: "erase"
                        primary: true
                        label: page.doing === "format" ? qsTr("Formatting…") : qsTr("Erase and format")
                        onClicked: if (!page.working) drives.format(page.disk.id, page.fstype, newName.text)
                    }
                }
            }
        }
    }

    // ---- how it is divided -----------------------------------------------------------
    Item {
        visible: page.disk.parts.length > 1
        width: parent.width
        height: visible ? 34 : 0
        Row {
            id: map
            width: parent.width; height: 18
            spacing: 3
            readonly property real room: width - (page.disk.parts.length - 1) * spacing
            // Small partitions stay visible; the others share what is left
            readonly property var shares: {
                const s = page.disk.parts.map(p => Math.max(0.02, p.share)), total = s.reduce((a, b) => a + b, 0);
                return s.map(x => x / Math.max(1, total));
            }
            Repeater {
                model: page.disk.parts.length
                delegate: Rectangle {
                    required property int index
                    readonly property var part: page.disk.parts[index] ?? ({ fraction: -1 })
                    width: map.room * (map.shares[index] ?? 0); height: map.height; radius: 5
                    color: theme.field
                    border.color: theme.line
                    Rectangle {
                        visible: parent.part.fraction > 0
                        width: Math.max(4, parent.width * Math.min(1, parent.part.fraction)); height: parent.height; radius: 5; color: theme.accent
                    }
                }
            }
        }
    }

    // ---- the partitions ----------------------------------------------------------------
    Small {
        visible: page.disk.parts.length === 0
        topPadding: 6; bottomPadding: 14
        text: page.mine ? qsTr("Nothing on it that the computer can read. Format it to use it.") : qsTr("Nothing on it that the computer can read.")
    }
    Repeater {
        model: page.disk.parts.length
        delegate: Item {
            id: row
            required property int index
            readonly property var part: page.disk.parts[index] ?? ({ name: "", label: "", path: "", fstype: "", mount: "", usage: "", size: "", fraction: -1 })
            readonly property bool naming: page.renaming !== "" && page.renaming === part.path
            width: parent.width
            height: Math.max(texts.implicitHeight, naming ? editor.height : tools.height) + 26

            Column {
                id: texts
                anchors { left: parent.left; right: row.naming ? editor.left : tools.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
                spacing: 4
                Accessible.role: Accessible.StaticText
                Accessible.name: [row.part.name, about.text].join(". ")
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: row.part.name
                    font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink
                }
                ProgressBar { visible: row.part.fraction >= 0; width: Math.min(300, parent.width); value: row.part.fraction }
                Text {
                    id: about
                    width: parent.width; wrapMode: Text.WordWrap
                    text: row.part.locked ? row.part.size + "  ·  " + (page.mine ? qsTr("Encrypted: open it in Files with its password.") : qsTr("Encrypted"))
                        : [row.part.usage || row.part.size, row.part.fstype,
                           row.part.swap ? qsTr("Swap space of the system") : row.part.mount || (row.part.fstype && !page.mine ? qsTr("not in use") : "")]
                          .filter(t => t).join("  ·  ")
                    font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
                }
            }
            Row {
                id: tools
                visible: !row.naming && !page.formatting && row.part.path !== "" && !row.part.locked
                width: visible ? implicitWidth : 0
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 8
                opacity: page.working ? 0.5 : 1
                Btn {
                    id: renameButton
                    objectName: "rename"
                    visible: row.part.canRename === true && !page.disk.readOnly
                    label: qsTr("Rename…")
                    Accessible.name: label + " " + row.part.name
                    onClicked: if (!page.working) { nameField.text = row.part.label; page.renaming = row.part.path; nameField.forceActiveFocus(); nameField.selectAll(); }
                }
                Btn { objectName: "open"; label: qsTr("Open"); Accessible.name: label + " " + row.part.name; onClicked: if (!page.working) drives.openVolume(page.disk.id, row.part.path) }
            }
            Row {
                id: editor
                visible: row.naming
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 8
                opacity: page.working ? 0.5 : 1
                function close() { page.renaming = ""; renameButton.forceActiveFocus(); }
                function save() { if (!page.working) drives.rename(page.disk.id, row.part.path, nameField.text); }
                Keys.onEscapePressed: if (!page.working) close()
                Field {
                    id: nameField
                    objectName: "nameField"
                    width: 200
                    enabled: !page.working
                    maximumLength: drives.longestName(row.part.fstype)
                    onAccepted: editor.save()
                }
                Btn { label: qsTr("Cancel"); onClicked: if (!page.working) editor.close() }
                Btn { objectName: "saveName"; primary: true; label: qsTr("Save"); onClicked: editor.save() }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: theme.line }
        }
    }

    // ---- what the disk says about itself ---------------------------------------------------
    Item {
        visible: page.disk.health !== ""
        width: parent.width
        height: visible ? healthColumn.implicitHeight + 28 : 0
        Rectangle { visible: page.disk.failing === true; anchors { fill: parent; topMargin: 10 } radius: 12; color: theme.soft }
        Column {
            id: healthColumn
            x: page.disk.failing === true ? 14 : 0
            y: page.disk.failing === true ? 19 : 14
            width: parent.width - 2 * x
            spacing: 3
            Accessible.role: Accessible.StaticText
            Accessible.name: qsTr("Health") + ". " + page.disk.health
            Text { text: qsTr("Health"); font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold; color: page.disk.failing === true ? theme.dark : theme.ink }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: page.disk.health
                font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: page.disk.failing === true ? theme.dark : theme.muted
            }
        }
    }
}
