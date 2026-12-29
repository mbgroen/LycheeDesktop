import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// Where Settings starts: every page at a glance, in its group, and a search field. A group with one
// page is that page, with a line about it.
// The pages are one stop for the Tab key; the arrow keys move between them.
Item {
    id: root

    property var categories: []
    property var apps: []         // apps of their own, which only a search shows
    property string current: categories[0].pages[0].key    // where the Tab key stops
    signal picked(string key, bool keys)

    readonly property bool searching: field.text.trim() !== ""
    readonly property var found: searching ? find(field.text) : []
    readonly property int columns: Math.max(1, Math.min(3, Math.floor(width / (250 * Math.max(1, theme.textScale)))))
    readonly property int gap: 14

    // Upper and lower case and accents make no difference
    function plain(text) { return text.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, ""); }
    // The pages, the pieces of a page and the apps that have every word: first those with it in their name
    function find(text) {
        const words = plain(text).split(/\s+/).filter(w => w);
        const named = [], others = [];
        const look = (p, about, tint) => {
            const note = about === p.label ? "" : about;
            const name = plain(p.label), all = name + " " + plain(about + " " + p.words);
            if (words.every(w => name.includes(w))) named.push({ page: p, note: note, tint: tint });
            else if (words.every(w => all.includes(w))) others.push({ page: p, note: note, tint: tint });
        };
        for (const c of categories)
            for (const p of c.pages) {
                look(p, c.label, c.tint);
                for (const part of p.parts) look(part, p.label, c.tint);
            }
        for (const a of apps) look(a, qsTr("App"), a.tint);
        return named.concat(others);
    }

    function search() { field.forceActiveFocus(); field.selectAll(); }
    function clear() { field.text = ""; }
    // The keyboard goes to this page in the overview
    function show(key) {
        for (let c = 0; c < categories.length; c++) {
            const i = categories[c].pages.findIndex(p => p.key === key);
            if (i >= 0) return go(c, i);
        }
    }
    function go(c, i) {
        const card = cards.itemAt(c);
        if (!card) return;
        const item = card.entries.itemAt(Math.max(0, Math.min(i, card.entries.count - 1)));
        item.forceActiveFocus();   // first: Qt keeps the old entry a Tab stop while it has the focus
        current = item.page.key;
        reveal(item);
    }
    function goFound(i) {
        if (i < 0) return field.forceActiveFocus();
        const item = results.itemAt(i);
        if (!item) return;
        item.forceActiveFocus();
        results.stop = i;
        reveal(item);
    }
    function reveal(item) {
        const y = item.mapToItem(scroll.contentItem, 0, 0).y;
        // The first entry of a card brings the name of its category along
        scroll.contentY = Math.max(0, Math.min(Math.max(scroll.contentY, y + item.height + 10 - scroll.height), y - 50 * theme.textScale));
    }

    Rectangle {
        id: searchBox
        width: Math.min(Math.round(460 * Math.max(1, theme.textScale)), root.width - 54)     // the help button is right of it
        height: Math.round(theme.heightControl * Math.max(1, theme.textScale))
        radius: theme.radiusControl
        color: theme.card
        border.color: field.activeFocus ? theme.accent : theme.line
        border.width: field.activeFocus ? 1.5 : 1
        Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 16; color: theme.muted; path: "M11 4a7 7 0 1 0 0 14a7 7 0 1 0 0-14M20 20l-3.5-3.5" }
        TextInput {
            id: field
            objectName: "search"
            anchors { left: parent.left; leftMargin: 36; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
            selectionColor: theme.soft; selectedTextColor: theme.ink
            clip: true
            focus: true
            activeFocusOnTab: true
            Accessible.role: Accessible.EditableText
            Accessible.name: qsTr("Search settings")
            onTextChanged: { results.stop = 0; scroll.contentY = 0; }
            onAccepted: if (root.found.length) root.picked(root.found[0].page.key, true)
            Keys.onDownPressed: root.searching ? root.goFound(0) : root.go(0, 0)
            Keys.onEscapePressed: text = ""
            Text {
                visible: field.text === ""
                width: parent.width
                elide: Text.ElideRight
                text: qsTr("Search settings")
                color: theme.muted
                font: field.font
            }
        }
    }

    Flickable {
        id: scroll
        anchors { top: searchBox.bottom; topMargin: 16; left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 0 }
        contentHeight: root.searching ? list.height : grid.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Basic.ScrollBar.vertical: ScrollLine { flick: scroll; gap: 2 }
        Grid {
            id: grid
            visible: !root.searching
            width: parent.width
            columns: root.columns
            spacing: root.gap
            Repeater {
                id: cards
                model: root.categories
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property alias entries: entries
                    readonly property bool single: modelData.pages.length === 1
                    // As high as the longest group in the same row; the line about a single page takes the room of one
                    readonly property int most: {
                        const first = index - index % root.columns;
                        return Math.max(...root.categories.slice(first, first + root.columns).map(c => Math.max(2, c.pages.length)));
                    }
                    width: Math.floor((grid.width - (root.columns - 1) * root.gap) / root.columns)
                    height: name.y + name.height + 6 + most * Math.round(38 * Math.max(1, theme.textScale)) + 8
                    radius: theme.radiusCard
                    color: theme.card
                    border.color: theme.line
                    Accessible.role: Accessible.Grouping
                    Accessible.name: modelData.label
                    Text {
                        id: name
                        visible: !card.single
                        x: 18; y: 12
                        width: parent.width - 30
                        elide: Text.ElideRight
                        text: card.modelData.label
                        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.Bold; color: theme.dark
                    }
                    Column {
                        anchors { top: card.single ? parent.top : name.bottom; topMargin: 6; left: parent.left; right: parent.right; leftMargin: 6; rightMargin: 6 }
                        Repeater {
                            id: entries
                            model: card.modelData.pages
                            delegate: PageEntry {
                                required property var modelData
                                required property int index
                                width: parent.width
                                page: modelData
                                label: card.single ? card.modelData.label : modelData.label
                                strong: card.single
                                tint: card.modelData.tint
                                stop: root.current === modelData.key
                                onPicked: keys => root.picked(modelData.key, keys)
                                Keys.onDownPressed: index + 1 < entries.count ? root.go(card.index, index + 1) : root.go(card.index + root.columns, 0)
                                Keys.onUpPressed: index > 0 ? root.go(card.index, index - 1)
                                                : card.index >= root.columns ? root.go(card.index - root.columns, 99) : field.forceActiveFocus()
                                Keys.onLeftPressed: root.go(card.index - 1, index)
                                Keys.onRightPressed: root.go(card.index + 1, index)
                            }
                        }
                        Text {
                            visible: card.single
                            x: 46                // under the name of the page, right of its icon
                            width: parent.width - x - 10
                            wrapMode: Text.WordWrap
                            maximumLineCount: 3; elide: Text.ElideRight
                            text: card.modelData.says ?? ""
                            font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
                        }
                    }
                }
            }
        }

        Column {
            id: list
            visible: root.searching
            width: parent.width
            Repeater {
                id: results
                property int stop: 0
                model: root.found
                delegate: PageEntry {
                    required property var modelData
                    required property int index
                    width: parent.width
                    page: modelData.page
                    tint: modelData.tint
                    note: modelData.note
                    stop: results.stop === index
                    onPicked: keys => root.picked(modelData.page.key, keys)
                    Keys.onDownPressed: root.goFound(index + 1)
                    Keys.onUpPressed: root.goFound(index - 1)
                    Keys.onEscapePressed: { field.forceActiveFocus(); root.clear(); }
                }
            }
            Text {
                visible: root.searching && root.found.length === 0
                x: 12
                width: parent.width - 24
                wrapMode: Text.WordWrap
                text: qsTr("Nothing found. Try another word.")
                font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
                onVisibleChanged: if (visible) Accessible.announce(text)
            }
        }
    }
}
