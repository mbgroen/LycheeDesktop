import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// One disk: how much room it has, what you can do with it, and what is on it. The
// technical things (device, file system, partitions) are under Details. Only a drive that the system does not use has an id, and buttons. A built-in one
// cannot be ejected.
SettingsPage {
    id: page

    property var disk
    readonly property bool mine: disk.id !== ""
    readonly property bool working: drives.busy.id !== undefined
    readonly property bool ejected: disk.ejected === true       // switched off, but maybe still in its port
    readonly property string doing: working && drives.busy.id === (ejected ? disk.port : disk.id) ? drives.busy.what : ""
    property bool formatting: false      // the form is open
    readonly property bool imaging: mine && drives.image.id === disk.id      // an image is chosen for this drive
    property bool parting: false         // the card with the partitions is open
    readonly property bool asking: formatting || imaging || parting
    property string fstype: "exfat"
    property string renaming: ""         // the partition whose name is being changed
    property bool encrypting: false      // the new file system gets a password
    property string unlocking: ""        // the encrypted partition whose password is asked
    property string repairing: ""        // the partition that is asked about: repair it?
    property bool details: false
    readonly property var found: mine && drives.checked.id === disk.id ? drives.checked.parts : []    // by the last check
    readonly property var main: disk.parts.filter(p => p.main)
    // One thing on it: its name and room are at the top, so it needs no line of its own
    readonly property bool single: main.length === 1 && !main[0].locked && main[0].fstype !== ""
    readonly property var only: single ? main[0] : ({ name: "", path: "" })

    // Its partitions can be changed right here in the list: a piece of the drive for each line
    readonly property var pieces: mine && !disk.readOnly && disk.layout && disk.layout.why === "" ? disk.layout.pieces : []
    readonly property var rooms: pieces.filter(p => p.canAdd)        // empty space for a new one
    function pieceOf(part) { return part.path === "" ? undefined : pieces.find(p => p.part === part.path); }
    function change(form, piece) {
        if (working) return;
        renaming = ""; unlocking = ""; repairing = "";
        parting = true;
        partitions.askDirect(form, piece);
    }

    readonly property string onIt: {
        const on = disk.parts.map(p => p.name + " (" + p.size + ")").join(", ");
        return on ? qsTr("On it now: %1.").arg(on) + " " : "";
    }

    // Another drive, also one that takes the place of this one: nothing stays open
    readonly property string which: disk.device + disk.id
    onWhichChanged: { formatting = false; parting = false; renaming = ""; unlocking = ""; repairing = ""; details = false; contentY = 0; }

    Connections {
        target: drives
        function onDone(what, _text) {
            if (what === "format") page.formatting = false;
            if (what === "rename") page.renaming = "";
            if (what === "unlock") page.unlocking = "";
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
        height: Math.round(36 * Math.max(1, theme.textScale))
        placeholderText: qsTr("Name of the drive")
        Accessible.name: placeholderText
        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
        placeholderTextColor: theme.muted
        background: Rectangle { radius: theme.radiusControl; color: theme.field; border.width: field.activeFocus ? 2 : 0; border.color: theme.accent }
    }

    ProgressBar { visible: page.disk.fraction >= 0; width: parent.width; value: page.disk.fraction }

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

    // ---- what you can do with the drive ------------------------------------------
    Item {
        visible: page.mine
        width: parent.width
        height: visible ? buttons.height + 16 : 0
        Flow {
            id: buttons
            y: 12
            width: parent.width
            spacing: 8
            opacity: page.working ? 0.5 : 1
            readonly property bool forOne: page.single && !page.asking && page.renaming === "" && page.only.path !== ""
            Btn {
                objectName: "open"
                visible: buttons.forOne
                primary: true
                label: qsTr("Open")
                Accessible.name: label + " " + page.only.name
                onClicked: if (!page.working) drives.openVolume(page.disk.id, page.only.path)
            }
            Btn {
                id: oneRename
                objectName: "rename"
                visible: buttons.forOne && page.only.canRename === true && !page.disk.readOnly
                label: qsTr("Rename…")
                Accessible.name: label + " " + page.only.name
                onClicked: if (!page.working) rows.itemAt(0).startRename()
            }
            Btn {
                readonly property var piece: page.pieceOf(page.only)
                objectName: "resize"
                visible: buttons.forOne && piece !== undefined && piece.canResize
                label: qsTr("Change size…")
                Accessible.name: label + " " + page.only.name
                onClicked: page.change("resize", piece)
            }
            Btn {
                objectName: "lock"
                visible: buttons.forOne && page.only.canLock === true
                label: qsTr("Lock")
                Accessible.name: label + " " + page.only.name
                onClicked: if (!page.working) drives.lock(page.disk.id, page.only.path)
            }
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
                id: partsButton
                objectName: "partitions"
                visible: !page.disk.readOnly && !page.asking
                label: qsTr("Partitions…")
                onClicked: if (!page.working) {
                    page.renaming = ""; page.unlocking = ""; page.repairing = "";
                    page.parting = true;
                    Qt.callLater(partitions.start);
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
            : page.doing === "look" ? qsTr("Looking how much room the files need…")
            : page.doing === "add" ? qsTr("Making the partition…")
            : page.doing === "remove" ? qsTr("Removing the partition…")
            : page.doing === "resize" ? qsTr("Changing the size… Do not take the drive out. This can take many minutes.")
            : page.doing === "check" ? qsTr("Checking… The drive is closed for a moment, and nothing on it changes. A large drive can take many minutes.")
            : page.doing === "unlock" ? qsTr("Opening the drive… This takes a few seconds.")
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

    PartitionsCard {
        id: partitions
        visible: page.parting && page.mine
        width: parent.width
        page: page
        onClosed: { page.parting = false; partsButton.forceActiveFocus(); }
    }

    // ---- what the check found ------------------------------------------------------
    Item {
        visible: page.found.length > 0 && !page.asking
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
                    model: page.found.length
                    delegate: Column {
                        id: result
                        required property int index
                        readonly property var one: page.found[index] ?? ({ path: "", state: "", repair: false })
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
                            text: (page.found.length > 1 ? result.part.name + ": " : "")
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
                onVisibleChanged: if (!visible) { secret.text = secretAgain.text = problem = ""; }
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

    // ---- what is on it (the card with the partitions tells it itself) ---------------------------------------------------------------
    Small {
        visible: !page.ejected && page.disk.parts.length === 0
        topPadding: 6; bottomPadding: 14
        text: page.mine ? qsTr("Nothing on it that the Pi can read. Format it to use it.") : qsTr("Nothing on it that the Pi can read.")
    }
    Repeater {
        id: rows
        model: page.main.length
        delegate: Item {
            id: row
            visible: !page.parting           // the card tells it already
            required property int index
            readonly property var part: page.main[index] ?? ({ name: "", label: "", path: "", fstype: "", usage: "", size: "", fraction: -1 })
            readonly property bool opening: page.unlocking !== "" && page.unlocking === part.path
            readonly property bool naming: page.renaming !== "" && page.renaming === part.path
            readonly property Item active: naming ? editor : opening ? opener : tools       // what stands on the right
            // No room next to the name, with large letters: then under it
            readonly property real need: active === tools ? tools.full : active.implicitWidth
            readonly property bool below: !page.single && need > 0 && width - need < 170
            readonly property var piece: page.pieceOf(part)
            width: parent.width
            height: page.single ? (naming ? editor.height + 16 : 0)
                                : (below ? texts.implicitHeight + 10 + active.height : Math.max(texts.implicitHeight, active.height)) + 26
            function middle(item) { return below ? height - 13 - item.height : (height - item.height) / 2; }
            function startRename() {
                nameField.text = part.label;
                page.renaming = part.path;
                nameField.forceActiveFocus();
                nameField.selectAll();
            }

            Column {
                id: texts
                visible: !page.single
                x: 0; y: row.below ? 13 : (row.height - implicitHeight) / 2
                width: parent.width - (row.below || !row.active.visible ? 0 : row.active.width + 16)
                spacing: 4
                Accessible.role: Accessible.StaticText
                Accessible.name: [row.part.name, about.text].join(". ")
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: row.part.name
                    font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
                }
                ProgressBar { visible: row.part.fraction >= 0; width: Math.min(300, parent.width); value: row.part.fraction }
                Text {
                    id: about
                    width: parent.width; wrapMode: Text.WordWrap
                    text: row.part.locked ? row.part.size + "  ·  " + (page.mine ? qsTr("Opens with its password") : qsTr("Encrypted"))
                        : row.part.usage || row.part.size
                    font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
                }
            }
            Flow {
                id: tools
                visible: !page.single && !row.naming && !row.opening && !page.asking && row.part.path !== ""
                // On one line; with large letters on more
                readonly property real full: {
                    const shown = visible ? Array.from(children).filter(c => c.visible) : [];
                    return shown.reduce((sum, c) => sum + c.width, 0) + Math.max(0, shown.length - 1) * spacing;
                }
                width: Math.min(full, row.width)
                anchors.right: parent.right
                y: row.middle(this)
                spacing: 8
                opacity: page.working ? 0.5 : 1
                Btn {
                    id: renameButton
                    objectName: "rename"
                    visible: row.part.canRename === true && !page.disk.readOnly && !row.part.locked
                    label: qsTr("Rename…")
                    Accessible.name: label + " " + row.part.name
                    onClicked: if (!page.working) row.startRename()
                }
                Btn {
                    objectName: "resize"
                    visible: row.piece !== undefined && row.piece.canResize
                    label: qsTr("Change size…")
                    Accessible.name: label + " " + row.part.name
                    onClicked: page.change("resize", row.piece)
                }
                Btn {
                    objectName: "remove"
                    visible: row.piece !== undefined
                    label: qsTr("Remove…")
                    Accessible.name: label + " " + row.part.name
                    onClicked: page.change("remove", row.piece)
                }
                Btn {
                    objectName: "lock"
                    visible: row.part.canLock === true
                    label: qsTr("Lock")
                    Accessible.name: label + " " + row.part.name
                    onClicked: if (!page.working) drives.lock(page.disk.id, row.part.path)
                }
                Btn {
                    id: unlockButton
                    objectName: "unlock"
                    visible: row.part.locked === true
                    primary: true
                    label: qsTr("Open…")
                    Accessible.name: label + " " + row.part.name
                    onClicked: if (!page.working) { page.renaming = ""; page.unlocking = row.part.path; password.forceActiveFocus(); }
                }
                Btn { objectName: "open"; visible: !row.part.locked; label: qsTr("Open"); Accessible.name: label + " " + row.part.name; onClicked: if (!page.working) drives.openVolume(page.disk.id, row.part.path) }
            }
            // The password of an encrypted one
            Row {
                id: opener
                visible: row.opening
                anchors.right: parent.right
                y: row.middle(this)
                spacing: 8
                opacity: page.working ? 0.5 : 1
                onVisibleChanged: if (!visible) password.text = ""
                function close() { page.unlocking = ""; unlockButton.forceActiveFocus(); }
                function open() { if (!page.working && password.text !== "") drives.unlock(page.disk.id, row.part.path, password.text); }
                Keys.onEscapePressed: if (!page.working) close()
                Connections {
                    target: drives
                    enabled: row.opening
                    function onFailed(_text) { password.forceActiveFocus(); password.selectAll(); }
                }
                Field {
                    id: password
                    objectName: "password"
                    width: 200
                    enabled: !page.working
                    echoMode: TextInput.Password
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                    placeholderText: qsTr("Password")
                    onAccepted: opener.open()
                }
                Btn { label: qsTr("Cancel"); onClicked: if (!page.working) opener.close() }
                Btn { objectName: "yesUnlock"; primary: true; label: qsTr("Open"); onClicked: opener.open() }
            }
            Row {
                id: editor
                visible: row.naming
                anchors.right: parent.right
                y: row.middle(this)
                spacing: 8
                opacity: page.working ? 0.5 : 1
                function close() { page.renaming = ""; (page.single ? oneRename : renameButton).forceActiveFocus(); }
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
            Rectangle { visible: !page.single; anchors.bottom: parent.bottom; width: parent.width; height: 1; color: theme.line }
        }
    }

    // Empty space is a line too: room for a new partition
    Repeater {
        model: page.asking ? 0 : page.rooms.length
        delegate: Item {
            id: room
            required property int index
            readonly property var piece: page.rooms[index] ?? ({ name: "", size: "" })
            readonly property bool below: width - addButton.width < 170
            width: parent.width
            height: (below ? roomTexts.implicitHeight + 10 + addButton.height : Math.max(roomTexts.implicitHeight, addButton.height)) + 26
            Column {
                id: roomTexts
                y: room.below ? 13 : (room.height - implicitHeight) / 2
                width: parent.width - (room.below ? 0 : addButton.width + 16)
                spacing: 4
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: room.piece.name
                    font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.muted
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text + ". " + room.piece.size
                }
                Text { text: room.piece.size; font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted }
            }
            Btn {
                id: addButton
                objectName: "add"
                anchors.right: parent.right
                y: room.below ? room.height - 13 - height : (room.height - height) / 2
                opacity: page.working ? 0.5 : 1
                label: qsTr("New partition…")
                Accessible.name: label + " " + room.piece.size
                onClicked: page.change("add", room.piece)
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: theme.line }
        }
    }

    // Why one has no button for its size
    Small {
        visible: !page.asking && !page.single && page.main.some(p => page.pieceOf(p)?.canResize === false)
        topPadding: 10
        text: qsTr("Only the size of ext4 can be changed. For another kind: copy the files, remove the partition and make it again.")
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
        // How the disk is divided
        Row {
            id: map
            visible: page.disk.parts.length > 1
            width: parent.width; height: visible ? 18 : 0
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
