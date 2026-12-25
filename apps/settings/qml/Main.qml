import QtQuick
import QtQuick.Window
import "../../common/qml"

// Settings: an overview of all pages in categories. An open page has the other pages of
// its category on the left, and a button back to the overview.
// Texts use qsTr(); the translations are in ../i18n and ../../common/i18n.
Window {
    id: win

    width: 980
    height: 640
    minimumWidth: 860
    minimumHeight: 560
    visible: true
    title: qsTr("Settings")
    color: theme.window
    // Colours for the standard controls (text fields, spin boxes, scroll bars), light or dark
    palette { window: theme.window; windowText: theme.ink; base: theme.card; text: theme.ink; button: theme.field
              buttonText: theme.ink; highlight: theme.accent; highlightedText: "white"; placeholderText: theme.faint; mid: theme.track }

    readonly property color ink: theme.ink
    readonly property color muted: theme.muted
    readonly property color line: theme.line

    property string page: startPage     // the key of the open page; "" is the overview
    property string part: startPart     // the part of that page to show first

    // The pages in their categories. words: what else a search finds a page by. needs: what the
    // computer must have (apps/common/hardware.py), or the page is not there.
    readonly property var categories: allCategories
        .map(c => Object.assign({}, c, { pages: c.pages.filter(p => !p.needs || computer.has[p.needs]) }))
        .filter(c => c.pages.length > 0)
    readonly property var allCategories: [
        { label: qsTr("Display"), tint: "#D9506A", pages: [
            { key: "appearance", file: "Appearance.qml", label: qsTr("Appearance"),
              words: qsTr("theme colours dark light mode text size font wallpaper background dock wastebasket"),
              icon: "M12 3a9 9 0 1 0 0 18c1 0 1.5-.7 1.5-1.5 0-.4-.2-.8-.4-1.1-.3-.3-.4-.7-.4-1.1 0-.8.7-1.5 1.5-1.5H16a5 5 0 0 0 5-5c0-4.4-4-7.8-9-7.8zM7.5 12a1 1 0 1 0 0-.1M10 8a1 1 0 1 0 0-.1M14.5 8a1 1 0 1 0 0-.1" },
            { key: "screens", file: "Screens.qml", label: qsTr("Screens"),
              words: qsTr("monitor display resolution scale rotation arrangement mirror hdmi"),
              icon: "M4 5h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1zM9 21h6M12 17v4" },
            { key: "accessibility", file: "AccessibilityPage.qml", label: qsTr("Accessibility"),
              words: qsTr("contrast magnifier zoom screen reader orca on-screen keyboard sticky slow keys motion animation"),
              icon: "M12 6a2 2 0 1 0 0-4 2 2 0 0 0 0 4zM4 8.5l8 1.5 8-1.5M12 10v5M12 14l-3.5 7M12 14l3.5 7" }
        ] },
        { label: qsTr("Devices"), tint: "#4F7BD9", pages: [
            { key: "sound", file: "SoundPage.qml", label: qsTr("Sound"),
              words: qsTr("volume speaker microphone balance audio alert"),
              icon: "M4 9h4l5-4v14l-5-4H4zM16.5 8.5a5 5 0 0 1 0 7M19 6a8.5 8.5 0 0 1 0 12" },
            { key: "bluetooth", file: "BluetoothPage.qml", label: "Bluetooth",
              words: qsTr("wireless headphones pair connect battery"),
              icon: "M7 7l10 10-5 4V3l5 4L7 17" },
            { key: "input", file: "InputPage.qml", label: qsTr("Mouse and keyboard"),
              words: qsTr("pointer speed scrolling double-click left-handed touchpad key repeat tap drag right-click typing"),
              icon: "M12 3a5 5 0 0 0-5 5v8a5 5 0 0 0 10 0V8a5 5 0 0 0-5-5zM12 7v3" },
            { key: "shortcuts", file: "ShortcutsPage.qml", label: qsTr("Keyboard shortcuts"),
              words: qsTr("keys hotkeys combination"),
              icon: "M4 6h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1zM7 10h.01M11 10h.01M15 10h.01M8 14h8" },
            { key: "printers", file: "PrintersPage.qml", label: qsTr("Printers"),
              words: qsTr("printing ink queue"),
              icon: "M7 9V4h10v5M7 17H5a1 1 0 0 1-1-1v-5a2 2 0 0 1 2-2h12a2 2 0 0 1 2 2v5a1 1 0 0 1-1 1h-2M7 14h10v6H7z" }
        ] },
        { label: qsTr("Network"), tint: "#2F8FB8", pages: [
            { key: "network", file: "NetworkPage.qml", label: qsTr("Network"),
              words: qsTr("wifi wi-fi internet ip address name hidden ethernet"),
              icon: "M10 3h4v4h-4zM4 17h4v4H4zM16 17h4v4h-4zM12 7v5M6 17v-5h12v5" },
            { key: "vpn", file: "VpnPage.qml", label: "VPN",
              words: qsTr("wireguard openvpn tunnel privacy"),
              icon: "M12 3l7.5 2.5V11c0 4.7-3.1 8.3-7.5 10-4.4-1.7-7.5-5.3-7.5-10V5.5zM12 10.5v3.5" },
            { key: "firewall", file: "FirewallPage.qml", label: qsTr("Firewall"),
              words: qsTr("security ports block"),
              icon: "M4 5h16v14H4zM4 9.7h16M4 14.3h16M10 5v4.7M15 9.7v4.6M9 14.3V19" },
            { key: "access", file: "Access.qml", label: qsTr("Remote access"),
              words: qsTr("ssh vnc raspberry pi connect remote desktop share folder samba smb mac windows file sharing"),
              icon: "M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0M12 19.5h.01M2 9a15 15 0 0 1 20 0" }
        ] },
        { label: qsTr("Apps"), tint: "#C9822B", pages: [
            { key: "defaults", file: "DefaultsPage.qml", label: qsTr("Default apps"),
              words: qsTr("browser mail music video pictures pdf open with file type plug in usb drive stick memory card"),
              icon: "M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 17l2 2 4-4" },
            { key: "notifications", file: "NotificationsPage.qml", label: qsTr("Notifications"),
              words: qsTr("messages alerts do not disturb"),
              icon: "M6 16v-5a6 6 0 0 1 12 0v5l2 2H4zM10 20a2 2 0 0 0 4 0" }
        ] },
        { label: qsTr("People and security"), tint: "#2F7D5B", pages: [
            { key: "users", file: "UsersPage.qml", label: qsTr("Users and groups"),
              words: qsTr("people accounts administrator password"),
              icon: "M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM2 21v-1a6 6 0 0 1 6-6h2a6 6 0 0 1 6 6v1M16 3.1a4 4 0 0 1 0 7.8M22 21v-1a6 6 0 0 0-4-5.6" },
            { key: "system", file: "SystemPage.qml", label: qsTr("Login"),
              words: qsTr("password automatic login log in"),
              icon: "M14 4h5v16h-5M4 12h10M10 8l4 4-4 4" },
            { key: "power", file: "PowerPage.qml", label: qsTr("Power and lock"),
              words: qsTr("screen off blank lock power button password switch off") + (computer.has.battery ? " " + qsTr("battery charge power saver performance mode") : "")
                    + (computer.has.sleep || computer.has.lid ? " " + qsTr("sleep suspend lid close") : ""),
              icon: "M7 11V8a5 5 0 0 1 10 0v3M6 11h12v9H6z" }
        ] },
        { label: qsTr("System"), tint: "#6A6FD8", pages: [
            { key: "region", file: "Region.qml", label: qsTr("Language and region"),
              words: qsTr("time zone clock date keyboard layout wi-fi country 24-hour 12-hour am pm week monday sunday calendar"),
              icon: "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3.5 9h17M3.5 15h17M12 3c2.5 2.5 3.5 5.5 3.5 9s-1 6.5-3.5 9c-2.5-2.5-3.5-5.5-3.5-9s1-6.5 3.5-9z" },
            { key: "boot", file: "BootPage.qml", label: qsTr("Startup"),
              words: qsTr("boot order bootloader ssd splash desktop console config.txt overclock rotation overlay infrared clock sound card"),
              icon: "M12 3v8M7.5 6.5a7 7 0 1 0 9 0" },
            { key: "performance", needs: "pi", file: "PerformancePage.qml", label: qsTr("Performance"),
              words: qsTr("fan temperature speed led usb current overlay file system read-only forget changes restart classroom"),
              icon: "M4 15a8 8 0 1 1 16 0M12 15l4-5M3 19h18" },
            { key: "about", file: "About.qml", label: qsTr("About this computer"),
              words: qsTr("version model memory system information"),
              icon: "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM12 11v5M12 8h.01" }
        ] }
    ]
    // What is not a setting but an app of its own: only a search finds it, and opens the app
    readonly property var apps: [
        { app: "drives", key: "app-drives", label: qsTr("Drives"), tint: "#2B8C8C",
          words: qsTr("usb stick disk memory card eject format storage name rename partition health"),
          icon: "M5 5h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1zM4 14h16M16 16.5h.01" },
        { app: "backup", key: "app-backup", label: qsTr("Backup"), tint: "#C9822B",
          words: qsTr("copy restore home folder usb clone sd card ssd whole system"),
          icon: "M4 7c0-1.7 3.6-3 8-3s8 1.3 8 3-3.6 3-8 3-8-1.3-8-3zM4 7v10c0 1.7 3.6 3 8 3s8-1.3 8-3V7M4 12c0 1.7 3.6 3 8 3s8-1.3 8-3" }
    ]
    // The category and the page that are open; -1 and null in the overview
    readonly property int category: categories.findIndex(c => c.pages.some(p => p.key === page))
    readonly property var openPage: category < 0 ? null : categories[category].pages.find(p => p.key === page)

    Component.onCompleted: if (page !== "" && !openPage) page = ""     // asked for by name, but not for this computer

    // keys: chosen with the keyboard, so the keyboard goes along (a click shows no focus line)
    function openByKey(key, keys) {
        const other = apps.find(a => a.key === key);
        if (other) return defaults.openApp(other.app);
        overview.clear();
        page = key;
        sideScroll.contentY = 0;
        if (keys) list.go(categories[category].pages.findIndex(p => p.key === key));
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
    Connections { target: firewall; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: vpn; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: sharing; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: accessibility; function onFailed(t) { win.say(t, true) } }
    Connections { target: defaults; function onFailed(t) { win.say(t, true) } }
    Connections { target: boot; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: users; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: system; function onPasswordDone(ok, t) { win.say(t, !ok) } }

    // ---- the overview --------------------------------------------------------
    Item {
        anchors.fill: parent
        anchors.margins: 18
        visible: win.page === ""
        Overview {
            id: overview
            anchors.fill: parent
            categories: win.categories
            apps: win.apps
            onPicked: (key, keys) => win.openByKey(key, keys)
        }
    }

    // ---- the pages of this category, on the left ------------------------------
    Rectangle {
        id: side
        visible: win.page !== ""
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 18
        anchors.leftMargin: 10
        width: Math.round(240 * Math.max(1, theme.textScale))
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
            Keys.onDownPressed: list.go(0)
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

        Text {
            id: heading
            anchors { left: parent.left; right: parent.right; top: backButton.bottom; leftMargin: 22; rightMargin: 16; topMargin: 12 }
            wrapMode: Text.WordWrap
            text: win.category < 0 ? "" : win.categories[win.category].label
            font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: win.ink
        }

        Flickable {   // scrolls when the window is low or the text large
            id: sideScroll
            anchors { top: heading.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 10; rightMargin: 10; bottomMargin: 10 }
            contentHeight: list.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: list
                width: parent.width
                spacing: 2

                // One stop for the Tab key: the chosen page. The arrow keys choose another.
                function go(index) {
                    const item = entries.itemAt(index);
                    if (!item) return;
                    item.forceActiveFocus();   // first: Qt keeps the old entry a Tab stop while it has the focus
                    win.page = item.page.key;
                    sideScroll.contentY = Math.max(0, Math.min(Math.max(sideScroll.contentY, item.y + item.height - sideScroll.height), item.y));
                }
                Repeater {
                    id: entries
                    model: win.category < 0 ? [] : win.categories[win.category].pages
                    delegate: PageEntry {
                        required property var modelData
                        required property int index
                        width: parent.width
                        page: modelData
                        tint: win.categories[win.category].tint
                        chosen: win.page === modelData.key
                        stop: chosen
                        onPicked: keys => { if (keys) list.go(index); else win.page = modelData.key; }
                        Keys.onDownPressed: list.go(index + 1)
                        Keys.onUpPressed: index > 0 ? list.go(index - 1) : backButton.forceActiveFocus()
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
            readonly property bool stick: performance.state.stick === true   // nothing to turn off there
            visible: performance.state.forgets === true && win.page !== "performance"
            anchors { top: title.bottom; topMargin: visible ? 12 : 0; left: parent.left; right: parent.right; leftMargin: 26; rightMargin: 26 }
            height: visible ? forgetsText.implicitHeight + 18 : 0
            radius: theme.radiusControl
            color: theme.soft
            activeFocusOnTab: visible && !stick
            Accessible.role: stick ? Accessible.StaticText : Accessible.Button
            Accessible.name: forgetsText.text
            Accessible.onPressAction: if (!stick) win.openByKey("performance", true)
            Keys.onSpacePressed: if (!stick) win.openByKey("performance", true)
            Keys.onReturnPressed: if (!stick) win.openByKey("performance", true)
            FocusRing {}
            Text {
                id: forgetsText
                x: 14; width: parent.width - 28; anchors.verticalCenter: parent.verticalCenter
                wrapMode: Text.WordWrap
                text: forgets.stick ? qsTr("Lychee runs from the USB stick or DVD, so what you change here is gone at the next restart.")
                                    : qsTr("This computer forgets all changes at the next restart, also what you change here. Turn that off in Performance.")
                font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: theme.dark
            }
            MouseArea { anchors.fill: parent; enabled: !forgets.stick; cursorShape: Qt.PointingHandCursor; onClicked: win.openByKey("performance", false) }
        }

        Loader {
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
        y: 35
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
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.parent.width - 116)
            wrapMode: Text.WordWrap
            font.family: "Inter"; font.pixelSize: theme.textBody; color: "white"
        }
        Timer { id: toastTimer; interval: 5000; onTriggered: toast.opacity = 0 }
    }
}
