import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// USB drives, sticks and memory cards: open, eject and format them, and what
// happens when one is plugged in. Below them the drives the Pi itself uses, only to look at.
SettingsPage {
    id: page

    property string formatting: ""       // id of the drive whose format form is open
    property string fstype: "exfat"
    property string newName: ""
    readonly property bool working: drives.busy.id !== undefined

    // the drives above are not shown twice; during a backup its drive is in neither list
    readonly property var fixed: boot.disks.filter(d => d.system
        || (boot.busy === "" && !drives.drives.some(o => o.device === d.device)))

    Component.onCompleted: { boot.refreshDrives(); drives.open(); }
    Connections {
        target: drives
        function onRead() { boot.refreshDrives() }
        function onDone(t) { page.formatting = "" }
    }

    Setting {
        title: qsTr("When you plug in a drive")
        hint: drives.plugged === "open" ? qsTr("Its folder opens in Files.")
            : drives.plugged === "tell" ? qsTr("A notification with buttons to open and eject it.")
            : qsTr("You open it yourself, here or in Files.")
        Choice {
            width: 260
            options: [{ value: "tell", label: qsTr("Show a notification") },
                      { value: "open", label: qsTr("Open it in Files") },
                      { value: "nothing", label: qsTr("Do nothing") }]
            value: drives.plugged
            onPicked: (v) => drives.setPlugged(v)
        }
    }

    Text {
        topPadding: 22; bottomPadding: 4
        text: qsTr("Connected drives")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Small {
        text: drives.drives.length === 0
            ? qsTr("No USB drive, stick or memory card is connected.")
            : qsTr("Eject a drive before you take it out, so everything is written to it.")
    }

    Repeater {
        model: drives.drives
        delegate: Item {
            id: drive
            required property var modelData
            readonly property string doing: drives.busy.id === modelData.id ? drives.busy.what : ""
            readonly property bool asking: page.formatting === modelData.id
            width: parent.width
            height: body.implicitHeight + 28

            Column {
                id: body
                y: 14
                width: parent.width
                spacing: 10

                Item {
                    width: parent.width
                    height: Math.max(names.height, buttons.height)
                    Column {
                        id: names
                        anchors.left: parent.left
                        anchors.right: buttons.left
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3
                        Text {
                            width: parent.width; elide: Text.ElideRight
                            text: drive.modelData.title
                            font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink
                        }
                        Small {
                            text: drive.modelData.size + (drive.modelData.readOnly ? "  ·  " + qsTr("read-only") : "")
                                + (drive.doing === "format" ? "  ·  " + qsTr("Formatting…")
                                 : drive.doing === "eject" ? "  ·  " + qsTr("Writing the last files…") : "")
                        }
                    }
                    Row {
                        id: buttons
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        opacity: page.working ? 0.5 : 1
                        Btn {
                            visible: !drive.modelData.readOnly && !drive.asking && drives.formats.length > 0
                            label: qsTr("Format…")
                            onClicked: if (!page.working) {
                                page.fstype = drives.formats[0]; page.newName = ""; page.formatting = drive.modelData.id;
                            }
                        }
                        Btn { label: qsTr("Eject"); onClicked: if (!page.working) drives.eject(drive.modelData.id) }
                    }
                }

                Repeater {
                    model: drive.modelData.volumes
                    delegate: Item {
                        id: volume
                        required property var modelData
                        width: body.width
                        height: Math.max(38, volumeNames.height)
                        Column {
                            id: volumeNames
                            anchors.left: parent.left
                            anchors.leftMargin: 14
                            anchors.right: openButton.left
                            anchors.rightMargin: 16
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4
                            Text {
                                width: parent.width; elide: Text.ElideRight
                                text: volume.modelData.name
                                font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.ink
                            }
                            Rectangle {
                                visible: volume.modelData.fraction >= 0
                                width: Math.min(260, parent.width); height: 6; radius: 3; color: theme.field
                                Rectangle { width: parent.width * Math.max(0, Math.min(1, volume.modelData.fraction)); height: 6; radius: 3; color: theme.accent }
                            }
                            Small {
                                text: volume.modelData.locked ? qsTr("Encrypted: open it in Files with its password.")
                                    : volume.modelData.usage + (volume.modelData.fstype ? "  ·  " + volume.modelData.fstype : "")
                            }
                        }
                        Btn {
                            id: openButton
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !volume.modelData.locked
                            opacity: page.working ? 0.5 : 1
                            label: qsTr("Open")
                            onClicked: if (!page.working) drives.openVolume(drive.modelData.id, volume.modelData.path)
                        }
                    }
                }
                Small {
                    visible: drive.modelData.volumes.length === 0
                    leftPadding: 14
                    text: qsTr("Nothing on it that the computer can read. Format it to use it.")
                }

                // ---- formatting: a form, so it never happens with one click
                Rectangle {
                    visible: drive.asking
                    width: parent.width
                    height: form.implicitHeight + 32
                    radius: 14
                    color: theme.subtle
                    Column {
                        id: form
                        x: 16; y: 16
                        width: parent.width - 32
                        spacing: 12
                        Seg {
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
                        TextField {
                            id: nameField
                            width: 260; height: 36
                            enabled: !page.working
                            placeholderText: qsTr("Name of the drive")
                            text: page.newName
                            maximumLength: drives.longestName(page.fstype)
                            onTextEdited: page.newName = text
                            font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale)
                            background: Rectangle { radius: 11; color: theme.field; border.color: nameField.activeFocus ? theme.accent : "transparent" }
                        }
                        Text {
                            width: parent.width; wrapMode: Text.WordWrap
                            text: {
                                const names = drive.modelData.volumes.map(v => "“" + v.name + "”").join(", ");
                                return qsTr("This erases everything on %1 (%2).").arg(drive.modelData.title).arg(drive.modelData.size)
                                    + (names ? " " + qsTr("On it now: %1.").arg(names) : "") + " " + qsTr("This cannot be undone.");
                            }
                            font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink
                        }
                        Row {
                            spacing: 8
                            opacity: page.working ? 0.5 : 1
                            Btn { label: qsTr("Cancel"); onClicked: if (!page.working) page.formatting = "" }
                            Btn {
                                primary: true
                                label: drive.doing === "format" ? qsTr("Formatting…") : qsTr("Erase and format")
                                onClicked: if (!page.working) drives.format(drive.modelData.id, page.fstype, page.newName)
                            }
                        }
                    }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: theme.line }
        }
    }

    // ---- the drives of the Pi itself --------------------------------------------
    Text {
        topPadding: 22; bottomPadding: 4
        text: qsTr("In use by the computer")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Repeater {
        model: page.fixed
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

    component Bar: Rectangle {
        property real value: 0
        height: 6; radius: 3; color: theme.field
        Rectangle { width: parent.width * Math.max(0, Math.min(1, parent.value)); height: parent.height; radius: 3; color: theme.accent }
    }
    component Small: Text {
        width: parent ? parent.width : implicitWidth
        wrapMode: Text.WordWrap
        font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
    }
}
