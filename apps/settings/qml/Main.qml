import QtQuick
import QtQuick.Window
import "../../common/qml"

// Settings: the pages on the left, the chosen page on the right.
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

    property string page: startPage

    readonly property var pages: [
        { key: "appearance", label: qsTr("Appearance"), icon: "M12 3a9 9 0 1 0 0 18c1 0 1.5-.7 1.5-1.5 0-.4-.2-.8-.4-1.1-.3-.3-.4-.7-.4-1.1 0-.8.7-1.5 1.5-1.5H16a5 5 0 0 0 5-5c0-4.4-4-7.8-9-7.8zM7.5 12a1 1 0 1 0 0-.1M10 8a1 1 0 1 0 0-.1M14.5 8a1 1 0 1 0 0-.1" },
        { key: "screens", label: qsTr("Screens"), icon: "M4 5h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1zM9 21h6M12 17v4" },
        { key: "power", label: qsTr("Power and lock"), icon: "M7 11V8a5 5 0 0 1 10 0v3M6 11h12v9H6z" },
        { key: "notifications", label: qsTr("Notifications"), icon: "M6 16v-5a6 6 0 0 1 12 0v5l2 2H4zM10 20a2 2 0 0 0 4 0" },
        { key: "sound", label: qsTr("Sound"), icon: "M4 9h4l5-4v14l-5-4H4zM16.5 8.5a5 5 0 0 1 0 7M19 6a8.5 8.5 0 0 1 0 12" },
        { key: "bluetooth", label: "Bluetooth", icon: "M7 7l10 10-5 4V3l5 4L7 17" },
        { key: "input", label: qsTr("Mouse and keyboard"), icon: "M12 3a5 5 0 0 0-5 5v8a5 5 0 0 0 10 0V8a5 5 0 0 0-5-5zM12 7v3" },
        { key: "accessibility", label: qsTr("Accessibility"), icon: "M12 6a2 2 0 1 0 0-4 2 2 0 0 0 0 4zM4 8.5l8 1.5 8-1.5M12 10v5M12 14l-3.5 7M12 14l3.5 7" },
        { key: "shortcuts", label: qsTr("Keyboard shortcuts"), icon: "M4 6h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1zM7 10h.01M11 10h.01M15 10h.01M8 14h8" },
        { key: "printers", label: qsTr("Printers"), icon: "M7 9V4h10v5M7 17H5a1 1 0 0 1-1-1v-5a2 2 0 0 1 2-2h12a2 2 0 0 1 2 2v5a1 1 0 0 1-1 1h-2M7 14h10v6H7z" },
        { key: "drives", label: qsTr("Drives"), icon: "M8 10V4h8v6M6 10h12v8a3 3 0 0 1-3 3H9a3 3 0 0 1-3-3zM10.5 7h.01M13.5 7h.01" },
        { key: "backup", label: qsTr("Backup"), icon: "M4 7c0-1.7 3.6-3 8-3s8 1.3 8 3-3.6 3-8 3-8-1.3-8-3zM4 7v10c0 1.7 3.6 3 8 3s8-1.3 8-3V7M4 12c0 1.7 3.6 3 8 3s8-1.3 8-3" },
        { key: "network", label: qsTr("Network"), icon: "M10 3h4v4h-4zM4 17h4v4H4zM16 17h4v4h-4zM12 7v5M6 17v-5h12v5" },
        { key: "defaults", label: qsTr("Default apps"), icon: "M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 17l2 2 4-4" },
        { key: "system", label: qsTr("Login"), icon: "M14 4h5v16h-5M4 12h10M10 8l4 4-4 4" },
        { key: "boot", label: qsTr("Startup"), icon: "M12 3v8M7.5 6.5a7 7 0 1 0 9 0" },
        { key: "users", label: qsTr("Users and groups"), icon: "M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM2 21v-1a6 6 0 0 1 6-6h2a6 6 0 0 1 6 6v1M16 3.1a4 4 0 0 1 0 7.8M22 21v-1a6 6 0 0 0-4-5.6" },
        { key: "region", label: qsTr("Language and region"), icon: "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3.5 9h17M3.5 15h17M12 3c2.5 2.5 3.5 5.5 3.5 9s-1 6.5-3.5 9c-2.5-2.5-3.5-5.5-3.5-9s1-6.5 3.5-9z" },
        { key: "access", label: qsTr("Remote access"), icon: "M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0M12 19.5h.01M2 9a15 15 0 0 1 20 0" },
        { key: "performance", label: qsTr("Performance"), icon: "M4 15a8 8 0 1 1 16 0M12 15l4-5M3 19h18" },
        { key: "about", label: qsTr("About this Pi"), icon: "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM12 11v5M12 8h.01" }
    ]

    // ---- messages at the bottom --------------------------------------------
    function say(text, bad) { toast.text = text; toast.bad = bad; toast.opacity = 1; toastTimer.restart(); toast.Accessible.announce(text); }
    Connections { target: system; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: screens; function onFailed(t) { win.say(t, true) } }
    Connections { target: bluetooth; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: performance; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: printers; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: network; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: drives; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: accessibility; function onFailed(t) { win.say(t, true) } }
    Connections { target: defaults; function onFailed(t) { win.say(t, true) } }
    Connections { target: boot; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: users; function onFailed(t) { win.say(t, true) } function onDone(t) { win.say(t, false) } }
    Connections { target: system; function onPasswordDone(ok, t) { win.say(t, !ok) } }

    // ---- the pages on the left ---------------------------------------------
    Rectangle {
        id: side
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 18
        width: Math.round(240 * Math.max(1, theme.textScale))
        radius: 18
        color: theme.card
        border.color: win.line

        Text {
            id: heading
            x: 20; y: 18
            text: qsTr("Settings")
            font.family: "Inter"; font.pixelSize: Math.round(20 * theme.textScale); font.weight: Font.Bold; color: win.ink
        }

        Flickable {   // scrolls when the window is low or the text large
            anchors.top: heading.bottom
            anchors.topMargin: 14
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 10
            id: sideScroll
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
                win.page = win.pages[index].key;
                sideScroll.contentY = Math.max(0, Math.min(Math.max(sideScroll.contentY, item.y + item.height - sideScroll.height), item.y));
            }
            Repeater {
                id: entries
                model: win.pages
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool chosen: win.page === modelData.key
                    width: parent.width
                    height: Math.round(40 * Math.max(1, theme.textScale))
                    required property int index
                    activeFocusOnTab: chosen
                    Keys.onDownPressed: list.go(index + 1)
                    Keys.onUpPressed: list.go(index - 1)
                    Accessible.role: Accessible.PageTab
                    Accessible.name: modelData.label
                    Accessible.selected: chosen
                    Accessible.onPressAction: win.page = modelData.key
                    Keys.onSpacePressed: win.page = modelData.key
                    Keys.onReturnPressed: win.page = modelData.key
                    FocusRing { anchors.margins: 0 }
                    radius: 11
                    color: chosen ? theme.soft : (area.containsMouse ? theme.subtle : "transparent")
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 12
                        spacing: 11
                        Icon { path: modelData.icon; size: 18; color: chosen ? theme.dark : win.muted; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            text: modelData.label
                            anchors.verticalCenter: parent.verticalCenter
                            font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale)
                            font.weight: chosen ? Font.DemiBold : Font.Normal
                            color: chosen ? theme.dark : win.ink
                        }
                    }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.page = modelData.key }
                }
            }
        }
        }
    }

    // ---- the chosen page ----------------------------------------------------
    Rectangle {
        anchors.left: side.right
        anchors.leftMargin: 14
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 18
        radius: 18
        color: theme.card
        border.color: win.line
        clip: true

        Text {
            id: title
            x: 26; y: 20
            text: (win.pages.find(p => p.key === win.page) || win.pages[0]).label
            font.family: "Inter"; font.pixelSize: Math.round(20 * theme.textScale); font.weight: Font.Bold; color: win.ink
        }

        Loader {
            anchors.top: title.bottom
            anchors.topMargin: 16
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 26
            anchors.rightMargin: 26
            anchors.bottomMargin: 20
            source: ({ appearance: "Appearance.qml", screens: "Screens.qml", power: "PowerPage.qml", notifications: "NotificationsPage.qml", sound: "SoundPage.qml", bluetooth: "BluetoothPage.qml", input: "InputPage.qml", accessibility: "AccessibilityPage.qml", shortcuts: "ShortcutsPage.qml", printers: "PrintersPage.qml", network: "NetworkPage.qml", performance: "PerformancePage.qml", system: "SystemPage.qml",
                       users: "UsersPage.qml", region: "Region.qml", access: "Access.qml", boot: "BootPage.qml", backup: "BackupPage.qml",
                       defaults: "DefaultsPage.qml", drives: "DrivesPage.qml", about: "About.qml" })[win.page] || "Appearance.qml"
        }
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
        radius: 14
        color: bad ? "#8E1F3B" : theme.toast
        Accessible.role: Accessible.AlertMessage
        Accessible.name: toastText.text
        opacity: 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Text {
            id: toastText
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.parent.width - 116)
            wrapMode: Text.WordWrap
            font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: "white"
        }
        Timer { id: toastTimer; interval: 5000; onTriggered: toast.opacity = 0 }
    }
}
