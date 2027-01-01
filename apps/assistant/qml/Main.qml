import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Window
import "../../common/qml"

// Pit Crew: the conversations on the left, the chosen one on the right.
// Texts use qsTr(); the translations are in ../i18n and ../../common/i18n.
AppWindow {
    id: win

    width: 1000
    height: 680
    minimumWidth: 760
    minimumHeight: 520
    visible: true
    title: "Pit Crew"

    property string chosen: ""             // "setup" (key, model and folder), "extensions", "options" (of this conversation), or "": the conversation
    readonly property string page: chosen || (crew.looked && !crew.hasKey ? "setup" : "chat")
    readonly property bool talking: page === "chat"
    readonly property string wrench: "M14.7 6.3a4.5 4.5 0 0 0-5.9 5.7L3.6 17.2a2 2 0 0 0 3.2 3.2L12 15.2a4.5 4.5 0 0 0 5.7-5.9l-2.7 2.7-2.5-.5-.5-2.5zM19 3v4M17 5h4"
    readonly property string name: {
        const c = crew.chats.find(x => x.id === crew.current);
        return page === "setup" ? qsTr("Key, model and folder") : page === "extensions" ? qsTr("Extensions") : page === "options" ? qsTr("Options of this conversation") : c ? c.title : qsTr("New conversation");
    }

    Connections {
        target: crew
        function onFailed(text) { toast.say(text, true) }
        function onDone(text) { toast.say(text, false); if (win.chosen === "setup") win.chosen = "" }
    }
    Connections { target: crew.addons; function onShowing() { win.chosen = "extensions" } }
    onClosing: close => {
        if (crew.busy === "installing") {       // stopping in the middle would leave it half installed
            close.accepted = false;
            toast.say(qsTr("Pit Crew is still installing. Wait until it is ready."), true);
        }
    }
    Shortcut { sequence: "Ctrl+N"; onActivated: side.fresh() }

    // ---- the conversations -------------------------------------------------------
    Item {
        id: side
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 18; topMargin: 8; leftMargin: 10 }
        width: Math.min(Math.round(250 * Math.max(1, theme.textScale)), Math.round(win.width * 0.34))
        function fresh() {
            if (crew.busy !== "" || !crew.hasKey) return;
            win.chosen = "";
            crew.newChat();
            chat.begin();
        }
        function show(id) {
            if (crew.busy !== "") return;
            win.chosen = "";
            if (id !== crew.current) crew.open(id);
        }

        Btn {
            id: fresh
            objectName: "new"
            anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 8; leftMargin: 10; rightMargin: 10 }
            label: qsTr("New conversation")
            icon: "M12 5v14M5 12h14"
            opacity: crew.busy === "" && crew.hasKey ? 1 : 0.5
            onClicked: side.fresh()
        }
        ListView {
            id: list
            objectName: "chats"
            anchors { left: parent.left; right: parent.right; top: fresh.bottom; bottom: choices.top; topMargin: 12; bottomMargin: 8; leftMargin: 10; rightMargin: 10 }
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            model: crew.chats
            Basic.ScrollBar.vertical: ScrollLine { flick: list; gap: 0 }
            // One stop for the Tab key; the arrow keys walk, Enter opens, Delete throws away
            activeFocusOnTab: count > 0
            keyNavigationEnabled: true
            onActiveFocusChanged: if (activeFocus && currentIndex < 0) currentIndex = 0
            Accessible.role: Accessible.List
            Accessible.name: qsTr("Conversations")
            Keys.onReturnPressed: if (currentIndex >= 0) side.show(crew.chats[currentIndex].id)
            Keys.onSpacePressed: if (currentIndex >= 0) side.show(crew.chats[currentIndex].id)
            Keys.onDeletePressed: if (currentIndex >= 0) question.askAbout(crew.chats[currentIndex])
            delegate: Rectangle {
                id: entry
                required property var modelData
                required property int index
                readonly property bool chosen: win.talking && modelData.id === crew.current
                readonly property bool reached: list.activeFocus && list.currentIndex === index
                width: list.width
                height: names.implicitHeight + 16
                radius: theme.radiusControl
                color: chosen ? theme.soft : (area.containsMouse || bin.hovered ? theme.field : "transparent")
                border { width: reached ? 2 : 0; color: theme.dark }
                Behavior on color { ColorAnimation { duration: theme.fast } }
                Accessible.role: Accessible.ListItem
                Accessible.name: modelData.title + ", " + modelData.when
                Accessible.selected: chosen
                Accessible.focusable: true
                Accessible.focused: reached
                Accessible.onPressAction: side.show(modelData.id)
                Column {
                    id: names
                    anchors { left: parent.left; right: bin.left; leftMargin: 12; rightMargin: 4; verticalCenter: parent.verticalCenter }
                    Text {
                        width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; maximumLineCount: 1
                        text: entry.modelData.title
                        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: entry.chosen ? Font.DemiBold : Font.Normal
                        color: entry.chosen ? theme.dark : theme.ink
                    }
                    Text { text: entry.modelData.when; font.family: "Inter"; font.pixelSize: theme.textSmall; color: theme.muted }
                }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { list.currentIndex = entry.index; side.show(entry.modelData.id) } }
                Item {
                    id: bin
                    readonly property alias hovered: binArea.containsMouse
                    anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                    width: 30; height: 30
                    visible: area.containsMouse || hovered || entry.chosen || entry.reached
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Delete the conversation")
                    Accessible.onPressAction: question.askAbout(entry.modelData)
                    Icon { anchors.centerIn: parent; size: 16; color: bin.hovered ? theme.danger : theme.muted; path: "M5 7h14M10 7V5h4v2M7 7l1 12h8l1-12M10.500 10.500v5M13.500 10.500v5" }
                    MouseArea { id: binArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: question.askAbout(entry.modelData) }
                }
            }
        }

        // What it works with
        component SideRow: Rectangle {
            id: row
            property string where
            property string label
            property string about
            property string icon
            width: parent.width
            height: texts.implicitHeight + 20
            radius: theme.radiusControl
            color: win.page === where ? theme.soft : rowArea.containsMouse ? theme.field : "transparent"
            Behavior on color { ColorAnimation { duration: theme.fast } }
            function toggle() { win.chosen = win.chosen === where ? "" : where }
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: label
            Accessible.onPressAction: toggle()
            Keys.onSpacePressed: toggle()
            Keys.onReturnPressed: toggle()
            FocusRing { anchors.margins: 0 }
            Icon { id: sign; x: 14; anchors.verticalCenter: parent.verticalCenter; size: 18; color: theme.muted; path: row.icon }
            Column {
                id: texts
                anchors { left: sign.right; leftMargin: 13; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: row.label
                    font.family: "Inter"; font.pixelSize: theme.textBody; color: win.page === row.where ? theme.dark : theme.ink
                }
                Text {
                    width: parent.width; elide: Text.ElideMiddle; visible: text !== ""; textFormat: Text.PlainText
                    text: row.about
                    font.family: "Inter"; font.pixelSize: theme.textSmall; color: theme.muted
                }
            }
            MouseArea { id: rowArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: row.toggle() }
        }
        Column {
            id: choices
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 10; rightMargin: 10 }
            spacing: 2
            SideRow {
                objectName: "extensionsRow"
                where: "extensions"
                label: qsTr("Extensions")
                about: crew.addons.list.filter(a => a.on).map(a => a.name).join(", ")
                icon: "M9 4a2 2 0 0 1 4 0v2h5v5h-2a2 2 0 0 0 0 4h2v5H4V6h5z"
            }
            SideRow {
                objectName: "choices"
                where: "setup"
                label: qsTr("Key, model and folder")
                about: crew.hasKey ? crew.folder : ""
                icon: "M4 7h10M18 7h2M4 17h2M10 17h10M16 5v4M8 15v4"
            }
        }
    }

    // ---- the page ------------------------------------------------------------------
    Rectangle {
        id: card
        anchors { left: side.right; leftMargin: 14; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 18; topMargin: 8 }
        radius: theme.radiusPanel
        color: theme.card
        border.color: theme.line
        clip: true

        IconTile { id: tile; x: 26; y: 20; size: 40; tint: "#4A6FA5"; path: win.wrench }
        Column {
            anchors { left: tile.right; leftMargin: 14; right: options.visible ? options.left : help.left; rightMargin: 14; verticalCenter: tile.verticalCenter }
            Text {
                width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; maximumLineCount: 1
                text: win.name
                font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            Text {
                objectName: "under"
                width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                visible: win.talking
                text: {
                    const m = crew.models.find(x => x.value === crew.modelHere);
                    return [crew.providerName, m ? m.label : crew.modelHere, crew.internet === "on" ? qsTr("Internet on") : crew.internet === "off" ? qsTr("Internet off") : ""].filter(t => t).join("  ·  ");
                }
                font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
            }
        }
        SmallBtn {
            id: options
            objectName: "options"
            visible: crew.hasKey && (win.talking || win.page === "options")
            anchors { right: help.left; rightMargin: 12; verticalCenter: tile.verticalCenter }
            label: win.talking ? qsTr("Options") : qsTr("Back")
            onClicked: { win.chosen = win.talking ? "options" : ""; if (win.talking) chat.begin() }
        }
        HelpButton { id: help; anchors { right: parent.right; rightMargin: 22; verticalCenter: tile.verticalCenter } page: win.page }

        Chat {
            id: chat
            objectName: "chat"
            visible: win.talking
            anchors { top: tile.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 26; rightMargin: 26; bottomMargin: 20 }
            onLink: (address) => question.askLink(address)
        }
        Options {
            objectName: "optionsPage"
            visible: win.page === "options"
            anchors { top: tile.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 26; rightMargin: 26; bottomMargin: 20 }
            onSetup: win.chosen = "setup"
        }
        Setup {
            objectName: "setup"
            visible: win.page === "setup"
            anchors { top: tile.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 26; rightMargin: 26; bottomMargin: 20 }
        }
        Extensions {
            objectName: "extensions"
            visible: win.page === "extensions"
            anchors { top: tile.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 26; rightMargin: 26; bottomMargin: 20 }
            onRemoving: (addon) => question.askRemove(addon)
        }
    }

    // ---- one question at a time ---------------------------------------------------------
    Basic.Popup {
        id: question
        objectName: "question"
        property string gone: ""
        property string address: ""
        property string addon: ""
        property string heading: ""
        property string words: ""
        function askAbout(c) { if (crew.busy !== "") return; gone = c.id; addon = ""; heading = qsTr("Delete this conversation?"); words = c.title + "\n\n" + qsTr("This cannot be undone. The files in your folder stay."); open() }
        function askLink(a) { gone = addon = ""; address = a; heading = qsTr("Open this address in your browser?"); words = crew.plain(a); open() }
        function askRemove(a) { gone = ""; addon = a.id; heading = qsTr("Remove this extension?"); words = crew.plain(a.name) + "\n\n" + qsTr("Its keys and what it kept in its own folder are deleted too."); open() }
        function yes() { close(); if (gone) crew.remove(gone); else if (addon) crew.addons.remove(addon); else crew.openLink(address) }
        modal: true
        focus: true
        anchors.centerIn: Basic.Overlay.overlay
        width: Math.min(460, win.width - 60)
        padding: 22
        Basic.Overlay.modal: Rectangle { color: Qt.rgba(0, 0, 0, 0.35); bottomLeftRadius: win.corner; bottomRightRadius: win.corner }
        background: Rectangle { radius: theme.radiusCard; color: theme.card; border.color: theme.line }
        onOpened: no.forceActiveFocus()
        contentItem: Column {
            spacing: 14
            Text { width: parent.width; wrapMode: Text.WordWrap; text: question.heading; font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink; Accessible.role: Accessible.Heading; Accessible.name: text }
            Text { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 10; elide: Text.ElideRight; textFormat: Text.PlainText; text: question.words; font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted; Accessible.role: Accessible.StaticText; Accessible.name: text }
            Flow {
                width: parent.width
                spacing: 10
                layoutDirection: Qt.RightToLeft
                Btn { objectName: "yes"; primary: true; label: question.gone ? qsTr("Delete") : question.addon ? qsTr("Remove") : qsTr("Open"); onClicked: question.yes() }
                Btn { id: no; label: qsTr("Cancel"); onClicked: question.close() }
            }
        }
    }

    Toast { id: toast; z: 10 }
}
