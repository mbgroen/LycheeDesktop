import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Window
import "../../common/qml"

// Market: groups of apps on the left, the apps (or one app) on the right.
// Texts use qsTr(); the translations are in ../i18n and ../../common/i18n.
AppWindow {
    id: win

    width: 1060
    height: 748
    minimumWidth: 900
    minimumHeight: 580
    visible: true
    title: qsTr("Market")

    readonly property color ink: theme.ink
    readonly property color muted: theme.muted
    readonly property color line: theme.line

    property bool advanced: startPage === "packages" || startPage === "sources"
    property string page: startPage || "picks"
    property string open: ""            // the package shown in full, "" = the list
    property string query: ""
    readonly property string clock: "M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM12 8v4.5l3 1.500"       // the icon of what waits
    property int tick: 0                // goes up when the catalogue or what is installed changes

    readonly property var pages: [
        { key: "picks", label: qsTr("Recommended"), icon: "M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z" },
        { key: "all", label: qsTr("All apps"), icon: "M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z" },
        { key: "lychee", label: qsTr("From Lychee"), icon: "M12 6.5a7 7 0 1 0 0 14a7 7 0 1 0 0-14M12 6.5c0-2.500 1.500-4 4-4M12 6.500c-1-1.700-2.500-2.300-4.500-2.300" },
        { key: "internet", label: qsTr("Internet"), icon: "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3.5 9h17M3.5 15h17M12 3c2.5 2.5 3.5 5.5 3.5 9s-1 6.5-3.5 9c-2.5-2.5-3.5-5.5-3.5-9s1-6.5 3.5-9z" },
        { key: "office", label: qsTr("Office"), icon: "M7 3h7l5 5v11a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2zM14 3v5h5M9 13h6M9 17h6" },
        { key: "graphics", label: qsTr("Graphics"), icon: "M4 5h16v14H4zM4 15l5-5 4 4 3-3 4 4M15 9h.01" },
        { key: "media", label: qsTr("Sound and video"), icon: "M5 4h14a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2zM10 9v6l5-3z" },
        { key: "education", label: qsTr("Learning and science"), icon: "M2 9l10-5 10 5-10 5zM6 11v5c3 2 9 2 12 0v-5" },
        { key: "programming", label: qsTr("Programming"), icon: "M8 8l-4 4 4 4M16 8l4 4-4 4M14 5l-4 14" },
        { key: "games", label: qsTr("Games"), icon: "M6 9h12a4 4 0 0 1 0 8c-1.5 0-2.5-1-3.5-2h-5c-1 1-2 2-3.5 2a4 4 0 0 1 0-8zM8 11v4M6 13h4M16 12h.01M18 14h.01" },
        { key: "tools", label: qsTr("Tools"), icon: "M14.5 6.5a4 4 0 0 0-5.2 5.2L4 17l3 3 5.3-5.3a4 4 0 0 0 5.2-5.2l-2.5 2.5-2.5-.5-.5-2.5z" },
        { key: "installed", label: qsTr("Installed"), icon: "M5 12.5l4.5 4.5L19 7" },
        { key: "file", label: qsTr("From a file"), icon: "M4 7a2 2 0 0 1 2-2h4l2 2h6a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2zM12 10v6M9.5 13.5L12 16l2.5-2.5" },
        { key: "updates", label: qsTr("Updates"), icon: "M20 12a8 8 0 1 1-2.3-5.7M20 4v5h-5" }
    ]
    readonly property var packagesPage: ({ key: "packages", label: qsTr("All packages"), icon: "M4 7l8-4 8 4v10l-8 4-8-4zM4 7l8 4 8-4M12 11v10" })
    readonly property var sourcesPage: ({ key: "sources", label: qsTr("Software sources"), icon: "M4 5h16v5H4zM4 14h16v5H4zM7.5 7.5h.01M7.5 16.5h.01" })
    readonly property var shownPages: advanced ? pages.concat([packagesPage, sourcesPage]) : pages
    readonly property var current: shownPages.find(p => p.key === page) || pages[0]
    readonly property bool cards: !["packages", "updates", "file", "sources"].includes(page)     // a page with apps

    onActiveChanged: market.watch(active)
    Component.onCompleted: market.watch(active)

    function choose(key) { page = key; open = ""; }
    function say(text, bad) { toast.text = text; toast.bad = bad; toast.opacity = 1; toastTimer.restart(); }
    Connections {
        target: market
        function onDone(t) { win.say(t, false) }
        function onFailed(t) { win.say(t, true) }
        function onChanged() { win.tick++ }
    }

    // ---- the groups on the left ---------------------------------------------
    Rectangle {
        id: side
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 18; topMargin: 8; leftMargin: 10 }
        width: Math.round(240 * Math.max(1, theme.textScale))
        color: "transparent"      // the list lies on the window, only the page is a card

        // It scrolls when the groups do not all fit (a small screen, large letters)
        Flickable {
            id: groups
            anchors { top: parent.top; left: parent.left; right: parent.right; bottom: advancedBox.top; margins: 10 }
            contentHeight: list.height
            // A little closer together when they would just not fit, as with Advanced on
            readonly property int count: win.shownPages.length
            readonly property real entryHeight: Math.max(theme.heightCompact, Math.min(theme.heightControl, Math.floor((height - (count - 1) * list.spacing) / count)))
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Basic.ScrollBar.vertical: ScrollLine { flick: groups; gap: 0 }
            // The pages of Advanced come at the end: in sight when it is turned on
            readonly property bool more: win.advanced
            onContentHeightChanged: if (more) Qt.callLater(() => contentY = Math.max(0, contentHeight - height))
            // And so is the page that is open, such as Updates from a notification
            onHeightChanged: Qt.callLater(showChosen)
            function showChosen() {
                const i = win.shownPages.findIndex(p => p.key === win.page);
                if (i >= 0 && entries.itemAt(i)) show(entries.itemAt(i));
            }
            Connections { target: win; function onPageChanged() { Qt.callLater(groups.showChosen); } }
            function show(item) {       // the one with the keyboard stays in view
                if (item.y < contentY) contentY = item.y;
                else if (item.y + item.height > contentY + height) contentY = item.y + item.height - height;
            }

        Column {
            id: list
            width: groups.width
            spacing: 2

            Repeater {
                id: entries
                model: win.shownPages
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool chosen: win.page === modelData.key
                    width: parent.width
                    height: groups.entryHeight
                    radius: theme.radiusControl
                    activeFocusOnTab: true
                    onActiveFocusChanged: if (activeFocus) groups.show(this)
                    Accessible.role: Accessible.PageTab
                    Accessible.name: modelData.label
                    Accessible.selected: chosen
                    Accessible.onPressAction: win.choose(modelData.key)
                    Keys.onSpacePressed: win.choose(modelData.key)
                    Keys.onReturnPressed: win.choose(modelData.key)
                    FocusRing { anchors.margins: 0 }
                    color: chosen ? theme.soft : (area.containsMouse ? theme.field : "transparent")
                    Behavior on color { ColorAnimation { duration: theme.fast } }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 12
                        spacing: 11
                        Icon { path: modelData.icon; size: 17; color: chosen ? theme.dark : win.muted; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            text: modelData.label
                            anchors.verticalCenter: parent.verticalCenter
                            font.family: "Inter"; font.pixelSize: theme.textBody
                            font.weight: chosen ? Font.DemiBold : Font.Normal
                            color: chosen ? theme.dark : win.ink
                        }
                    }
                    Rectangle {   // how many updates there are
                        visible: modelData.key === "updates" && market.updateCount > 0
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        width: Math.max(22, countText.implicitWidth + 12); height: 20; radius: theme.radiusControl
                        color: theme.accent
                        Text { id: countText; anchors.centerIn: parent; text: market.updateCount; color: "white"; font.family: "Inter"; font.pixelSize: theme.textSmall; font.weight: Font.Bold }
                    }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.choose(modelData.key) }
                }
            }
        }
        }

        // Advanced: every package, also the ones that are not apps
        Rectangle {
            id: advancedBox
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
            height: Math.max(52, advancedWords.implicitHeight + 12)
            radius: theme.radiusControl
            color: theme.card
            border.color: win.line
            Column {
                id: advancedWords
                anchors { left: parent.left; leftMargin: 12; right: advancedSwitch.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                Text { text: qsTr("Advanced"); font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: win.ink }
                Text { width: parent.width; wrapMode: Text.WordWrap; text: qsTr("All packages and sources"); font.family: "Inter"; font.pixelSize: theme.textSmall; color: win.muted }
            }
            Switch {
                id: advancedSwitch
                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                on: win.advanced
                onClicked: { win.advanced = !win.advanced; if (!win.shownPages.some(p => p.key === win.page)) win.choose("picks"); }
            }
        }
    }

    // ---- the chosen group ---------------------------------------------------
    Rectangle {
        id: main
        anchors { left: side.right; leftMargin: 14; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 18; topMargin: 8 }
        radius: theme.radiusPanel
        color: theme.card
        border.color: win.line
        clip: true

        Text {
            id: title
            x: 26; y: 20
            text: win.query.trim() !== "" && win.cards ? qsTr("Search") : win.current.label
            font.family: "Inter"; font.pixelSize: theme.textTitle; font.weight: Font.Bold; color: win.ink
        }
        Text {
            anchors { left: title.right; leftMargin: 12; baseline: title.baseline }
            visible: market.refreshing
            text: qsTr("Getting the newest list of software…")
            font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted
        }

        HelpButton {
            id: help
            anchors { right: parent.right; rightMargin: 22; verticalCenter: title.verticalCenter }
            page: win.page
        }

        // Search field
        Rectangle {
            id: search
            visible: win.cards || win.page === "packages"
            anchors { right: help.left; rightMargin: 12; verticalCenter: title.verticalCenter }
            width: Math.min(300, main.width - title.x - title.implicitWidth - help.width - 56)
            height: theme.heightControl; radius: theme.radiusControl
            color: theme.field
            border.color: field.activeFocus ? theme.accent : "transparent"
            border.width: 1.5
            Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 16; color: win.muted; path: "M11 4a7 7 0 1 0 0 14a7 7 0 1 0 0-14M20 20l-3.5-3.5" }
            TextInput {
                id: field
                EditMenu { area: search }
                anchors { left: parent.left; leftMargin: 36; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                font.family: "Inter"; font.pixelSize: theme.textBody; color: win.ink
                selectionColor: theme.soft; selectedTextColor: win.ink
                clip: true
                focus: true
                onTextChanged: { win.query = text; win.open = ""; if (win.page === "packages") packageTimer.restart(); }
                Keys.onEscapePressed: text = ""
                Text {
                    visible: field.text === ""
                    text: win.page === "packages" ? qsTr("Search all packages…") : qsTr("Search apps…")
                    color: win.muted
                    font: field.font
                }
            }
            Timer { id: packageTimer; interval: 300; onTriggered: market.searchPackages(win.query) }
        }

        Item {
            anchors { top: title.bottom; topMargin: 18; left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 18; rightMargin: 18; bottomMargin: busyBar.visible ? 76 : 16 }

            AppGrid { anchors.fill: parent; visible: win.open === "" && win.cards }
            Updates { anchors.fill: parent; visible: win.open === "" && win.page === "updates" }
            FromFile { anchors.fill: parent; visible: win.open === "" && win.page === "file" }
            Packages { anchors.fill: parent; visible: win.open === "" && win.page === "packages" }
            Sources { anchors.fill: parent; visible: win.open === "" && win.page === "sources" }
            Details { anchors.fill: parent; visible: win.open !== "" }
        }

        // What is being installed, removed or updated, and how many wait. It opens the list.
        Rectangle {
            id: busyBar
            objectName: "busyBar"
            readonly property bool filled: market.queue.some(j => j.state !== "failed")
            visible: market.busy !== "" || filled
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14 }
            height: Math.max(50, busyText.implicitHeight + 34); radius: theme.radiusCard
            color: filled && busyArea.containsMouse ? theme.hover : theme.field
            function show() { if (!filled) return; field.text = ""; win.choose("installed"); }
            activeFocusOnTab: filled
            Accessible.role: filled ? Accessible.Button : Accessible.StaticText
            Accessible.name: [busyText.what, waitText.text].filter(t => t !== "").join(", ")
            Accessible.onPressAction: show()
            Keys.onSpacePressed: show()
            Keys.onReturnPressed: show()
            FocusRing { anchors.margins: 0 }
            MouseArea { id: busyArea; anchors.fill: parent; hoverEnabled: true; enabled: busyBar.filled; cursorShape: Qt.PointingHandCursor; onClicked: busyBar.show() }
            Text {
                id: busyText
                readonly property string what: market.busy === "" ? (market.hold ? qsTr("Waiting for other software that is being installed") : qsTr("Starting…"))
                       : market.action === "source" ? qsTr("Getting the newest list of software…")
                       : market.action === "upgrade" ? qsTr("Installing updates")
                       : (market.action === "install" ? qsTr("Installing %1") : qsTr("Removing %1")).arg(market.busyName)
                anchors { left: parent.left; leftMargin: 16; right: waitText.left; rightMargin: 12; top: parent.top; topMargin: 8 }
                elide: Text.ElideRight
                text: what + (market.step ? " · " + market.step : "")
                font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: win.ink
            }
            Text {
                id: waitText
                anchors { right: parent.right; rightMargin: 16; baseline: busyText.baseline }
                text: market.waiting > 0 ? qsTr("%n waiting", "", market.waiting) : ""
                font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: theme.dark
            }
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16; bottomMargin: 12 }
                height: 6; radius: 3; color: theme.line
                Rectangle {
                    visible: market.busy !== ""
                    width: parent.width * Math.max(0.03, market.progress / 100)
                    height: parent.height; radius: 3; color: theme.accent
                    Behavior on width { NumberAnimation { duration: theme.slow } }
                }
            }
        }
    }

    Rectangle {
        id: toast
        property alias text: toastText.text
        property bool bad: false
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: busyBar.visible ? busyBar.height + 42 : 32 }
        width: Math.min(toastText.implicitWidth + 36, parent.width - 80)
        height: toastText.implicitHeight + 20
        radius: theme.radiusCard
        color: bad ? theme.alarm : theme.toast
        opacity: 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: theme.normal } }
        Text {
            id: toastText
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.parent.width - 116)
            wrapMode: Text.WordWrap
            font.family: "Inter"; font.pixelSize: theme.textBody; color: "white"
        }
        Timer { id: toastTimer; interval: 6000; onTriggered: toast.opacity = 0 }
    }
}
