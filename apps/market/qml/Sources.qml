import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// Advanced: the sources that software and updates come from. Turn one off, or add one from
// the instructions of its maker. The texts of a source are from its maker: always PlainText.
Flickable {
    id: page

    readonly property var found: market.newSource           // what was pasted, after checking it
    readonly property bool fits: !!found.source
    property bool adding: false
    property var asking: ({})                               // {action, file, option}: waits for your password
    property string shown: ""                               // the file whose options are in sight

    function close() { adding = false; paste.text = ""; market.checkSource(""); }
    function ask(action, file, option) {
        if (market.busy !== "") return;
        asking = { action: action, file: file, option: option || "" };
        if (!market.sourcePassword && action !== "remove") go("");
    }
    function go(word) {
        if (asking.option) market.setSourceOption(asking.file, asking.option, asking.action === "on", word);
        else market.changeSource(asking.action, asking.file, word);
    }
    function toEnd() { contentY = Math.max(0, contentHeight - height); }        // the form is below the list
    onContentHeightChanged: if (adding) Qt.callLater(toEnd)
    onVisibleChanged: { asking = {}; shown = ""; close(); if (visible) market.readSources(); }
    Component.onCompleted: if (visible) market.readSources()     // Market opened on this page
    Connections {
        target: market
        // Added: the form has done its work
        function onSourceDone() { if (page.visible) { page.adding = false; paste.text = ""; page.asking = {}; } }
    }

    contentHeight: body.implicitHeight + 20
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Basic.ScrollBar.vertical: ScrollLine { flick: page; gap: 4 }

    component Words: Text {
        width: parent.width
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        font.family: "Inter"; font.pixelSize: theme.textBody; color: win.ink
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }

    // Your password, the button that does it, and Cancel
    component Confirm: Row {
        id: confirm
        property string label: ""
        signal accepted(string word)
        signal cancelled()
        spacing: 8
        function go() {
            if (market.busy !== "" || market.queued || (market.sourcePassword && secret.text === "")) return;
            const word = secret.text;
            secret.text = "";                               // a password never stays in a field
            confirm.accepted(word);
        }
        onVisibleChanged: secret.text = ""
        Basic.TextField {
            id: secret
            EditMenu {}
            visible: market.sourcePassword
            width: 240; height: theme.heightControl
            echoMode: TextInput.Password
            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
            placeholderText: qsTr("Your password")
            Accessible.name: placeholderText
            font.family: "Inter"; font.pixelSize: theme.textBody; color: win.ink
            placeholderTextColor: win.muted
            background: Rectangle { radius: theme.radiusControl; color: theme.field; border.width: secret.activeFocus ? 2 : 0; border.color: theme.accent }
            onAccepted: confirm.go()
        }
        Btn {
            primary: true
            label: confirm.label
            opacity: market.busy !== "" || market.queued || (market.sourcePassword && secret.text === "") ? 0.5 : 1
            onClicked: confirm.go()
        }
        Btn { label: qsTr("Cancel"); onClicked: { secret.text = ""; confirm.cancelled(); } }
    }

    Column {
        id: body
        x: 8
        width: page.width - 16
        spacing: 14

        Words { color: win.muted; text: qsTr("Software and updates come from these sources.") }
        // It asks for your password, which is never kept: so it cannot wait in the queue itself
        Words { visible: market.queued; text: qsTr("This can start when the queue is finished.") }

        Loader { width: parent.width; active: market.flathubOffered; visible: active; sourceComponent: FlathubCard {} }

        Repeater {
            model: market.sources
            delegate: Rectangle {
                id: row
                required property var modelData
                readonly property bool asked: page.asking.file === modelData.file && !page.asking.option
                readonly property bool open: page.shown === modelData.file
                width: body.width
                height: inside.implicitHeight + 24
                radius: theme.radiusCard
                color: theme.card
                border.color: win.line

                Column {
                    id: inside
                    x: 14; y: 12
                    width: parent.width - 28
                    spacing: 12

                    Item {
                        width: parent.width
                        height: Math.max(words.implicitHeight, theme.heightCompact)
                        Column {
                            id: words
                            anchors { left: parent.left; right: buttons.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            spacing: 2
                            Words { text: row.modelData.name; font.weight: Font.DemiBold; color: row.modelData.on ? win.ink : win.muted }
                            Words { text: row.modelData.address + "  ·  " + row.modelData.suites; font.pixelSize: theme.textHint; color: win.muted }
                        }
                        Row {
                            id: buttons
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            spacing: 12
                            Text {
                                visible: row.modelData.keep
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("Required")
                                font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: win.muted
                            }
                            SmallBtn {
                                visible: row.modelData.on && row.modelData.options.length > 0
                                anchors.verticalCenter: parent.verticalCenter
                                label: row.open ? qsTr("Fewer options") : qsTr("Options")
                                Accessible.name: label + ": " + row.modelData.name
                                onClicked: { page.asking = {}; page.shown = row.open ? "" : row.modelData.file; }
                            }
                            SmallBtn {
                                visible: row.modelData.own
                                anchors.verticalCenter: parent.verticalCenter
                                label: qsTr("Remove")
                                onClicked: page.ask("remove", row.modelData.file)
                            }
                            Switch {
                                visible: !row.modelData.keep || !row.modelData.on
                                anchors.verticalCenter: parent.verticalCenter
                                name: row.modelData.name
                                on: row.modelData.on
                                onClicked: page.ask(row.modelData.on ? "off" : "on", row.modelData.file)
                            }
                        }
                    }
                    Words {
                        visible: row.asked && page.asking.action !== "on"
                        text: qsTr("What you installed from this source stays, but gets no more updates.")
                    }
                    Confirm {
                        visible: row.asked
                        label: page.asking.action === "on" ? qsTr("Turn on") : page.asking.action === "off" ? qsTr("Turn off") : qsTr("Remove")
                        onAccepted: word => page.go(word)
                        onCancelled: page.asking = {}
                    }

                    // The parts of the source of Debian or Raspberry Pi
                    Column {
                        visible: row.open
                        width: parent.width
                        Words {
                            text: qsTr("Always on: %1").arg(row.modelData.always)
                            font.pixelSize: theme.textHint; color: win.muted
                        }
                        Repeater {
                            model: row.open ? row.modelData.options : []
                            delegate: Column {
                                id: part
                                required property var modelData
                                width: parent.width
                                spacing: 4
                                Setting {
                                    title: part.modelData.title
                                    hint: part.modelData.hint
                                    Switch {
                                        on: part.modelData.on
                                        onClicked: page.ask(part.modelData.on ? "off" : "on", row.modelData.file, part.modelData.key)
                                    }
                                }
                                Words {
                                    visible: go.visible && page.asking.action === "off" && part.modelData.key !== "source"
                                    text: qsTr("What you installed from this source stays, but gets no more updates.")
                                }
                                Confirm {
                                    id: go
                                    visible: page.asking.file === row.modelData.file && page.asking.option === part.modelData.key
                                    label: page.asking.action === "on" ? qsTr("Turn on") : qsTr("Turn off")
                                    onAccepted: word => page.go(word)
                                    onCancelled: page.asking = {}
                                }
                            }
                        }
                    }
                }
            }
        }

        Btn {
            visible: !page.adding
            label: qsTr("Add a source…")
            icon: "M12 5v14M5 12h14"
            onClicked: { page.asking = {}; page.adding = true; paste.forceActiveFocus(); }
        }

        Column {
            visible: page.adding
            width: parent.width
            spacing: 14
            Words { text: qsTr("Add a source"); font.weight: Font.Bold }
            Words {
                color: win.muted
                text: qsTr("Paste here what the maker's website says for Debian: the lines for the terminal, with the address of the key. Market only reads them and runs nothing.")
            }
            Rectangle {
                width: parent.width
                height: 132     // own
                radius: theme.radiusControl
                color: theme.field
                border.width: paste.activeFocus ? 2 : 0
                border.color: theme.accent
                Flickable {
                    id: pasted
                    anchors { fill: parent; margins: 4 }
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Basic.ScrollBar.vertical: ScrollLine { flick: pasted; gap: 0 }
                    Basic.TextArea.flickable: Basic.TextArea {
                        id: paste
                        EditMenu {}
                        textFormat: TextEdit.PlainText
                        wrapMode: TextEdit.Wrap
                        placeholderText: "deb https://…"
                        placeholderTextColor: win.muted
                        Accessible.name: qsTr("Add a source")
                        font.family: "Inter"; font.pixelSize: theme.textBody; color: win.ink
                        selectionColor: theme.soft; selectedTextColor: win.ink
                        background: null
                        KeyNavigation.priority: KeyNavigation.BeforeItem
                        KeyNavigation.tab: checkButton
                        // What was checked is no longer what is here
                        onTextChanged: if (page.found.address || page.found.why || market.checkingSource) market.checkSource("")
                    }
                }
            }
            Words { visible: market.checkingSource; color: win.muted; text: qsTr("Checking this source…") }
            Rectangle {     // why it cannot be added
                visible: !!page.found.why
                width: parent.width
                height: why.implicitHeight + 24
                radius: theme.radiusControl
                color: theme.soft
                Words { id: why; x: 14; width: parent.width - 28; anchors.verticalCenter: parent.verticalCenter; text: page.found.why || ""; color: theme.dark }
            }
            Row {
                visible: !page.fits
                spacing: 8
                Btn {
                    id: checkButton
                    primary: true
                    label: qsTr("Check")
                    opacity: paste.text.trim() === "" || market.checkingSource ? 0.5 : 1
                    onClicked: if (paste.text.trim() !== "" && !market.checkingSource) market.checkSource(paste.text)
                }
                Btn { label: qsTr("Cancel"); onClicked: page.close() }
            }

            Column {
                visible: page.fits
                width: parent.width
                spacing: 6
                Words { text: page.found.name || ""; font.weight: Font.DemiBold }
                Words {
                    font.pixelSize: theme.textHint; color: win.muted
                    text: [page.found.address || "", page.found.suites || "", qsTr("Packages: %1").arg(page.found.packages || 0)].join("  ·  ")
                }
                Words { text: qsTr("Whoever runs a source can change everything on this Pi, now and with every update. Only add it when you trust them.") }
            }
            Confirm {
                visible: page.fits
                label: qsTr("Add")
                onAccepted: word => market.addSource(word)
                onCancelled: page.close()
            }
        }
    }
}
