import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Window
import "../../common/qml"

// Settings: an overview of all pages in groups. An open page has all the groups on the left, its own
// with the pages in it, and a button back to the overview.
// Texts use qsTr(); the translations are in ../i18n and ../../common/i18n.
AppWindow {
    id: win

    width: 980
    height: 640
    minimumWidth: 860
    minimumHeight: 560
    visible: true
    title: qsTr("Settings")

    readonly property color ink: theme.ink
    readonly property color muted: theme.muted
    readonly property color line: theme.line

    property string page: startPage     // the key of the open page; "" is the overview
    property string part: startPart     // the piece of that page to show first: a key of its parts, "forgets" or "plugged"

    // The pages in their groups, and what is not a setting but an app of its own (only a search
    // finds it, and opens the app). They are in ../pages.json, where Compass finds them too.
    // A page this computer has no use for is not there.
    readonly property var categories: pageList.categories
        .map(c => Object.assign({}, c, { label: qsTr(c.label), says: c.says ? qsTr(c.says) : "", pages: c.pages.filter(p => !p.needs || computer.has[p.needs]).map(inWords) }))
        .filter(c => c.pages.length > 0)
    readonly property var apps: pageList.apps.map(inWords)
    // A page in the language of the system, with the search words for what this computer has
    function inWords(p) {
        const more = (p.more || []).filter(m => m.needs.some(n => computer.has[n]));
        const label = p.lacking && !computer.has[p.lacking.needs] ? p.lacking.label : p.label;
        return Object.assign({}, p, { label: p.name || qsTr(label), words: [p].concat(more).map(x => qsTr(x.words)).join(" "),
                                      parts: (p.parts || []).filter(x => !x.needs || computer.has[x.needs]).map(inWords) });
    }
    // The group and the page that are open; -1 and null in the overview
    readonly property int category: categories.findIndex(c => c.pages.some(p => p.key === page))
    readonly property var openPage: category < 0 ? null : categories[category].pages.find(p => p.key === page)

    Component.onCompleted: {
        if (page !== "" && !openPage) page = "";     // asked for by name, but not for this computer
        list.show(false);
        if (part !== "" && part !== "plugged") showPart(part, false);
    }

    // keys: chosen with the keyboard, so the keyboard goes along (a click shows no focus line)
    function openByKey(key, keys) {
        const other = apps.find(a => a.key === key);
        if (other) return defaults.openApp(other.app);
        overview.clear();
        const owner = pageWith(key);
        page = owner.key;
        list.show(keys);
        if (owner.key !== key) showPart(key, keys);
    }
    // The page with this key, or with this piece in it
    function pageWith(key) {
        for (const c of categories)
            for (const p of c.pages) if (p.key === key || p.parts.some(x => x.key === key)) return p;
    }
    // Scrolls the open page to a piece of it. With the keyboard, Tab goes on from there.
    function showPart(key, keys) {
        const todo = [loader.item];
        while (todo.length) {
            const item = todo.pop();
            if (!item) continue;
            if (item.objectName === "part-" + key) return loader.item.aimAt(item, keys);
            todo.push(...item.children);
            if (item.contentItem) todo.push(item.contentItem);
        }
    }
    function back(keys) {
        const from = page;
        page = "";
        overview.current = from;
        if (keys) overview.show(from); else overview.search();
    }
    Shortcut { sequence: "Alt+Left"; enabled: win.page !== ""; onActivated: win.back(true) }
    Shortcut { sequences: [StandardKey.Find]; onActivated: { if (win.page !== "") win.back(false); overview.search(); } }

    // ---- messages at the bottom --------------------------------------------
    function say(text, bad) { toast.text = text; toast.bad = bad; toast.opacity = 1; toastTimer.restart(); toast.Accessible.announce(text); }
    Connections { target: system; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: look; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: screens; function onFailed(t) { win.say(t, true) } }
    Connections { target: bluetooth; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: performance; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: printers; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: network; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: wifi; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: firewall; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: vpn; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: accounts; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: sharing; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: accessibility; function onFailed(t) { win.say(t, true) } }
    Connections { target: defaults; function onFailed(t) { win.say(t, true) } }
    Connections { target: tweaks; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: advanced; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: boot; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: users; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: system; function onPasswordDone(ok, t) { win.say(t, !ok) } }

    // ---- the overview --------------------------------------------------------
    Item {
        anchors.fill: parent
        anchors.margins: 18
        anchors.topMargin: 8
        visible: win.page === ""
        Overview {
            id: overview
            anchors.fill: parent
            categories: win.categories
            apps: win.apps
            onPicked: (key, keys) => win.openByKey(key, keys)
        }
    }

    // ---- the groups, and the pages of the open one, on the left ------------------------------
    Rectangle {
        id: side
        visible: win.page !== ""
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 18
        anchors.topMargin: 8
        anchors.leftMargin: 10
        width: Math.round(272 * Math.max(1, theme.textScale))
        color: "transparent"      // the list lies on the window, only the page is a card

        Rectangle {
            id: backButton
            objectName: "back"
            x: 10; y: 12
            width: parent.width - 20
            height: Math.round(38 * Math.max(1, theme.textScale))
            radius: theme.radiusControl
            color: backArea.containsMouse ? theme.field : "transparent"
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: qsTr("All settings")
            Accessible.onPressAction: win.back(true)
            Keys.onSpacePressed: win.back(true)
            Keys.onReturnPressed: win.back(true)
            Keys.onEnterPressed: win.back(true)
            Keys.onDownPressed: list.go(0, 0)
            FocusRing { anchors.margins: 0 }
            Icon { id: arrow; x: 12; anchors.verticalCenter: parent.verticalCenter; size: 18; color: theme.dark; path: "M15 5l-7 7 7 7" }
            Text {
                anchors { left: arrow.right; leftMargin: 11; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                elide: Text.ElideRight
                text: qsTr("All settings")
                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.dark
            }
            MouseArea { id: backArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.back(false) }
        }

        Flickable {   // scrolls when the window is low or the text large
            id: sideScroll
            anchors { top: backButton.bottom; topMargin: 8; left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 10; rightMargin: 10; bottomMargin: 10 }
            contentHeight: list.height
            Basic.ScrollBar.vertical: ScrollLine { flick: sideScroll; gap: 0 }
            // The open page stays in view when a group opens or the window gets another size
            onContentHeightChanged: list.show(false)
            onHeightChanged: list.show(false)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: list
                width: parent.width
                spacing: 2

                // One stop for the Tab key: the chosen page. The arrow keys choose another, also in the next group.
                property int unfold: -1     // a group that opens before its page is chosen
                function entry(c, i) {
                    const group = groups.itemAt(c);
                    return !group ? null : group.single ? group.head : group.pages.itemAt(i);
                }
                function go(c, i) {
                    unfold = c;
                    const item = entry(c, i);
                    if (item) {
                        item.forceActiveFocus();   // first: Qt keeps the old entry a Tab stop while it has the focus
                        win.page = item.page.key;
                        reveal(item);
                    }
                    unfold = -1;
                }
                function step(c, i, by) {
                    const count = n => win.categories[n].pages.length;
                    if (i + by >= 0 && i + by < count(c)) go(c, i + by);
                    else if (by > 0) { if (c + 1 < win.categories.length) go(c + 1, 0); }
                    else if (c > 0) go(c - 1, count(c - 1) - 1);
                    else backButton.forceActiveFocus();
                }
                // The open page in view, and with the keyboard on it
                function show(keys) {
                    if (win.category < 0) return;
                    const i = win.categories[win.category].pages.findIndex(p => p.key === win.page);
                    if (keys) go(win.category, i); else reveal(entry(win.category, i));
                }
                function reveal(item) {
                    if (!item) return;
                    for (let c = 0; c < groups.count; c++) groups.itemAt(c).forceLayout();
                    forceLayout();
                    const y = item.mapToItem(list, 0, 0).y;
                    sideScroll.contentY = Math.max(0, Math.min(Math.max(sideScroll.contentY, y + item.height - sideScroll.height), y));
                }
                Repeater {
                    id: groups
                    model: win.categories
                    delegate: Column {
                        id: group
                        required property var modelData
                        required property int index
                        readonly property bool single: modelData.pages.length === 1
                        readonly property bool open: win.category === index || list.unfold === index
                        readonly property alias head: head
                        readonly property alias pages: pages
                        width: parent.width
                        spacing: 2
                        PageEntry {
                            id: head
                            objectName: group.single ? "page-" + page.key : "group-" + group.index
                            width: parent.width
                            page: group.single ? group.modelData.pages[0] : group.modelData
                            label: group.modelData.label
                            heading: !group.single
                            strong: win.category === group.index
                            tint: group.modelData.tint
                            chosen: group.single && win.page === page.key
                            stop: chosen
                            onPicked: keys => { if (keys) list.go(group.index, 0); else win.page = group.modelData.pages[0].key; }
                            Keys.onDownPressed: list.step(group.index, 0, 1)
                            Keys.onUpPressed: list.step(group.index, 0, -1)
                        }
                        Repeater {
                            id: pages
                            model: group.single ? [] : group.modelData.pages
                            delegate: PageEntry {
                                required property var modelData
                                required property int index
                                visible: group.open
                                under: true
                                width: parent.width
                                page: modelData
                                tint: group.modelData.tint
                                chosen: win.page === modelData.key
                                stop: chosen
                                onPicked: keys => { if (keys) list.go(group.index, index); else win.page = modelData.key; }
                                Keys.onDownPressed: list.step(group.index, index, 1)
                                Keys.onUpPressed: list.step(group.index, index, -1)
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- the open page --------------------------------------------------------
    Rectangle {
        visible: win.page !== ""
        anchors.left: side.right
        anchors.leftMargin: 14
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 18
        anchors.topMargin: 8
        radius: theme.radiusPanel
        color: theme.card
        border.color: win.line
        clip: true

        Text {
            id: title
            x: 26; y: 20
            text: win.openPage ? win.openPage.label : ""
            font.family: "Inter"; font.pixelSize: theme.textTitle; font.weight: Font.Bold; color: win.ink
        }

        // While the overlay file system is on, on every page but the one that explains it
        Rectangle {
            id: forgets
            objectName: "forgets"
            visible: performance.state.forgets === true && win.page !== "boot"
            anchors { top: title.bottom; topMargin: visible ? 12 : 0; left: parent.left; right: parent.right; leftMargin: 26; rightMargin: 26 }
            height: visible ? forgetsText.implicitHeight + 18 : 0
            radius: theme.radiusControl
            color: theme.soft
            activeFocusOnTab: visible
            Accessible.role: Accessible.Button
            Accessible.name: forgetsText.text
            Accessible.onPressAction: { win.openByKey("performance", true); win.showPart("forgets", true); }
            Keys.onSpacePressed: { win.openByKey("performance", true); win.showPart("forgets", true); }
            Keys.onReturnPressed: { win.openByKey("performance", true); win.showPart("forgets", true); }
            FocusRing {}
            Text {
                id: forgetsText
                x: 14; width: parent.width - 28; anchors.verticalCenter: parent.verticalCenter
                wrapMode: Text.WordWrap
                text: qsTr("This Pi forgets all changes at the next restart, also what you change here. Turn that off in Performance.")
                font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: theme.dark
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { win.openByKey("performance", false); win.showPart("forgets", false); } }
        }

        Loader {
            id: loader
            objectName: "loader"
            anchors.top: forgets.bottom
            anchors.topMargin: 16
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 26
            anchors.rightMargin: 26
            anchors.bottomMargin: 20
            source: win.openPage ? win.openPage.file : ""
        }
    }

    // At the top right of the overview and of every page
    HelpButton {
        anchors { right: parent.right; rightMargin: win.page === "" ? 20 : 40 }
        y: win.page === "" ? 13 : 25
        page: win.page
    }

    Rectangle {
        id: toast
        property alias text: toastText.text
        property bool bad: false
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 32
        width: Math.min(toastText.implicitWidth + 36, parent.width - 80)
        height: toastText.implicitHeight + 20
        radius: theme.radiusCard
        color: bad ? theme.alarm : theme.toast
        Accessible.role: Accessible.AlertMessage
        Accessible.name: toastText.text
        opacity: 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: theme.normal } }
        Text {
            id: toastText
            textFormat: Text.PlainText      // it can hold the name of a network or a file
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.parent.width - 116)
            wrapMode: Text.WordWrap
            font.family: "Inter"; font.pixelSize: theme.textBody; color: "white"
        }
        Timer { id: toastTimer; interval: 5000; onTriggered: toast.opacity = 0 }
    }
}
