pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// One conversation: what was said and done, the question for permission, and the field to type in.
Item {
    id: root
    signal link(string address)

    readonly property bool answering: crew.busy === "answering" || crew.busy === "stopping"
    readonly property var ask: crew.asks.length > 0 ? crew.asks[0] : null
    readonly property string mono: "DejaVu Sans Mono"
    function begin() { field.forceActiveFocus() }
    function send() {
        if (crew.ask(field.text)) { field.clear(); rows.follow = true; rows.toEnd() }
    }
    Component.onCompleted: begin()

    // ---- what was said and done ---------------------------------------------------
    ListView {
        id: rows
        objectName: "rows"
        property bool follow: true            // stay at the newest line, until someone scrolls up
        function toEnd() { Qt.callLater(rows.positionViewAtEnd) }
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: below.top; bottomMargin: 12 }
        clip: true
        spacing: 10
        cacheBuffer: 600
        reuseItems: false
        boundsBehavior: Flickable.StopAtBounds
        model: crew.model
        Basic.ScrollBar.vertical: ScrollLine { flick: rows }
        onMovementEnded: follow = atYEnd
        onContentHeightChanged: if (follow) toEnd()
        onHeightChanged: if (follow) toEnd()
        WheelHandler { onWheel: (e) => { e.accepted = false; if (e.angleDelta.y > 0) rows.follow = false; else Qt.callLater(() => { if (rows.atYEnd) rows.follow = true }) } }
        Connections { target: crew.model; function onModelReset() { rows.follow = true } }
        activeFocusOnTab: contentHeight > height
        Accessible.role: Accessible.List
        Accessible.name: qsTr("Conversation")
        function by(d) { follow = false; contentY = Math.max(originY, Math.min(originY + contentHeight - height, contentY + d)); if (atYEnd) follow = true }
        Keys.onUpPressed: by(-60)
        Keys.onDownPressed: by(60)
        Keys.onPressed: (e) => { if (e.key === Qt.Key_PageUp || e.key === Qt.Key_PageDown) { by((e.key === Qt.Key_PageUp ? -0.9 : 0.9) * height); e.accepted = true } }
        FocusRing {}

        delegate: Loader {
            id: row
            required property string kind
            required property string text
            required property string title
            required property string state
            required property string detail
            width: rows.width
            sourceComponent: kind === "me" ? mine : kind === "text" ? words : kind === "code" ? code : kind === "tool" ? tool : bad

            component Selectable: TextEdit {
                EditMenu {}
                readOnly: true
                selectByMouse: true
                activeFocusOnPress: true
                wrapMode: TextEdit.Wrap
                textFormat: TextEdit.PlainText
                font.family: "Inter"; font.pixelSize: theme.textBody
                color: theme.ink
                selectionColor: theme.accent
                selectedTextColor: "white"
                Accessible.role: Accessible.StaticText
                Accessible.name: getText(0, length)
            }
            Component {
                id: mine
                Item {
                    implicitHeight: bubble.height
                    Rectangle {
                        id: bubble
                        anchors.right: parent.right
                        width: Math.min(measure.implicitWidth + 32, parent.width * 0.8)
                        height: said.implicitHeight + 20
                        radius: theme.radiusCard
                        color: theme.soft
                        Text { id: measure; visible: false; text: row.text; textFormat: Text.PlainText; font: said.font }
                        Selectable { id: said; x: 16; y: 10; width: parent.width - 32; text: row.text; color: theme.dark }
                    }
                }
            }
            Component {
                id: words
                Selectable {
                    textFormat: TextEdit.MarkdownText
                    text: row.text
                    onLinkActivated: (address) => root.link(address)
                    HoverHandler { cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : Qt.IBeamCursor }
                }
            }
            Component {
                id: code
                Rectangle {
                    implicitHeight: lines.implicitHeight + 24
                    radius: theme.radiusControl
                    color: theme.field
                    Selectable { id: lines; x: 14; y: 12; width: parent.width - 28 - copy.width; wrapMode: TextEdit.WrapAnywhere; text: row.text; font.family: root.mono; font.pixelSize: theme.textSmall }
                    SmallBtn { id: copy; anchors { right: parent.right; top: parent.top; margins: 6 } color: theme.card; label: qsTr("Copy"); onClicked: { crew.copy(row.text); Accessible.announce(qsTr("Copied")) } }
                }
            }
            Component {
                id: tool
                Rectangle {
                    id: did
                    property bool open: false
                    readonly property bool more: row.detail !== "" || row.text !== ""
                    implicitHeight: inside.height
                    radius: theme.radiusControl
                    color: "transparent"
                    border.color: theme.line
                    Column {
                        id: inside
                        width: parent.width
                        Item {
                            id: head
                            objectName: "tool"
                            width: parent.width
                            height: Math.max(theme.heightControl, headText.implicitHeight + 16)
                            activeFocusOnTab: did.more
                            Accessible.role: Accessible.Button
                            Accessible.name: headText.text + ", " + status.text
                            Accessible.onPressAction: did.open = !did.open
                            Keys.onSpacePressed: did.open = !did.open
                            Keys.onReturnPressed: did.open = !did.open
                            FocusRing { anchors.margins: 0 }
                            Icon { id: arrow; x: 12; anchors.verticalCenter: parent.verticalCenter; size: 16; stroke: 2; color: theme.muted; opacity: did.more ? 1 : 0; path: did.open ? "M6 9.500l6 6 6-6" : "M9.500 6l6 6-6 6" }
                            Text {
                                id: headText
                                anchors { left: arrow.right; leftMargin: 8; right: status.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                elide: Text.ElideRight; textFormat: Text.PlainText; maximumLineCount: 1
                                text: row.title
                                font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.ink
                            }
                            Text {
                                id: status
                                anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                                text: row.state === "completed" ? qsTr("Done") : row.state === "failed" ? qsTr("Did not work") : row.state === "stopped" ? qsTr("Stopped") : qsTr("Busy…")
                                font.family: "Inter"; font.pixelSize: theme.textSmall; font.weight: Font.DemiBold
                                color: row.state === "completed" ? theme.ok : row.state === "failed" ? theme.danger : theme.muted
                            }
                            MouseArea { anchors.fill: parent; enabled: did.more; cursorShape: Qt.PointingHandCursor; onClicked: did.open = !did.open }
                        }
                        Repeater {
                            model: did.open ? [row.detail, row.text].filter(t => t !== "") : []
                            Item {
                                id: piece
                                required property string modelData
                                width: inside.width
                                height: pieceText.implicitHeight + 14
                                Selectable { id: pieceText; x: 14; width: parent.width - 28; wrapMode: TextEdit.WrapAnywhere; text: piece.modelData; font.family: root.mono; font.pixelSize: theme.textSmall; color: theme.muted }
                            }
                        }
                    }
                }
            }
            Component {
                id: bad
                Selectable { text: row.text; color: theme.muted; font.pixelSize: theme.textHint }
            }
        }
    }

    // Nothing said yet
    Column {
        visible: rows.count === 0 && !root.answering
        anchors { left: rows.left; right: rows.right; verticalCenter: rows.verticalCenter }
        spacing: 10
        Text {
            width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            text: crew.problem || (crew.busy !== "" ? qsTr("One moment…") : qsTr("What can Pit Crew do for you?"))
            font.family: "Inter"; font.pixelSize: crew.problem ? theme.textBody : theme.textTitle; font.weight: Font.DemiBold; color: theme.ink
            Accessible.role: Accessible.StaticText; Accessible.name: text
        }
        Text {
            visible: crew.problem === ""
            width: Math.min(parent.width, 520); anchors.horizontalCenter: parent.horizontalCenter; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            text: qsTr("Ask something, or let it work with the files in your folder. It asks before it changes a file or runs a command.")
            font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
            Accessible.role: Accessible.StaticText; Accessible.name: text
        }
    }

    Column {
        id: below
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        spacing: 10

        // ---- may it? ------------------------------------------------------------------
        Rectangle {
            id: permission
            objectName: "permission"
            visible: root.ask !== null
            width: parent.width
            height: asked.implicitHeight + 32
            radius: theme.radiusCard
            color: theme.warnSoft
            border.color: theme.warn
            // Not at once: a key that was meant for the text field must not allow anything
            property bool settled: false
            readonly property string number: root.ask ? root.ask.id : ""      // the same while it is the same question
            onNumberChanged: {
                settled = false;
                if (number === "") return;
                settle.restart();
                Accessible.announce(qsTr("Pit Crew asks for permission") + ": " + root.ask.what);
            }
            Timer { id: settle; interval: 600; onTriggered: permission.settled = true }
            function reply(yes, always) { if (settled && root.ask) crew.reply(root.ask.id, yes, always) }
            Column {
                id: asked
                x: 18; y: 16
                width: parent.width - 36
                spacing: 10
                Text {
                    id: heading
                    width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText
                    text: root.ask ? root.ask.what + "?" : ""
                    font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.Bold; color: theme.ink
                    Accessible.role: Accessible.Heading; Accessible.name: qsTr("Pit Crew asks for permission") + ": " + text
                }
                Rectangle {
                    visible: root.ask !== null && root.ask.detail !== ""
                    width: parent.width
                    height: Math.min(detail.implicitHeight + 20, 170, Math.max(50, root.height - heading.height - buttons.height - 52 - (typing.visible ? typing.height + 10 : 0)))
                    radius: theme.radiusSmall
                    color: theme.card
                    Flickable {
                        id: scroll
                        anchors { fill: parent; margins: 10; rightMargin: 20 }
                        contentHeight: detail.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        Basic.ScrollBar.vertical: ScrollLine { flick: scroll; gap: 5 }
                        activeFocusOnTab: contentHeight > height
                        Accessible.role: Accessible.StaticText
                        Accessible.name: detail.text
                        Keys.onUpPressed: contentY = Math.max(0, contentY - 40)
                        Keys.onDownPressed: contentY = Math.min(Math.max(0, contentHeight - height), contentY + 40)
                        FocusRing {}
                        Text { id: detail; width: parent.width; wrapMode: Text.WrapAnywhere; textFormat: Text.PlainText; text: root.ask ? root.ask.detail : ""; font.family: root.mono; font.pixelSize: theme.textSmall; color: theme.ink }
                    }
                }
                Flow {
                    id: buttons
                    width: parent.width
                    spacing: 10
                    opacity: permission.settled ? 1 : 0.5
                    Btn { objectName: "allow"; primary: true; label: qsTr("Allow"); onClicked: permission.reply(true, false) }
                    Btn { objectName: "always"; label: root.ask && root.ask.tool === "shell" ? qsTr("Allow all commands in this conversation") : qsTr("Always allow this in this conversation"); onClicked: permission.reply(true, true) }
                    Btn { objectName: "refuse"; label: qsTr("Refuse"); onClicked: permission.reply(false, false) }
                }
            }
        }

        Row {
            visible: root.answering && root.ask === null
            spacing: 8
            Rectangle {
                width: 8; height: 8; radius: 4; anchors.verticalCenter: parent.verticalCenter; color: theme.accent
                SequentialAnimation on opacity {
                    running: root.answering && theme.normal > 0; loops: Animation.Infinite
                    NumberAnimation { to: 0.25; duration: 600 }      // own
                    NumberAnimation { to: 1; duration: 600 }         // own
                }
            }
            Text {
                text: crew.busy === "stopping" ? qsTr("Stopping…") : crew.thinks ? qsTr("Pit Crew is thinking…") : qsTr("Pit Crew is busy…")
                font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
                Accessible.role: Accessible.StaticText; Accessible.name: text
            }
        }
        Row {
            visible: crew.always
            spacing: 10
            Text { anchors.verticalCenter: parent.verticalCenter; text: qsTr("Some things are always allowed in this conversation."); font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted }
            SmallBtn { objectName: "askAgain"; label: qsTr("Ask again"); onClicked: crew.askAgain() }
        }

        // ---- the question ---------------------------------------------------------------
        Rectangle {
            id: typing
            visible: root.ask === null || root.height > 400      // own: on a small screen the question for permission needs the room
            width: parent.width
            height: Math.max(typed.height, theme.heightControl) + 16
            radius: theme.radiusCard
            color: theme.field
            border.width: 2
            border.color: field.activeFocus ? theme.accent : theme.highContrast ? theme.border : "transparent"
            Flickable {
                id: typed
                anchors { left: parent.left; right: go.left; leftMargin: 8; rightMargin: 14; verticalCenter: parent.verticalCenter }
                height: Math.min(field.implicitHeight, 150)
                contentHeight: field.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Basic.ScrollBar.vertical: ScrollLine { flick: typed; gap: 2 }
                Basic.TextArea.flickable: Basic.TextArea {
                    id: field
                    objectName: "field"
                    EditMenu {}
                    enabled: crew.ready || crew.busy !== ""
                    placeholderText: qsTr("Type your question")
                    placeholderTextColor: theme.faint
                    wrapMode: TextEdit.Wrap
                    textFormat: TextEdit.PlainText
                    font.family: "Inter"; font.pixelSize: theme.textBody
                    color: theme.ink
                    selectionColor: theme.accent
                    selectedTextColor: "white"
                    background: null
                    Accessible.name: placeholderText
                    KeyNavigation.priority: KeyNavigation.BeforeItem
                    KeyNavigation.tab: go
                    Keys.onPressed: (e) => {
                        if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !(e.modifiers & Qt.ShiftModifier)) { e.accepted = true; root.send() }
                    }
                }
            }
            Btn {
                id: go
                objectName: "go"
                anchors { right: parent.right; rightMargin: 8; bottom: parent.bottom; bottomMargin: 8 }
                primary: !root.answering
                label: root.answering ? qsTr("Stop") : qsTr("Send")
                opacity: root.answering ? (crew.busy === "stopping" ? 0.5 : 1) : crew.ready && crew.busy === "" && field.text.trim() !== "" ? 1 : 0.5
                onClicked: root.answering ? crew.stop() : root.send()
            }
        }
    }
}
