import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// How a drive is divided, from its beginning to its end, and the forms to make a partition, remove
// one or change its size. Nothing happens with one click: each has a form that names it.
Item {
    id: card

    property var page
    signal closed()
    readonly property var layout: page.disk.layout ?? ({ why: "", full: false, pieces: [] })
    readonly property bool ready: layout.why === ""
    property string what: ""             // the form that is open: "add", "remove" or "resize"
    property real where: -1              // the offset of the piece it is about
    property bool direct: false          // asked for in the list of the drive: only that form, and then back
    property string fstype: "exfat"

    implicitHeight: visible ? content.implicitHeight + 46 : 0
    height: implicitHeight
    onVisibleChanged: if (!visible) what = ""
    // Divided in another way meanwhile: the form was about something that is not there any more
    readonly property string divided: layout.pieces.map(p => p.key + p.offset + "|" + p.bytes).join()
    onDividedChanged: if (what !== "") shut()

    function start() { direct = false; done.forceActiveFocus(); }
    function shut() {
        what = "";
        if (direct) closed(); else done.forceActiveFocus();
    }
    /// Opens the form for one piece: "add", "remove" or "resize"
    function ask(form, piece) {
        what = "";
        where = piece.offset;
        if (form === "resize") drives.lookPartition(page.disk.id, piece.key);    // the form opens when the limits are known
        else what = form;
    }
    function askDirect(form, piece) { direct = true; ask(form, piece); }

    Connections {
        target: drives
        function onDone(did, _text) {
            if (!card.visible) return;
            if (did === "look") card.what = "resize";
            else if (["add", "remove", "resize"].includes(did)) card.shut();
        }
        function onFailed(_text) { if (card.visible && card.what === "") card.shut(); }
    }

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
            spacing: 12
            Keys.onEscapePressed: if (!card.page.working) { if (card.what !== "") card.shut(); else card.closed(); }

            Small {
                visible: !card.direct
                text: card.layout.why === "none" ? qsTr("This drive is not divided into partitions. Format it to use all of it.")
                    : card.layout.why === "old" ? qsTr("This drive has partitions inside another partition, as old computers made them. The Pi leaves those alone. Format the drive to divide it again.")
                    : qsTr("A partition is a part of the drive that acts as a drive of its own.")
                      + (card.layout.full ? " " + qsTr("This drive cannot have more than four partitions.") : "")
            }
            // How it is divided. Small pieces stay visible; the others share what is left
            Row {
                id: map
                visible: card.ready && card.layout.pieces.length > 0
                width: parent.width; height: visible ? 18 : 0
                spacing: 3
                readonly property real room: width - (card.layout.pieces.length - 1) * spacing
                readonly property var shares: {
                    const s = card.layout.pieces.map(p => Math.max(0.02, p.share)), total = s.reduce((a, b) => a + b, 0);
                    return s.map(x => x / Math.max(0.01, total));
                }
                Repeater {
                    model: card.layout.pieces.length
                    delegate: Rectangle {
                        required property int index
                        readonly property var piece: card.layout.pieces[index] ?? ({ free: true, offset: -2 })
                        width: map.room * (map.shares[index] ?? 0); height: map.height; radius: 5
                        color: piece.free ? "transparent" : theme.accent
                        opacity: card.what === "" || piece.offset === card.where ? 1 : 0.4
                        border.color: piece.free ? theme.muted : theme.accent
                    }
                }
            }
            Repeater {
                model: card.ready ? card.layout.pieces.length : 0
                delegate: Column {
                    id: row
                    required property int index
                    readonly property var piece: card.layout.pieces[index] ?? ({ key: "", free: true, name: "", size: "", fstype: "", offset: -2, bytes: 0 })
                    readonly property string form: card.where === piece.offset ? card.what : ""
                    readonly property string named: card.page.disk.full + " (" + card.page.disk.size + ")"
                    readonly property string kind: ({ exfat: "exFAT", vfat: "FAT32", ntfs: "NTFS", crypto_LUKS: qsTr("Encrypted") })[piece.fstype] ?? piece.fstype
                    visible: !card.direct || card.where === piece.offset
                    width: content.width
                    spacing: 10

                    function ask(what) { if (!card.page.working) card.ask(what, piece); }

                    Item {
                        width: parent.width
                        readonly property bool below: width - tools.implicitWidth < 170
                        height: below ? texts.implicitHeight + (tools.visible ? tools.height + 8 : 0) : Math.max(texts.implicitHeight, tools.height)
                        Column {
                            id: texts
                            width: parent.width - (parent.below || !tools.visible ? 0 : tools.implicitWidth + 16)
                            y: parent.below ? 0 : (parent.height - implicitHeight) / 2
                            spacing: 2
                            Strong { objectName: "piece"; text: row.piece.name; color: row.piece.free ? theme.muted : theme.ink }
                            Small { text: row.piece.size + (row.kind ? "  ·  " + row.kind : "") }
                        }
                        Row {
                            id: tools
                            visible: row.form === "" && !card.direct
                            anchors.right: parent.right
                            y: parent.below ? parent.height - height : (parent.height - height) / 2
                            spacing: 8
                            opacity: card.page.working ? 0.5 : 1
                            Btn {
                                objectName: "add"
                                visible: row.piece.canAdd === true
                                label: qsTr("New partition…")
                                Accessible.name: label + " " + row.piece.size
                                onClicked: row.ask("add")
                            }
                            Btn {
                                objectName: "resize"
                                visible: row.piece.canResize === true
                                label: qsTr("Change size…")
                                Accessible.name: label + " " + row.piece.name
                                onClicked: row.ask("resize")
                            }
                            Btn {
                                objectName: "remove"
                                visible: !row.piece.free
                                label: qsTr("Remove…")
                                Accessible.name: label + " " + row.piece.name
                                onClicked: row.ask("remove")
                            }
                        }
                    }

                    // ---- a new one in empty space
                    Column {
                        visible: row.form === "add"
                        width: parent.width
                        spacing: 12
                        onVisibleChanged: if (visible) {
                            card.fstype = drives.formats[0];
                            newName.text = "";
                            newSize.size = row.piece.bytes;
                            newSize.show();
                            kinds.forceActiveFocus();
                            Qt.callLater(card.page.reveal, this);
                        }
                        Seg {
                            id: kinds
                            objectName: "partKinds"
                            name: qsTr("Kind of file system")
                            width: parent.width
                            options: drives.formats.map(f => ({ value: f, label: ({ exfat: "exFAT", vfat: "FAT32", ext4: "ext4" })[f] }))
                            value: card.fstype
                            onPicked: (v) => { if (!card.page.working) card.fstype = v }
                        }
                        Small {
                            text: card.fstype === "exfat" ? qsTr("Works on Windows, Mac and Linux. Its size cannot be changed later.")
                                : card.fstype === "vfat" ? qsTr("Works on almost everything. No files larger than 4 GB, and its size cannot be changed later.")
                                : qsTr("Only for Linux, such as this Pi. Its size can be changed later.")
                        }
                        Basic.TextField {
                            id: newName
                            objectName: "partName"
                            width: 280
                            height: Math.round(36 * Math.max(1, theme.textScale))
                            enabled: !card.page.working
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
                            active: !card.page.working
                            from: Math.min(drives.smallest, row.piece.bytes)
                            to: row.piece.bytes
                        }
                        Strong { text: qsTr("Make a partition on %1?").arg(row.named) }
                        Small { text: card.page.doing === "add" ? qsTr("Making the partition…") : qsTr("The other partitions stay as they are.") }
                        Row {
                            anchors.right: parent.right
                            spacing: 8
                            opacity: card.page.working ? 0.5 : 1
                            Btn { objectName: "noPart"; label: qsTr("Cancel"); onClicked: if (!card.page.working) card.shut() }
                            Btn {
                                objectName: "yesAdd"; primary: true; label: qsTr("Make")
                                onClicked: if (!card.page.working) { newSize.read(); drives.addPartition(card.page.disk.id, row.piece.offset, newSize.size, card.fstype, newName.text); }
                            }
                        }
                    }

                    // ---- removing
                    Column {
                        visible: row.form === "remove"
                        width: parent.width
                        spacing: 8
                        onVisibleChanged: if (visible) { keep.forceActiveFocus(); Qt.callLater(card.page.reveal, this); }
                        Strong { text: qsTr("Remove %1 from %2?").arg(row.piece.name + " (" + row.piece.size + ")").arg(row.named) }
                        Small { text: card.page.doing === "remove" ? qsTr("Removing the partition…") : qsTr("Everything on this partition is lost and cannot be brought back.") + " " + qsTr("The other partitions stay as they are.") }
                        Row {
                            anchors.right: parent.right
                            spacing: 8
                            opacity: card.page.working ? 0.5 : 1
                            Btn { id: keep; objectName: "noPart"; label: qsTr("Cancel"); onClicked: if (!card.page.working) card.shut() }
                            Btn { objectName: "yesRemove"; primary: true; label: qsTr("Erase and remove"); onClicked: if (!card.page.working) drives.removePartition(card.page.disk.id, row.piece.key) }
                        }
                    }

                    // ---- another size; its files were looked at first, so the limits are known
                    Column {
                        id: resizing
                        visible: row.form === "resize"
                        width: parent.width
                        spacing: 12
                        readonly property var limits: drives.limits.key !== undefined && drives.limits.key === row.piece.key ? drives.limits : ({ min: 0, max: 0, now: 0 })
                        readonly property bool possible: limits.max > limits.min
                        onVisibleChanged: if (visible) {
                            nextSize.size = limits.now;
                            nextSize.show();
                            leave.forceActiveFocus();
                            Qt.callLater(card.page.reveal, this);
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
                            active: !card.page.working
                            from: resizing.limits.min
                            to: resizing.limits.max
                        }
                        Strong { visible: resizing.possible; text: qsTr("Change the size of %1 on %2?").arg(row.piece.name + " (" + row.piece.size + ")").arg(row.named) }
                        Small { visible: resizing.possible; text: card.page.doing === "resize" ? qsTr("Changing the size… Do not take the drive out. This can take many minutes.") : qsTr("Your files stay. But copy what you cannot miss to another drive first: if the power fails or the drive is taken out halfway, files can get lost.") }
                        Row {
                            anchors.right: parent.right
                            spacing: 8
                            opacity: card.page.working ? 0.5 : 1
                            Btn { id: leave; objectName: "noPart"; label: qsTr("Cancel"); onClicked: if (!card.page.working) card.shut() }
                            Btn {
                                objectName: "yesResize"; visible: resizing.possible; primary: true; label: qsTr("Change size")
                                onClicked: if (!card.page.working) {
                                    nextSize.read();
                                    if (nextSize.size !== resizing.limits.now) drives.resizePartition(card.page.disk.id, row.piece.key, nextSize.size);
                                }
                            }
                        }
                    }
                    Rectangle { visible: !card.direct; width: parent.width; height: 1; color: theme.line }
                }
            }
            Small {
                visible: !card.direct && card.ready && card.layout.pieces.some(p => !p.free && !p.canResize)
                text: qsTr("Only the size of ext4 can be changed. For another kind: copy the files, remove the partition and make it again.")
            }
            Row {
                visible: !card.direct
                anchors.right: parent.right
                Btn { id: done; objectName: "partsDone"; label: qsTr("Done"); opacity: card.page.working ? 0.5 : 1; onClicked: if (!card.page.working) card.closed() }
            }
        }
    }
}
