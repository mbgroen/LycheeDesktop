import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// The extensions: the list, adding one, and what one may do.
Flickable {
    id: root
    contentHeight: all.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Basic.ScrollBar.vertical: ScrollLine { flick: root }

    readonly property var addons: crew.addons
    readonly property var one: addons.draft
    readonly property bool idle: crew.busy === ""
    property bool adding: false                 // the field for a command or address
    readonly property bool listing: !one && !adding
    readonly property bool file: !!one && one.file          // from an extension file (.mcpb)
    readonly property string needs: file ? one.needs : ""
    readonly property var nothing: ({ key: "", type: "string", title: "", about: "", required: false, multiple: false, secret: false, kept: false, on: false, value: "", paths: [], range: "" })
    signal removing(var addon)
    function back() { adding = false; addons.leave() }
    onOneChanged: if (one) adding = false
    readonly property string shows: one ? "one" + one.id : adding ? "adding" : "list"
    onVisibleChanged: if (!visible) Qt.callLater(addons.seen)       // what it said about a new one was there to read
    onShowsChanged: {
        contentY = 0;
        newKey.clear();
        if (one) called.text = one.name;
        if (adding) what.forceActiveFocus();
    }

    component Heading: Text { width: parent.width; font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.Bold; color: theme.ink; Accessible.role: Accessible.Heading; Accessible.name: text }
    component Words: Text { width: parent.width; wrapMode: Text.WordWrap; textFormat: Text.PlainText; font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted; Accessible.role: Accessible.StaticText; Accessible.name: text }
    component Exact: Rectangle {                // a command, address or what an extension said
        property alias text: exact.text
        width: parent.width; height: exact.implicitHeight + 20
        radius: theme.radiusControl; color: theme.field
        Text {
            id: exact
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
            wrapMode: Text.WrapAnywhere; maximumLineCount: 8; elide: Text.ElideRight; textFormat: Text.PlainText
            font.family: "monospace"; font.pixelSize: theme.textHint; color: theme.ink
            Accessible.role: Accessible.StaticText; Accessible.name: text
        }
    }

    // What has the keyboard stays in sight
    readonly property Item reached: Window.activeFocusItem
    onReachedChanged: {
        for (let p = reached; p; p = p.parent) if (p === all) {
            const y = reached.mapToItem(all, 0, 0).y;
            contentY = Math.max(0, Math.min(Math.max(contentY, y + reached.height + 12 - height), y - 12));
            return;
        }
    }

    Column {
        id: all
        width: Math.min(root.width - 4, 620)
        x: 2
        spacing: 12
        opacity: root.idle ? 1 : 0.6

        // ---- the list -----------------------------------------------------------------
        Rectangle {
            id: fresh
            objectName: "fresh"
            readonly property var addon: root.addons.list.find(a => a.id === root.addons.added)
            visible: root.listing && !!addon
            width: parent.width
            height: freshWords.implicitHeight + 28
            radius: theme.radiusCard
            color: theme.okSoft
            border.color: theme.ok
            Accessible.role: Accessible.StaticText
            Accessible.name: freshTitle.text + " " + freshText.text
            Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; size: 24; stroke: 2; color: theme.ok; path: "M5 12.500l4.500 4.500L19 7.500" }
            Column {
                id: freshWords
                x: 54; y: 14
                width: parent.width - 70
                spacing: 3
                Text { id: freshTitle; width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText; text: fresh.addon ? qsTr("%1 is added to your extensions").arg(fresh.addon.name) : ""; font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.Bold; color: theme.ok }
                Text { id: freshText; width: parent.width; wrapMode: Text.WordWrap; textFormat: Text.PlainText; text: qsTr("It stays in this list. Click Settings beside it to change or remove it later, and use the switch to turn it off for a while."); font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink }
            }
        }
        Words { visible: root.listing; text: qsTr("An extension gives Pit Crew something new it can do, such as looking in your notes or on a website. Extensions are made by others, for many assistants, and are also called MCP servers.") }
        Repeater {
            model: root.addons.list.length
            Rectangle {
                id: row
                required property int index
                readonly property var addon: root.addons.list[index] || ({ id: "", name: "", about: "", on: false, wrong: false })
                visible: root.listing
                width: all.width
                height: names.implicitHeight + 24
                radius: theme.radiusCard
                color: rowArea.containsMouse ? theme.hover : theme.field
                border { width: addon.id !== "" && addon.id === root.addons.added ? 2 : 0; color: theme.ok }
                Behavior on color { ColorAnimation { duration: theme.fast } }
                function show() { if (root.idle) root.addons.edit(addon.id) }
                objectName: "addon"
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: addon.name + ". " + addon.about
                Accessible.onPressAction: show()
                Keys.onSpacePressed: show()
                Keys.onReturnPressed: show()
                FocusRing {}
                MouseArea { id: rowArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: row.show() }
                Column {
                    id: names
                    anchors { left: parent.left; leftMargin: 16; right: change.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; maximumLineCount: 1; text: row.addon.name; font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink }
                    Text {
                        width: parent.width; textFormat: Text.PlainText; text: row.addon.about
                        wrapMode: row.addon.wrong ? Text.WordWrap : Text.NoWrap; elide: row.addon.wrong ? Text.ElideNone : Text.ElideRight
                        font.family: "Inter"; font.pixelSize: theme.textHint; color: row.addon.wrong ? theme.danger : theme.muted
                    }
                }
                // The row does the same; this says that it can
                SmallBtn { id: change; objectName: "change"; anchors { right: turn.left; rightMargin: 14; verticalCenter: parent.verticalCenter } color: theme.card; activeFocusOnTab: false; Accessible.ignored: true; label: qsTr("Settings"); onClicked: row.show() }
                Switch {
                    id: turn
                    objectName: "turn"
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    name: row.addon.name
                    on: row.addon.on
                    onClicked: if (root.idle) root.addons.turn(row.addon.id, !row.addon.on)
                }
            }
        }
        Btn { objectName: "add"; visible: root.listing; primary: root.addons.list.length === 0; icon: "M12 5v14M5 12h14"; label: qsTr("Add an extension"); onClicked: if (root.idle) root.adding = true }

        // ---- a new one ------------------------------------------------------------------
        Words { visible: root.adding; text: qsTr("Did you download an extension file (.mcpb)? Then choose it here.") }
        Btn { objectName: "file"; visible: root.adding; label: qsTr("Choose a file…"); onClicked: root.addons.chooseFile() }
        Words { visible: root.adding; text: qsTr("Paste what the website of the extension gives: a command, a web address, or a piece of settings that begins with {.") }
        LoginField {
            id: what
            objectName: "what"
            visible: root.adding
            width: parent.width
            font.pixelSize: theme.textBody
            placeholderText: qsTr("Command or web address")
            onAccepted: root.addons.read(text)
            onVisibleChanged: if (!visible) clear()
        }
        Words { visible: root.adding; font.pixelSize: theme.textHint; text: qsTr("For example: %1").arg("npx -y @modelcontextprotocol/server-memory") }
        Flow {
            visible: root.adding
            width: parent.width
            spacing: 10
            Btn { objectName: "next"; primary: true; opacity: what.text.trim() !== "" ? 1 : 0.5; label: qsTr("Next"); onClicked: root.addons.read(what.text) }
            Btn { label: qsTr("Cancel"); onClicked: root.back() }
        }

        // ---- what one may do ----------------------------------------------------------------
        Words { objectName: "isNew"; visible: !!root.one && root.one.id === ""; text: qsTr("This becomes a new extension in your list. You can change all of this later: open Extensions and click Settings beside it.") }
        Heading { visible: !!root.one; text: qsTr("Name") }
        LoginField { id: called; objectName: "called"; visible: !!root.one; width: Math.min(parent.width, 420); font.pixelSize: theme.textBody; placeholderText: qsTr("Name"); maximumLength: 60 }
        Heading { visible: !!root.one; topPadding: 6; text: root.file ? qsTr("Extension file") : root.one && root.one.web ? qsTr("Web address") : qsTr("Command") }
        Words { objectName: "from"; visible: root.file && text !== ""; text: root.one && root.one.from || "" }
        Exact { visible: !!root.one && !root.file; text: root.one ? root.one.what : "" }
        Words { visible: root.file; text: root.file ? root.one.what : "" }

        WarnBox { objectName: "replaces"; visible: root.file && text !== ""; width: parent.width; title: qsTr("You already have this extension"); text: root.one && root.one.replaces || "" }
        Btn { objectName: "separate"; visible: root.file && !!root.one && root.one.replaces !== ""; label: qsTr("Add it as another extension"); onClicked: if (root.idle) root.addons.separate() }
        WarnBox { visible: root.file && !!root.one && root.one.foreign; width: parent.width; title: qsTr("It may not work on this Pi"); text: qsTr("Parts of this extension are made for another kind of computer.") }
        Words { objectName: "needs"; visible: root.needs !== ""; color: theme.ink; text: qsTr("This extension needs %1, a free program that comes from the same place as the other software of this Pi.").arg(root.needs) }
        Btn { objectName: "install"; primary: true; visible: root.needs !== ""; opacity: root.idle ? 1 : 0.5; label: crew.busy === "installing" ? qsTr("Installing…") : qsTr("Install %1").arg(root.needs); onClicked: if (root.idle) root.addons.install() }

        Heading { visible: !!root.one && (!root.file || root.one.fields.length > 0); topPadding: 6; text: qsTr("Keys and settings") }
        Words {
            visible: !!root.one && (!root.file || root.one.fields.some(f => f.secret))
            text: root.file ? qsTr("Keys and passwords are kept in the keyring of this Pi, and Pit Crew itself cannot read them.") : root.one && root.one.web ? qsTr("If the website asks for a key, paste it here. It goes only to this address and is kept in the keyring of this Pi.")
                : qsTr("Some extensions need a key or a setting, with a name that their website gives. They are kept in the keyring of this Pi, and Pit Crew itself cannot read them.")
        }
        Repeater {
            model: root.one ? root.one.keys.length : 0
            Column {
                id: secret
                required property int index
                readonly property var about: root.one && root.one.keys[index] || ({ name: "", value: "", kept: false })
                onAboutChanged: if (value.text !== about.value) value.text = about.value      // another key came in its place
                width: all.width
                spacing: 6
                Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: secret.about.name; font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: theme.ink }
                Item {
                    width: parent.width; height: value.height
                    LoginField {
                        id: value
                        objectName: "value"
                        anchors { left: parent.left; right: drop.left; rightMargin: 10 }
                        secret: true
                        font.pixelSize: theme.textBody
                        placeholderText: parent.parent.about.kept ? qsTr("In the keyring. Type here to replace it.") : qsTr("Paste it here")
                        Accessible.name: parent.parent.about.name
                        onTextEdited: root.addons.typed(parent.parent.about.name, text)
                    }
                    SmallBtn { id: drop; anchors { right: parent.right; verticalCenter: parent.verticalCenter } label: qsTr("Remove"); onClicked: root.addons.dropKey(secret.about.name) }
                }
            }
        }
        Repeater {                                   // the settings that a file asks for
            model: root.one ? root.one.fields.length : 0
            Column {
                id: field
                required property int index
                readonly property var about: root.one && root.one.fields[index] || root.nothing
                readonly property bool typing: about.type === "string" || about.type === "number"
                readonly property string label: about.required ? qsTr("%1 (required)").arg(about.title) : about.title
                onAboutChanged: if (entry.text !== about.value) entry.text = about.value
                width: all.width
                spacing: 6
                Setting {
                    visible: field.about.type === "boolean"
                    title: field.label; hint: field.about.about
                    Switch { objectName: "option"; on: field.about.on; onClicked: root.addons.set(field.about.key, !on) }
                }
                Text { visible: field.about.type !== "boolean"; width: parent.width; wrapMode: Text.WordWrap; textFormat: Text.PlainText; text: field.label; font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: theme.ink }
                Words { visible: field.about.type !== "boolean" && text !== ""; font.pixelSize: theme.textHint; text: field.about.about }
                LoginField {
                    id: entry
                    objectName: "entry"
                    visible: field.typing
                    width: parent.width
                    secret: field.about.secret
                    font.pixelSize: theme.textBody
                    placeholderText: field.about.kept ? qsTr("In the keyring. Type here to replace it.") : field.about.range
                    Accessible.name: field.label
                    Accessible.description: field.about.about
                    onTextEdited: root.addons.set(field.about.key, text)
                }
                Repeater {
                    model: field.about.paths.length
                    Item {
                        id: chosen
                        required property int index
                        width: field.width; height: Math.max(away.height, where.implicitHeight)
                        Text { id: where; anchors { left: parent.left; right: away.left; rightMargin: 10; verticalCenter: parent.verticalCenter } wrapMode: Text.WrapAnywhere; textFormat: Text.PlainText; text: field.about.paths[chosen.index] || ""; font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink; Accessible.role: Accessible.StaticText; Accessible.name: text }
                        SmallBtn { id: away; anchors { right: parent.right; verticalCenter: parent.verticalCenter } label: qsTr("Remove"); onClicked: root.addons.dropPath(field.about.key, chosen.index) }
                    }
                }
                SmallBtn { objectName: "path"; visible: !field.typing && field.about.type !== "boolean"; label: field.about.type === "file" ? qsTr("Choose a file…") : qsTr("Choose a folder…"); onClicked: root.addons.choosePath(field.about.key) }
            }
        }
        Item {
            visible: !!root.one && !root.file
            width: parent.width; height: newKey.height
            function add() { if (newKey.text.trim() !== "" && root.addons.addKey(newKey.text)) newKey.clear() }
            LoginField { id: newKey; objectName: "newKey"; anchors { left: parent.left; right: more.left; rightMargin: 10 } font.pixelSize: theme.textBody; placeholderText: qsTr("Name of another key or setting"); onAccepted: parent.add() }
            SmallBtn { id: more; objectName: "addKey"; anchors { right: parent.right; verticalCenter: parent.verticalCenter } label: qsTr("Add"); onClicked: parent.add() }
        }

        Heading { visible: !!root.one && !root.one.web; topPadding: 6; text: qsTr("What it may do") }
        Column {
            visible: !!root.one && !root.one.web
            width: parent.width
            Setting {
                title: qsTr("Use the network")
                hint: qsTr("The internet and your home network, but not this Pi itself.")
                Switch { objectName: "network"; on: !!root.one && root.one.network; onClicked: root.addons.allow("network", !on) }
            }
            Setting {
                title: qsTr("Change files in the folder of Pit Crew")
                hint: crew.folder
                Switch { objectName: "work"; on: !!root.one && root.one.work; onClicked: root.addons.allow("work", !on) }
            }
            Repeater {
                model: root.one ? root.one.folders.length : 0
                Setting {
                    id: folder
                    required property int index
                    readonly property var about: root.one && root.one.folders[index] || ({ path: "", write: false })
                    objectName: "folderRow"
                    title: about.path
                    hint: about.write ? qsTr("It may read and change the files.") : qsTr("It may only read the files.")
                    Row {
                        spacing: 8
                        SmallBtn { objectName: "write"; label: folder.about.write ? qsTr("Only read") : qsTr("Allow changes"); onClicked: root.addons.folderWrite(folder.index, !folder.about.write) }
                        SmallBtn { label: qsTr("Remove"); onClicked: root.addons.dropFolder(folder.index) }
                    }
                }
            }
        }
        Flow {
            visible: !!root.one && !root.one.web
            width: parent.width
            spacing: 10
            Btn { objectName: "addFolder"; label: qsTr("Add a folder…"); onClicked: root.addons.addFolder() }
            Btn { objectName: "addFile"; label: qsTr("Add a file…"); onClicked: root.addons.addFile() }
        }
        Words { visible: root.file && !!root.one && root.one.fetches; font.pixelSize: theme.textHint; text: qsTr("The first time it gets its parts from the internet, also when it may not use the network.") }
        Words { visible: !!root.one && !root.one.web; font.pixelSize: theme.textHint; text: qsTr("It sees nothing else of your files. It has an empty folder of its own to keep things in.") }

        Heading { visible: !!root.one && root.one.tools.length > 0; topPadding: 6; text: qsTr("What Pit Crew can ask it") }
        Repeater {
            model: root.one ? root.one.tools.length : 0
            Column {
                required property int index
                readonly property var about: root.one && root.one.tools[index] || ({ name: "", about: "" })
                objectName: "tool"
                width: all.width
                Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: parent.about.name; font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink; Accessible.role: Accessible.StaticText; Accessible.name: text }
                Text { visible: text !== ""; width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText; text: parent.about.about; font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted; Accessible.role: Accessible.StaticText; Accessible.name: text }
            }
        }

        WarnBox {
            visible: !!root.one
            width: parent.width
            title: qsTr("Only add an extension that you trust")
            text: root.one && root.one.web ? qsTr("What Pit Crew asks it goes to this website, and what it answers goes to the provider of your model.")
                : qsTr("It is a program of someone else. With the network it can send what it may read to others, and what it answers goes to the provider of your model.")
        }
        Heading { visible: !!root.one && root.one.words !== ""; text: qsTr("What the extension said") }
        Exact { objectName: "said"; visible: !!root.one && root.one.words !== ""; text: root.one ? root.one.words : "" }
        Flow {
            visible: !!root.one
            width: parent.width
            spacing: 10
            Btn {
                objectName: "check"
                primary: true
                opacity: root.idle ? 1 : 0.5
                label: crew.busy === "checking" ? qsTr("Checking…") : root.one && root.one.id ? qsTr("Check and save") : qsTr("Check and add")
                onClicked: if (root.idle) root.addons.check(called.text)
            }
            Btn { objectName: "leave"; label: qsTr("Cancel"); onClicked: if (root.idle) root.back() }
            Btn { objectName: "removeAddon"; visible: !!root.one && root.one.id !== ""; label: qsTr("Remove the extension"); onClicked: if (root.idle) root.removing(root.one) }
        }
        Item { width: 1; height: 4 }
    }
}
