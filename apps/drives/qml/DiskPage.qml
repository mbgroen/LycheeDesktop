import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// One disk, always in the same order: the map (a block with its name for every partition and for empty
// space), the chosen block with what you can do with it, the whole drive, and the technical things under
// Details. Only a drive that the system does not use has an id, and buttons. A built-in one cannot be ejected.
SettingsPage {
    id: page

    property var disk
    readonly property bool mine: disk.id !== ""
    readonly property bool working: drives.busy.id !== undefined
    readonly property bool ejected: disk.ejected === true       // switched off, but maybe still in its port
    readonly property string doing: working && drives.busy.id === (ejected ? disk.port : disk.id) ? drives.busy.what : ""
    property bool formatting: false      // the form is open
    readonly property bool imaging: mine && drives.image.id === disk.id      // an image is chosen for this drive
    property string task: ""             // about one piece of the drive, under its line: "add", "remove" or "resize"
    property real where: -1              // the offset of that piece
    property Item asker: null            // the button it was asked with
    readonly property bool asking: formatting || imaging || task !== ""
    property string fstype: "exfat"
    property string renaming: ""         // the partition whose name is being changed
    property bool encrypting: false      // the new file system gets a password
    property string unlocking: ""        // the encrypted partition whose password is asked
    property string repairing: ""        // the partition that is asked about: repair it?
    property bool details: false
    readonly property var results: mine && drives.checked.id === disk.id ? drives.checked.parts : []    // by the last check
    readonly property var main: disk.parts.filter(p => p.main)
    // The blocks of the map, from the beginning of the drive to its end: every partition and the empty
    // space. Where that cannot be told (a disk to look at, no partitions): what is on it.
    readonly property var layout: disk.layout ?? ({ why: "", full: false, pieces: [] })
    readonly property var pieces: mine && !disk.readOnly && layout.why === "" ? layout.pieces : []
    readonly property var blocks: {
        const told = pieces.map(p => block(p, disk.parts.find(one => p.part !== "" && one.path === p.part)));
        return told.concat(main.filter(one => one.path === "" || !told.some(b => b.part.path === one.path)).map(one => block(null, one)));
    }
    function block(piece, part) {
        const p = piece ?? { key: "", free: false, offset: -2, bytes: 0, canAdd: false, canResize: false };
        return { piece: p, share: piece ? piece.share : part.share, id: piece ? "at " + p.offset : part.path || part.name + part.size,
                 part: part ?? { name: p.name, label: "", path: "", fstype: "", usage: "", size: p.size, fraction: -1 } };
    }
    // The chosen block; the largest until one is clicked. It keeps its place on the drive, so a new
    // partition is the chosen one where the empty space was
    property string chosen: ""
    readonly property var current: blocks.find(b => b.id === chosen)
        ?? blocks.reduce((a, b) => a && a.share >= b.share ? a : b, undefined) ?? block({ key: "", free: true, name: "", size: "", share: 0, offset: -2, bytes: 0, canAdd: false, canResize: false })
    readonly property int index: blocks.findIndex(b => b.id === current.id)
    function pick(to) {
        const next = blocks[to];
        if (!next || working || next.id === current.id) return;
        task = ""; where = -1; renaming = ""; unlocking = "";
        chosen = next.id;
        Accessible.announce(next.part.name);
    }

    // Divided in another way meanwhile: the form was about something that is not there any more
    readonly property string divided: pieces.map(p => p.key + p.offset + "|" + p.bytes).join()
    onDividedChanged: if (task !== "") shut()

    function ask(what, piece, button) {
        if (working) return;
        renaming = ""; unlocking = ""; repairing = "";
        asker = button; where = piece.offset;
        if (what === "resize") drives.lookPartition(disk.id, piece.key);    // the form opens when the limits are known
        else task = what;
    }
    function shut() {
        task = "";
        (asker && asker.visible ? asker : more).forceActiveFocus();
    }

    readonly property string onIt: {
        const on = disk.parts.map(p => p.name + " (" + p.size + ")").join(", ");
        return on ? qsTr("On it now: %1.").arg(on) + " " : "";
    }

    // Another drive, also one that takes the place of this one: nothing stays open
    readonly property string which: disk.device + disk.id
    onWhichChanged: { formatting = false; task = ""; where = -1; chosen = ""; renaming = ""; unlocking = ""; repairing = ""; details = false; contentY = 0; }

    Connections {
        target: drives
        function onDone(what, _text) {
            if (what === "format") page.formatting = false;
            if (what === "look" && page.where >= 0) page.task = "resize";
            if (page.task !== "" && ["add", "remove", "resize"].includes(what)) page.shut();
            if (what === "rename") page.renaming = "";
            if (what === "unlock") page.unlocking = "";
            if (what === "check") Qt.callLater(page.reveal, found);
            if (what === "repair") { page.repairing = ""; checkButton.forceActiveFocus(); }
        }
    }

    component Small: Text {
        width: parent ? parent.width : implicitWidth
        wrapMode: Text.WordWrap
        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    component Field: TextField {
        id: field
        EditMenu {}
        height: Math.round(36 * Math.max(1, theme.textScale))
        placeholderText: qsTr("Name of the drive")
        Accessible.name: placeholderText
        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
        placeholderTextColor: theme.muted
        background: Rectangle { radius: theme.radiusControl; color: theme.field; border.width: field.activeFocus ? 2 : 0; border.color: theme.accent }
    }

    // ---- a disk that may fail is never tucked away -----------------------------------
    Item {
        visible: page.disk.failing === true
        width: parent.width
        height: visible ? warning.implicitHeight + 34 : 0
        Rectangle { anchors { fill: parent; topMargin: 10 } radius: theme.radiusControl; color: theme.soft }
        Text {
            id: warning
            x: 14; y: 22
            width: parent.width - 28
            wrapMode: Text.WordWrap
            text: page.disk.health.split("  ·  ")[0]      // the numbers are under Details
            font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.dark
            Accessible.role: Accessible.StaticText
            Accessible.name: qsTr("Health") + ". " + text
        }
    }

    // ---- an ejected drive can come back ------------------------------------------
    Item {
        visible: page.ejected
        width: parent.width
        height: visible ? againButton.height + 16 : 0
        Btn {
            id: againButton
            objectName: "again"
            y: 12
            primary: true
            opacity: page.working ? 0.5 : 1
            label: qsTr("Connect again")
            onClicked: if (!page.working) drives.connectAgain(page.disk.port)
        }
    }

    // ---- the map: what is on it --------------------------------------------------------
    Small {
        visible: !page.ejected && page.disk.parts.length === 0
        topPadding: 6; bottomPadding: 14
        text: page.mine ? qsTr("Nothing on it that the Pi can read. Format it to use it.") : qsTr("Nothing on it that the Pi can read.")
    }
    Item {
        visible: page.blocks.length > 0
        width: parent.width
        height: visible ? map.height + 10 : 0
        Row {
            id: map
            y: 6
            width: parent.width
            spacing: 6
            readonly property real room: width - (page.blocks.length - 1) * spacing
            // Room for a name in the smallest too; the rest of the width by size
            readonly property real least: Math.min(84 * Math.max(1, theme.textScale), room / Math.max(1, page.blocks.length))
            readonly property real total: page.blocks.reduce((sum, b) => sum + b.share, 0)
            Repeater {
                model: page.blocks.length
                delegate: Rectangle {
                    id: tile
                    required property int index
                    readonly property var block: page.blocks[index] ?? page.current
                    readonly property bool chosen: index === page.index
                    readonly property bool several: page.blocks.length > 1
                    readonly property string text: block.part.name
                    objectName: "piece"
                    width: map.least + (map.room - map.least * page.blocks.length) * block.share / Math.max(0.001, map.total)
                    height: inside.implicitHeight + 22
                    radius: theme.radiusControl
                    color: block.piece.free ? (area.containsMouse && several ? theme.subtle : "transparent") : chosen ? theme.soft : area.containsMouse ? theme.subtle : theme.field
                    border.width: chosen && several ? 2 : 1
                    border.color: chosen && several ? theme.accent : block.piece.free ? theme.muted : "transparent"
                    Behavior on color { ColorAnimation { duration: theme.fast } }
                    // One stop for the Tab key; the arrow keys choose
                    activeFocusOnTab: chosen && several
                    Accessible.role: several ? Accessible.RadioButton : Accessible.StaticText
                    Accessible.name: text + ". " + (block.part.usage || block.part.size)
                    Accessible.checkable: several
                    Accessible.checked: chosen
                    Accessible.onPressAction: page.pick(index)
                    function go(to) { page.pick(to); if (page.index === to) map.children[to].forceActiveFocus(); }
                    Keys.onLeftPressed: go(index - 1)
                    Keys.onRightPressed: go(index + 1)
                    FocusRing {}
                    Column {
                        id: inside
                        x: 10; y: 11
                        width: parent.width - 20
                        spacing: 3
                        Text {
                            width: parent.width; elide: Text.ElideRight
                            text: tile.text
                            font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold
                            color: tile.block.piece.free ? theme.muted : tile.chosen ? theme.dark : theme.ink
                        }
                        Text {
                            width: parent.width; elide: Text.ElideRight
                            text: tile.block.part.size
                            font.family: "Inter"; font.pixelSize: theme.textHint; color: tile.chosen && !tile.block.piece.free ? theme.dark : theme.muted
                        }
                        // How full it is; the room for it is always there, so the names stand on one line
                        Item {
                            width: parent.width; height: 6
                            Rectangle {
                                visible: tile.block.part.fraction >= 0
                                y: 2; width: parent.width; height: 4; radius: 2; color: theme.card
                                Rectangle { width: Math.max(4, parent.width * Math.min(1, tile.block.part.fraction)); height: parent.height; radius: 2; color: theme.accent }
                            }
                        }
                    }
                    MouseArea { id: area; anchors.fill: parent; enabled: tile.several; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.pick(tile.index) }
                }
            }
        }
    }

    // ---- the chosen block ----------------------------------------------------------------
    Column {
        id: one
        visible: page.blocks.length > 0
        width: parent.width
        topPadding: 8; bottomPadding: 16
        spacing: 10
        readonly property var part: page.current.part
        readonly property var piece: page.current.piece
        readonly property bool opening: page.unlocking !== "" && page.unlocking === part.path
        readonly property bool naming: page.renaming !== "" && page.renaming === part.path
        function startRename() {
            nameField.text = part.label;
            page.renaming = part.path;
            nameField.forceActiveFocus();
            nameField.selectAll();
        }
        Column {
            // One block on it: the top of the page and the block say this already
            visible: page.blocks.length > 1 || one.part.locked === true || ["look", "unlock"].includes(page.doing)
            width: parent.width
            spacing: 2
            Text {
                objectName: "chosen"
                width: parent.width; elide: Text.ElideRight
                text: one.part.name
                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            Small {
                text: page.doing === "look" ? qsTr("Looking how much room the files need…")
                    : page.doing === "unlock" ? qsTr("Opening the drive… This takes a few seconds.")
                    : one.part.locked ? one.part.size + "  ·  " + (page.mine ? qsTr("Opens with its password") : qsTr("Encrypted"))
                    : one.part.usage || one.part.size
            }
        }
        Flow {
            visible: page.mine && !one.naming && !one.opening && !page.asking && Array.from(children).some(c => c.wanted)
            width: parent.width
            spacing: 8
            opacity: page.working ? 0.5 : 1
            component Action: Btn {
                property bool wanted
                visible: wanted
                Accessible.name: label + " " + one.part.name
            }
            Action {
                objectName: "open"
                wanted: !one.part.locked && one.part.path !== "" && one.part.fstype !== "" && one.part.swap !== true
                primary: true
                label: qsTr("Open")
                onClicked: if (!page.working) drives.openVolume(page.disk.id, one.part.path)
            }
            Action {
                id: unlockButton
                objectName: "unlock"
                wanted: one.part.locked === true && one.part.path !== ""
                primary: true
                label: qsTr("Open…")
                onClicked: if (!page.working) { page.renaming = ""; page.unlocking = one.part.path; password.forceActiveFocus(); }
            }
            Action {
                objectName: "lock"
                wanted: one.part.canLock === true
                label: qsTr("Lock")
                onClicked: if (!page.working) drives.lock(page.disk.id, one.part.path)
            }
            Action {
                id: addButton
                objectName: "add"
                wanted: one.piece.canAdd
                label: qsTr("New partition…")
                Accessible.name: label + " " + one.piece.size
                onClicked: page.ask("add", one.piece, addButton)
            }
            Action {
                id: renameButton
                objectName: "rename"
                wanted: one.part.canRename === true && !page.disk.readOnly && !one.part.locked
                label: qsTr("Rename…")
                onClicked: if (!page.working) one.startRename()
            }
            Action {
                id: resizeButton
                objectName: "resize"
                wanted: one.piece.canResize
                label: qsTr("Change size…")
                onClicked: page.ask("resize", one.piece, resizeButton)
            }
            Action {
                id: removeButton
                objectName: "remove"
                wanted: one.piece.key !== ""
                label: qsTr("Remove…")
                onClicked: page.ask("remove", one.piece, removeButton)
            }
        }
        // The password of an encrypted one
        Flow {
            id: opener
            visible: one.opening
            width: parent.width
            spacing: 8
            opacity: page.working ? 0.5 : 1
            onVisibleChanged: if (!visible) password.text = ""
            function close() { page.unlocking = ""; unlockButton.forceActiveFocus(); }
            function open() { if (!page.working && password.text !== "") drives.unlock(page.disk.id, one.part.path, password.text); }
            Keys.onEscapePressed: if (!page.working) close()
            Connections {
                target: drives
                enabled: one.opening
                function onFailed(_text) { password.forceActiveFocus(); password.selectAll(); }
            }
            Field {
                id: password
                objectName: "password"
                width: 240
                enabled: !page.working
                echoMode: TextInput.Password
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                placeholderText: qsTr("Password")
                onAccepted: opener.open()
            }
            Btn { label: qsTr("Cancel"); onClicked: if (!page.working) opener.close() }
            Btn { objectName: "yesUnlock"; primary: true; label: qsTr("Open"); onClicked: opener.open() }
        }
        Flow {
            id: editor
            visible: one.naming
            width: parent.width
            spacing: 8
            opacity: page.working ? 0.5 : 1
            function close() { page.renaming = ""; renameButton.forceActiveFocus(); }
            function save() { if (!page.working) drives.rename(page.disk.id, one.part.path, nameField.text); }
            Keys.onEscapePressed: if (!page.working) close()
            Field {
                id: nameField
                objectName: "nameField"
                width: 240
                enabled: !page.working
                maximumLength: drives.longestName(one.part.fstype)
                onAccepted: editor.save()
            }
            Btn { label: qsTr("Cancel"); onClicked: if (!page.working) editor.close() }
            Btn { objectName: "saveName"; primary: true; label: qsTr("Save"); onClicked: editor.save() }
        }
        PieceForm { width: parent.width; host: page; piece: one.piece }
        // Why something is not possible here
        Small {
            readonly property bool some: page.mine && !page.disk.readOnly && !page.asking && page.disk.parts.length > 0
            visible: some && text !== ""
            text: page.layout.why === "none" ? qsTr("This drive is not divided into partitions. Format it to use all of it.")
                : page.layout.why === "old" ? qsTr("This drive has partitions inside another partition, as old computers made them. The Pi leaves those alone. Format the drive to divide it again.")
                : [page.layout.full && one.piece.free ? qsTr("This drive cannot have more than four partitions.") : "",
                   page.pieces.length > 1 && one.piece.key !== "" && !one.piece.canResize ? qsTr("Only the size of ext4 can be changed. For another kind: copy the files, remove the partition and make it again.") : ""]
                  .filter(t => t).join(" ")
        }
    }

    // ---- the whole drive ------------------------------------------------------------
    Rectangle { visible: page.mine; width: parent.width; height: 1; color: theme.line }
    Text {
        visible: page.mine
        topPadding: 16
        text: qsTr("Whole drive")
        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }
    Item {
        visible: page.mine
        width: parent.width
        height: visible ? buttons.height + 14 : 0
        Flow {
            id: buttons
            y: 10
            width: parent.width
            spacing: 8
            opacity: page.working ? 0.5 : 1
            Btn { objectName: "eject"; visible: page.disk.internal !== true; label: qsTr("Eject"); onClicked: if (!page.working) drives.eject(page.disk.id) }
            Btn {
                id: checkButton
                objectName: "check"
                visible: !page.asking && page.disk.parts.some(p => p.path !== "")
                label: qsTr("Check")
                onClicked: if (!page.working) { page.renaming = ""; page.unlocking = ""; page.repairing = ""; drives.check(page.disk.id); }
            }
            Btn {
                id: imageButton
                objectName: "image"
                visible: !page.disk.readOnly && !page.asking && page.disk.internal !== true
                label: qsTr("Write an image…")
                onClicked: if (!page.working) {
                    page.renaming = ""; page.unlocking = ""; page.repairing = "";
                    drives.chooseImage(page.disk.id);
                }
            }
            Btn {
                id: formatButton
                objectName: "format"
                visible: !page.disk.readOnly && !page.asking && drives.formats.length > 0
                label: qsTr("Format…")
                onClicked: if (!page.working) {
                    page.renaming = "";
                    page.repairing = "";
                    page.unlocking = "";
                    page.encrypting = false;
                    page.fstype = drives.formats[0];
                    newName.text = "";
                    page.formatting = true;
                    kinds.forceActiveFocus();
                }
            }
        }
    }
    Small {
        topPadding: 6; bottomPadding: 12
        text: page.doing === "format" ? qsTr("Formatting…")
            : page.doing === "write" ? qsTr("Do not take the drive out.")
            : page.doing === "check" ? qsTr("Checking… The drive is closed for a moment, and nothing on it changes. A large drive can take many minutes.")
            : page.doing === "repair" ? qsTr("Repairing… Do not take the drive out.")
            : page.doing === "eject" ? qsTr("Writing the last files…")
            : page.doing === "again" ? qsTr("Connecting… This can take half a minute.")
            : page.ejected ? qsTr("This drive is switched off, so you can take it out. Is it still in the Pi? Then you can connect it again here.")
            : page.disk.internal ? qsTr("This disk is built into the Pi. Formatting it erases everything on it, also another system such as Windows. You may be asked for your password.")
            : page.mine ? qsTr("Eject a drive before you take it out, so everything is written to it.")
            : page.disk.system ? qsTr("The Pi runs from this disk, so here you can only look at it.")
            : qsTr("This disk is built in or in use by the system, so here you can only look at it.")
    }

    // ---- an image: first the file is looked at, then the question, then writing -----
    Item {
        visible: page.doing === "read" || page.imaging
        width: parent.width
        height: visible ? imageForm.implicitHeight + 46 : 0
        Rectangle {
            width: parent.width
            height: imageForm.implicitHeight + 32
            radius: theme.radiusCard
            color: theme.subtle
            border.color: theme.line
            Column {
                id: imageForm
                onVisibleChanged: if (visible) Qt.callLater(page.reveal, this)
                x: 16; y: 16
                width: parent.width - 32
                spacing: 12
                readonly property bool moving: page.doing === "read" || page.doing === "write"
                readonly property real part: drives.progress.part ?? 0
                function close() { drives.forgetImage(); imageButton.forceActiveFocus(); }
                Keys.onEscapePressed: if (!page.working) close()
                Text {
                    objectName: "imageName"
                    visible: page.imaging
                    width: parent.width; wrapMode: Text.WrapAnywhere
                    text: page.imaging ? drives.image.name + " (" + drives.image.size + ")" : ""
                    font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                }
                Small { visible: page.imaging && !imageForm.moving; text: qsTr("An image is a copy of a whole card, such as a system for a Raspberry Pi. It takes the place of everything on the drive.") }
                Text {
                    visible: page.imaging && !imageForm.moving
                    width: parent.width; wrapMode: Text.WordWrap
                    text: qsTr("Erase %1?").arg(page.disk.full + " (" + page.disk.size + ")")
                    font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                }
                Small {
                    visible: page.imaging && !imageForm.moving
                    text: page.onIt + qsTr("Everything on this drive is lost and cannot be brought back.") + " " + qsTr("You are asked for your password.")
                }
                Text {
                    objectName: "step"
                    visible: imageForm.moving
                    text: (drives.progress.step === "write" ? qsTr("Writing…")
                         : drives.progress.step === "compare" ? qsTr("Comparing the drive with the image…")
                         : page.doing === "read" ? qsTr("Looking at the file…") : qsTr("Waiting for your password…"))
                         + (imageForm.part > 0 ? " " + Math.floor(imageForm.part * 100) + " %" : "")
                    width: parent.width; wrapMode: Text.WordWrap
                    font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                }
                ProgressBar { visible: imageForm.moving; width: parent.width; value: imageForm.part }
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    Btn { objectName: "stop"; visible: imageForm.moving; label: qsTr("Stop"); onClicked: drives.stop() }
                    Btn { objectName: "noImage"; visible: !imageForm.moving; label: qsTr("Cancel"); onClicked: if (!page.working) imageForm.close() }
                    Btn {
                        objectName: "yesImage"
                        visible: !imageForm.moving
                        primary: true
                        label: qsTr("Erase and write")
                        onClicked: if (!page.working) drives.writeImage(page.disk.id)
                    }
                }
            }
        }
    }

    // ---- what the check found ------------------------------------------------------
    Item {
        id: found
        visible: page.results.length > 0 && !page.asking
        width: parent.width
        height: visible ? results.implicitHeight + 46 : 0
        Rectangle {
            width: parent.width
            height: results.implicitHeight + 32
            radius: theme.radiusCard
            color: theme.subtle
            border.color: theme.line
            Column {
                id: results
                x: 16; y: 16
                width: parent.width - 32
                spacing: 14
                Repeater {
                    model: page.results.length
                    delegate: Column {
                        id: result
                        required property int index
                        readonly property var one: page.results[index] ?? ({ path: "", state: "", repair: false })
                        readonly property var part: page.disk.parts.find(p => p.path === one.path) ?? ({ name: "", fstype: "" })
                        readonly property bool wrong: ["errors", "unsure", "broken"].includes(one.state)
                        readonly property bool asking: page.repairing !== "" && page.repairing === one.path
                        width: results.width
                        spacing: 8
                        function ask() { page.repairing = one.path; no.forceActiveFocus(); Qt.callLater(page.reveal, question); }
                        function close() { page.repairing = ""; repairButton.forceActiveFocus(); }
                        Text {
                            objectName: "result"
                            width: parent.width; wrapMode: Text.WordWrap
                            text: (page.results.length > 1 ? result.part.name + ": " : "")
                                + (result.one.state === "good" ? qsTr("No errors found.")
                                 : result.one.state === "errors" ? qsTr("Errors found.")
                                 : result.one.state === "unsure" ? qsTr("The check could not be finished.")
                                 : result.one.state === "repaired" ? qsTr("Repaired. There are no errors any more.")
                                 : result.one.state === "broken" ? qsTr("Not everything could be repaired.")
                                 : qsTr("Not checked."))
                            font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold
                            color: result.wrong ? theme.danger : theme.ink
                            Accessible.role: Accessible.StaticText
                            Accessible.name: text
                        }
                        Small {
                            visible: text !== ""
                            text: result.one.state === "locked" ? qsTr("It is encrypted. Open it with its password first.")
                                : result.one.state === "unknown" ? (result.part.fstype === "ntfs" ? qsTr("NTFS belongs to Windows: only Windows can check it properly.")
                                                                                                  : qsTr("The Pi cannot check this kind of file system (%1).").arg(result.part.fstype))
                                : result.one.state === "broken" ? qsTr("Copy the files you can still open to another drive, and then format this one.")
                                : !result.wrong ? ""
                                : (result.one.state === "unsure" ? qsTr("The drive may be damaged.") + " " : "")
                                  + (result.one.repair ? qsTr("This often happens when a drive is taken out without ejecting it.")
                                   : page.disk.readOnly ? qsTr("This drive cannot be written to, so it cannot be repaired.")
                                   : qsTr("The Pi cannot repair this kind of file system (%1). Copy your files to another drive, and then format this one.").arg(result.part.fstype))
                        }
                        Btn {
                            id: repairButton
                            objectName: "repair"
                            visible: result.one.repair && !page.disk.readOnly && !result.asking
                            opacity: page.working ? 0.5 : 1
                            label: qsTr("Repair…")
                            Accessible.name: label + " " + result.part.name
                            onClicked: if (!page.working) result.ask()
                        }
                        // Repairing writes to the drive, so it never happens with one click
                        Column {
                            id: question
                            visible: result.asking
                            width: parent.width
                            spacing: 8
                            Keys.onEscapePressed: if (!page.working) result.close()
                            Text {
                                width: parent.width; wrapMode: Text.WordWrap
                                text: qsTr("Repair %1?").arg(result.part.name + ", " + page.disk.model + " (" + page.disk.size + ")")
                                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
                                Accessible.role: Accessible.StaticText
                                Accessible.name: text
                            }
                            Small { text: qsTr("Repairing changes what is on the drive, and damaged files can get lost. Copy your files to another drive first, if you can still open them.") }
                            Row {
                                anchors.right: parent.right
                                spacing: 8
                                opacity: page.working ? 0.5 : 1
                                Btn { id: no; objectName: "noRepair"; label: qsTr("Cancel"); onClicked: if (!page.working) result.close() }
                                Btn {
                                    objectName: "yesRepair"
                                    primary: true
                                    label: page.doing === "repair" ? qsTr("Repairing…") : qsTr("Repair")
                                    onClicked: if (!page.working) drives.repair(page.disk.id, result.one.path)
                                }
                            }
                        }
                    }
                }
            }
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
            radius: theme.radiusCard
            color: theme.subtle
            border.color: theme.line
            Column {
                id: form
                x: 16; y: 16
                width: parent.width - 32
                spacing: 12
                property string problem: ""         // with the password, before anything is erased
                onVisibleChanged: if (visible) Qt.callLater(page.reveal, this); else { secret.text = secretAgain.text = problem = ""; }
                onHeightChanged: if (visible) Qt.callLater(page.reveal, this)
                function close() { page.formatting = false; formatButton.forceActiveFocus(); }
                function start() {
                    if (!page.encrypting) return drives.format(page.disk.id, page.fstype, newName.text);
                    problem = secret.text.length < drives.shortest ? qsTr("Use a password of at least 8 characters.")
                            : secret.text !== secretAgain.text ? qsTr("The two passwords are not the same.") : "";
                    if (problem) {
                        const wrong = secret.text.length < drives.shortest ? secret : secretAgain;
                        wrong.forceActiveFocus();
                        wrong.selectAll();
                    } else drives.formatEncrypted(page.disk.id, newName.text, secret.text);
                }
                Keys.onEscapePressed: if (!page.working) close()
                Seg {
                    id: kinds
                    visible: !page.encrypting         // encrypted is always ext4
                    objectName: "kinds"
                    name: qsTr("Kind of file system")
                    width: parent.width
                    options: drives.formats.map(f => ({ value: f, label: ({ exfat: "exFAT", vfat: "FAT32", ext4: "ext4" })[f] }))
                    value: page.fstype
                    onPicked: (v) => { if (!page.working) page.fstype = v }
                }
                Small {
                    visible: !page.encrypting
                    text: page.fstype === "exfat" ? qsTr("Works on Windows, Mac and Linux. The best choice for most drives.")
                        : page.fstype === "vfat" ? qsTr("Works on almost everything, also old devices. No files larger than 4 GB.")
                        : qsTr("Only for Linux, such as this Pi. Best for a drive that stays connected.")
                }
                Field {
                    id: newName
                    objectName: "newName"
                    width: 280
                    enabled: !page.working
                    maximumLength: drives.longestName(page.encrypting ? "ext4" : page.fstype)
                }
                Item {
                    visible: drives.canEncrypt
                    width: parent.width
                    height: Math.max(encryptSwitch.height, encryptText.implicitHeight)
                    Switch {
                        id: encryptSwitch
                        objectName: "encrypt"
                        anchors.verticalCenter: parent.verticalCenter
                        name: encryptText.text
                        on: page.encrypting
                        onClicked: if (!page.working) { page.encrypting = !page.encrypting; form.problem = ""; }
                    }
                    Text {
                        id: encryptText
                        anchors { left: encryptSwitch.right; leftMargin: 12; right: parent.right; verticalCenter: parent.verticalCenter }
                        wrapMode: Text.WordWrap
                        text: qsTr("Encrypt with a password")
                        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
                    }
                }
                Column {
                    visible: page.encrypting
                    width: parent.width
                    spacing: 12
                    Small { text: qsTr("Without the password nobody can open the drive. If you forget it, your files are lost for good. The drive opens only on Linux, such as this Pi, not on Windows or a Mac.") }
                    Flow {
                        width: parent.width
                        spacing: 8
                        Field {
                            id: secret
                            objectName: "secret"
                            width: 280
                            enabled: !page.working
                            echoMode: TextInput.Password
                            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                            placeholderText: qsTr("Password")
                            onTextEdited: form.problem = ""
                            onAccepted: secretAgain.forceActiveFocus()
                        }
                        Field {
                            id: secretAgain
                            objectName: "secretAgain"
                            width: 280
                            enabled: !page.working
                            echoMode: TextInput.Password
                            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                            placeholderText: qsTr("Password again")
                            onTextEdited: form.problem = ""
                        }
                    }
                    Text {
                        objectName: "problem"
                        visible: text !== ""
                        width: parent.width; wrapMode: Text.WordWrap
                        text: form.problem
                        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.danger
                        Accessible.role: Accessible.AlertMessage
                        Accessible.name: text
                    }
                }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: qsTr("Erase %1?").arg(page.disk.full + " (" + page.disk.size + ")")
                    font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                }
                Small {
                    text: page.onIt + qsTr("Everything on this drive is lost and cannot be brought back.")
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
                        onClicked: if (!page.working) form.start()
                    }
                }
            }
        }
    }

    // ---- the technical things ----------------------------------------------------------
    Item {
        visible: !page.ejected
        width: parent.width
        height: visible ? more.height + 12 : 0
        Btn {
            id: more
            objectName: "details"
            y: 12
            label: qsTr("Details")
            icon: page.details ? "M6 9l6 6 6-6" : "M9 6l6 6-6 6"
            Accessible.checkable: true
            Accessible.checked: page.details
            onClicked: page.details = !page.details
        }
    }
    Column {
        visible: page.details
        width: parent.width
        topPadding: 12
        spacing: 6
        Small { text: qsTr("Model: %1").arg(page.disk.model + " (" + page.disk.size + ")") }
        Small { text: qsTr("Device: %1").arg(page.disk.device) + (page.disk.readOnly ? "  ·  " + qsTr("read-only") : "") }
        Small { visible: page.disk.health !== ""; text: qsTr("Health") + ": " + page.disk.health }
        Repeater {
            model: page.disk.parts.length
            delegate: Small {
                required property int index
                readonly property var part: page.disk.parts[index] ?? ({ name: "", fstype: "", mount: "", size: "" })
                text: [part.name, part.size, part.fstype,
                       part.swap ? qsTr("Swap space of the system") : part.mount || (part.fstype && !page.mine ? qsTr("not in use") : "")]
                      .filter(t => t).join("  ·  ")
            }
        }
    }
}
