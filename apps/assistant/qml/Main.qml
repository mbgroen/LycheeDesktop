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

    property bool choosing: false          // the page with the key, the model and the folder
    readonly property bool setup: choosing || crew.looked && !crew.hasKey
    readonly property string page: setup ? "setup" : "chat"
    readonly property string wrench: "M14.7 6.3a4.5 4.5 0 0 0-5.9 5.7L3.6 17.2a2 2 0 0 0 3.2 3.2L12 15.2a4.5 4.5 0 0 0 5.7-5.9l-2.7 2.7-2.5-.5-.5-2.5zM19 3v4M17 5h4"
    readonly property string name: {
        const c = crew.chats.find(x => x.id === crew.current);
        return setup ? qsTr("Key, model and folder") : c ? c.title : qsTr("New conversation");
    }

    Connections {
        target: crew
        function onFailed(text) { toast.say(text, true) }
        function onDone(text) { toast.say(text, false); win.choosing = false }
    }
    Shortcut { sequence: "Ctrl+N"; onActivated: side.fresh() }

    // ---- the conversations -------------------------------------------------------
    Item {
        id: side
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 18; topMargin: 8; leftMargin: 10 }
        width: Math.min(Math.round(250 * Math.max(1, theme.textScale)), Math.round(win.width * 0.34))
        function fresh() {
            if (crew.busy !== "" || !crew.hasKey) return;
            win.choosing = false;
            crew.newChat();
            chat.begin();
        }
        function show(id) {
            if (crew.busy !== "") return;
            win.choosing = false;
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
                readonly property bool chosen: !win.setup && modelData.id === crew.current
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
        Rectangle {
            id: choices
            objectName: "choices"
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 10; rightMargin: 10 }
            height: about.implicitHeight + 20
            radius: theme.radiusControl
            color: win.setup ? theme.soft : choicesArea.containsMouse ? theme.field : "transparent"
            Behavior on color { ColorAnimation { duration: theme.fast } }
            function toggle() { win.choosing = !win.choosing }
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: qsTr("Key, model and folder")
            Accessible.onPressAction: toggle()
            Keys.onSpacePressed: toggle()
            Keys.onReturnPressed: toggle()
            FocusRing { anchors.margins: 0 }
            Icon { id: gear; x: 14; anchors.verticalCenter: parent.verticalCenter; size: 18; color: theme.muted; path: "M4 7h10M18 7h2M4 17h2M10 17h10M16 5v4M8 15v4" }
            Column {
                id: about
                anchors { left: gear.right; leftMargin: 13; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: qsTr("Key, model and folder")
                    font.family: "Inter"; font.pixelSize: theme.textBody; color: win.setup ? theme.dark : theme.ink
                }
                Text {
                    width: parent.width; elide: Text.ElideMiddle; visible: crew.hasKey; textFormat: Text.PlainText
                    text: crew.folder
                    font.family: "Inter"; font.pixelSize: theme.textSmall; color: theme.muted
                }
            }
            MouseArea { id: choicesArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: choices.toggle() }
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
            anchors { left: tile.right; leftMargin: 14; right: help.left; rightMargin: 14; verticalCenter: tile.verticalCenter }
            Text {
                width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; maximumLineCount: 1
                text: win.name
                font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            Text {
                width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                visible: !win.setup
                text: {
                    const m = crew.models.find(x => x.value === crew.chosenModel);
                    return crew.providerName + (crew.chosenModel ? "  ·  " + (m ? m.label : crew.chosenModel) : "");
                }
                font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
            }
        }
        HelpButton { id: help; anchors { right: parent.right; rightMargin: 22; verticalCenter: tile.verticalCenter } page: win.page }

        Chat {
            id: chat
            objectName: "chat"
            visible: !win.setup
            anchors { top: tile.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 26; rightMargin: 26; bottomMargin: 20 }
            onLink: (address) => question.askLink(address)
        }
        Setup {
            objectName: "setup"
            visible: win.setup
            anchors { top: tile.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 26; rightMargin: 26; bottomMargin: 20 }
        }
    }

    // ---- one question at a time ---------------------------------------------------------
    Basic.Popup {
        id: question
        objectName: "question"
        property string gone: ""
        property string address: ""
        property string heading: ""
        property string words: ""
        function askAbout(c) { if (crew.busy !== "") return; gone = c.id; address = ""; heading = qsTr("Delete this conversation?"); words = c.title + "\n\n" + qsTr("This cannot be undone. The files in your folder stay."); open() }
        function askLink(a) { gone = ""; address = a; heading = qsTr("Open this address in your browser?"); words = crew.plain(a); open() }
        function yes() { close(); if (gone) crew.remove(gone); else crew.openLink(address) }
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
                Btn { objectName: "yes"; primary: true; label: question.gone ? qsTr("Delete") : qsTr("Open"); onClicked: question.yes() }
                Btn { id: no; label: qsTr("Cancel"); onClicked: question.close() }
            }
        }
    }

    Toast { id: toast; z: 10 }
}
