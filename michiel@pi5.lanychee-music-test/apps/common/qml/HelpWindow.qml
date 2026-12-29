import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Window

// The help in a window of its own, so it can stay next to the app: the topics on the
// left, on the window, and the chosen one on the right, a card with its title on the
// landscape. Opened by HelpButton.qml.
AppWindow {
    id: win

    property int chosen: 0
    readonly property var topics: appHelp.topics

    // Opens the help at the topic about this page (else the first one)
    function showFor(page) {
        const key = page.split(":")[0];
        const found = topics.findIndex(t => t.pages.indexOf(key) >= 0);
        choose(Math.max(0, found));
        show();
        raise();
        requestActivate();
        list.go(chosen);      // the keyboard starts on the topic: the arrows choose another
    }
    function choose(i) {
        if (i < 0 || i >= topics.length) return;
        chosen = i;
        reading.contentY = 0;
    }
    function scrollBy(step) {
        reading.contentY = Math.max(0, Math.min(reading.contentHeight - reading.height, reading.contentY + step));
    }

    width: 900
    height: 640
    minimumWidth: 640
    minimumHeight: 420
    title: appHelp.title
    Component.onCompleted: appHelp.watch(win)

    Shortcut { sequences: [StandardKey.Cancel, StandardKey.Close]; onActivated: win.close() }
    // These scroll the text from anywhere in the window
    Shortcut { sequences: [StandardKey.MoveToNextPage]; onActivated: win.scrollBy(reading.height * 0.9) }
    Shortcut { sequences: [StandardKey.MoveToPreviousPage]; onActivated: win.scrollBy(-reading.height * 0.9) }

    Rectangle {
        id: side
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 14; topMargin: 6 }
        width: Math.round(200 * Math.max(1, theme.textScale))
        color: "transparent"      // the list lies on the window, only the page is a card

        Flickable {
            id: sideScroll
            anchors { fill: parent; margins: 6 }
            contentHeight: list.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollLine { flick: sideScroll; gap: -2 }
            Accessible.role: Accessible.PageTabList
            Accessible.name: qsTr("Help topics")

            Column {
                id: list
                width: parent.width
                spacing: 2

                // One stop for the Tab key; the arrow keys choose a topic
                function go(i) {
                    const item = entries.itemAt(i);
                    if (!item) return;
                    item.forceActiveFocus();
                    win.choose(i);
                    sideScroll.contentY = Math.max(0, Math.min(Math.max(sideScroll.contentY, item.y + item.height - sideScroll.height), item.y));
                }

                Repeater {
                    id: entries
                    model: win.topics
                    delegate: Rectangle {
                        id: entry
                        required property var modelData
                        required property int index
                        readonly property bool current: win.chosen === index
                        width: list.width
                        height: name.implicitHeight + 16
                        radius: theme.radiusControl
                        color: current ? theme.soft : (area.containsMouse ? theme.subtle : "transparent")
                        activeFocusOnTab: current
                        Accessible.role: Accessible.PageTab
                        Accessible.name: modelData.title
                        Accessible.selected: current
                        Accessible.onPressAction: win.choose(index)
                        Keys.onSpacePressed: win.choose(index)
                        Keys.onReturnPressed: { win.choose(index); reading.forceActiveFocus(); }
                        Keys.onDownPressed: list.go(index + 1)
                        Keys.onUpPressed: list.go(index - 1)
                        FocusRing { anchors.margins: 0 }
                        Text {
                            id: name
                            anchors { left: parent.left; right: parent.right; leftMargin: 12; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            wrapMode: Text.WordWrap
                            text: entry.modelData.title
                            font.family: "Inter"; font.pixelSize: theme.textBody
                            font.weight: entry.current ? Font.DemiBold : Font.Normal
                            color: entry.current ? theme.dark : theme.ink
                        }
                        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.choose(entry.index) }
                    }
                }
            }
        }
    }

    Rectangle {
        anchors { left: side.right; leftMargin: 12; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 14; topMargin: 6 }
        radius: theme.radiusPanel
        color: theme.card
        border.color: theme.line

        // The title, on the landscape of the theme
        Item {
            id: head
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
            height: Math.max(72, heading.implicitHeight + 28)
            Backdrop { anchors.fill: parent; from: 320; veil: 0.15 }
            Text {
                id: heading
                anchors { left: parent.left; right: parent.right; leftMargin: 16; rightMargin: 16; verticalCenter: parent.verticalCenter }
                wrapMode: Text.WordWrap
                text: win.topics.length ? win.topics[win.chosen].title : ""
                font.family: "Inter"; font.pixelSize: theme.textTitle; font.weight: Font.Bold; color: theme.ink
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
        }

        Flickable {
            id: reading
            anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; margins: 6 }
            contentHeight: page.height + 32
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            activeFocusOnTab: true
            Keys.onUpPressed: win.scrollBy(-60)
            Keys.onDownPressed: win.scrollBy(60)
            ScrollBar.vertical: ScrollLine { flick: reading; gap: -12 }

            Column {
                id: page
                x: 18; y: 10
                width: reading.width - 40
                spacing: 14

                Repeater {
                    model: win.topics.length ? win.topics[win.chosen].blocks : []
                    delegate: Column {
                        id: block
                        required property var modelData
                        width: page.width
                        Text {
                            visible: block.modelData.picture === ""
                            width: parent.width
                            wrapMode: Text.WordWrap
                            textFormat: Text.MarkdownText
                            text: block.modelData.text
                            lineHeight: 1.15
                            font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
                            linkColor: theme.dark
                            onLinkActivated: link => { if (link.startsWith("https://")) Qt.openUrlExternally(link); }
                        }
                        Image {
                            visible: block.modelData.picture !== ""
                            source: block.modelData.picture
                            width: Math.min(implicitWidth, parent.width)
                            height: implicitWidth > 0 ? width * implicitHeight / implicitWidth : 0
                            mipmap: true
                            Accessible.role: Accessible.Graphic
                            Accessible.name: block.modelData.description
                        }
                    }
                }
            }
        }
        FocusRing { control: reading; anchors.margins: -6; radius: theme.radiusPanel }
    }
}
