import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// The form under one line of the list of a drive: make a partition in empty space, remove one or
// change its size. Nothing happens with one click: each form names what it is about.
Item {
    id: card

    property var host                    // the page of the drive
    property var piece                   // the piece of the drive this line is about
    readonly property string form: piece.offset === host.where ? host.task : ""      // "add", "remove" or "resize"
    readonly property string named: host.disk.full + " (" + host.disk.size + ")"
    property string fstype: "exfat"

    visible: form !== ""
    height: visible ? content.implicitHeight + 46 : 0

    component Small: Text {
        width: parent ? parent.width : implicitWidth
        wrapMode: Text.WordWrap
        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    component Strong: Text {
        width: parent ? parent.width : implicitWidth
        wrapMode: Text.WordWrap
        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }

    Rectangle {
        width: parent.width
        height: content.implicitHeight + 32
        radius: theme.radiusCard
        color: theme.subtle
        border.color: theme.line
        Column {
            id: content
            x: 16; y: 16
            width: parent.width - 32
            Keys.onEscapePressed: if (!card.host.working) card.host.shut()

            // ---- a new one in empty space
            Column {
                visible: card.form === "add"
                width: parent.width
                spacing: 12
                onVisibleChanged: if (visible) {
                    card.fstype = drives.formats[0];
                    newName.text = "";
                    newSize.size = card.piece.bytes;
                    newSize.show();
                    kinds.forceActiveFocus();
                    Qt.callLater(card.host.reveal, this);
                }
                Seg {
                    id: kinds
                    objectName: "partKinds"
                    name: qsTr("Kind of file system")
                    width: parent.width
                    options: drives.formats.map(f => ({ value: f, label: ({ exfat: "exFAT", vfat: "FAT32", ext4: "ext4" })[f] }))
                    value: card.fstype
                    onPicked: (v) => { if (!card.host.working) card.fstype = v }
                }
                Small {
                    text: card.fstype === "exfat" ? qsTr("Works on Windows, Mac and Linux. Its size cannot be changed later.")
                        : card.fstype === "vfat" ? qsTr("Works on almost everything. No files larger than 4 GB, and its size cannot be changed later.")
                        : qsTr("Only for Linux, such as this Pi. Its size can be changed later.")
                }
                Basic.TextField {
                    id: newName
                    objectName: "partName"
                    EditMenu {}
                    width: 280
                    height: Math.round(36 * Math.max(1, theme.textScale))
                    enabled: !card.host.working
                    maximumLength: drives.longestName(card.fstype)
                    placeholderText: qsTr("Name of the partition")
                    Accessible.name: placeholderText
                    font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
                    placeholderTextColor: theme.muted
                    background: Rectangle { radius: theme.radiusControl; color: theme.field; border.width: newName.activeFocus ? 2 : 0; border.color: theme.accent }
                }
                SizePicker {
                    id: newSize
                    width: parent.width
                    active: !card.host.working
                    from: Math.min(drives.smallest, card.piece.bytes)
                    to: card.piece.bytes
                }
                Strong { text: qsTr("Make a partition on %1?").arg(card.named) }
                Small { text: card.host.doing === "add" ? qsTr("Making the partition…") : qsTr("The other partitions stay as they are.") }
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    opacity: card.host.working ? 0.5 : 1
                    Btn { objectName: "noPart"; label: qsTr("Cancel"); onClicked: if (!card.host.working) card.host.shut() }
                    Btn {
                        objectName: "yesAdd"; primary: true; label: qsTr("Make")
                        onClicked: if (!card.host.working) { newSize.read(); drives.addPartition(card.host.disk.id, card.piece.offset, newSize.size, card.fstype, newName.text); }
                    }
                }
            }

            // ---- removing
            Column {
                visible: card.form === "remove"
                width: parent.width
                spacing: 8
                onVisibleChanged: if (visible) { keep.forceActiveFocus(); Qt.callLater(card.host.reveal, this); }
                Strong { text: qsTr("Remove %1 from %2?").arg(card.piece.name + " (" + card.piece.size + ")").arg(card.named) }
                Small { text: card.host.doing === "remove" ? qsTr("Removing the partition…") : qsTr("Everything on this partition is lost and cannot be brought back.") + " " + qsTr("The other partitions stay as they are.") }
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    opacity: card.host.working ? 0.5 : 1
                    Btn { id: keep; objectName: "noPart"; label: qsTr("Cancel"); onClicked: if (!card.host.working) card.host.shut() }
                    Btn { objectName: "yesRemove"; primary: true; label: qsTr("Erase and remove"); onClicked: if (!card.host.working) drives.removePartition(card.host.disk.id, card.piece.key) }
                }
            }

            // ---- another size; its files were looked at first, so the limits are known
            Column {
                id: resizing
                visible: card.form === "resize"
                width: parent.width
                spacing: 12
                readonly property var limits: drives.limits.key !== undefined && drives.limits.key === card.piece.key ? drives.limits : ({ min: 0, max: 0, now: 0 })
                readonly property bool possible: limits.max > limits.min
                onVisibleChanged: if (visible) {
                    nextSize.size = limits.now;
                    nextSize.show();
                    leave.forceActiveFocus();
                    Qt.callLater(card.host.reveal, this);
                }
                Small {
                    objectName: "limits"
                    text: (resizing.possible ? qsTr("From %1 to %2.").arg(drives.sizeText(resizing.limits.min)).arg(drives.sizeText(resizing.limits.max))
                                             : qsTr("Its files need all of it, and there is no empty space behind it."))
                          + " " + qsTr("It can only grow into the empty space right behind it.")
                }
                SizePicker {
                    id: nextSize
                    visible: resizing.possible
                    width: parent.width
                    active: !card.host.working
                    from: resizing.limits.min
                    to: resizing.limits.max
                }
                Strong { visible: resizing.possible; text: qsTr("Change the size of %1 on %2?").arg(card.piece.name + " (" + card.piece.size + ")").arg(card.named) }
                Small { visible: resizing.possible; text: card.host.doing === "resize" ? qsTr("Changing the size… Do not take the drive out. This can take many minutes.") : qsTr("Your files stay. But copy what you cannot miss to another drive first: if the power fails or the drive is taken out halfway, files can get lost.") }
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    opacity: card.host.working ? 0.5 : 1
                    Btn { id: leave; objectName: "noPart"; label: qsTr("Cancel"); onClicked: if (!card.host.working) card.host.shut() }
                    Btn {
                        objectName: "yesResize"; visible: resizing.possible; primary: true; label: qsTr("Change size")
                        onClicked: if (!card.host.working) {
                            nextSize.read();
                            if (nextSize.size !== resizing.limits.now) drives.resizePartition(card.host.disk.id, card.piece.key, nextSize.size);
                        }
                    }
                }
            }
        }
    }
}
