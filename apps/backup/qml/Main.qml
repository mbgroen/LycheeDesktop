import QtQuick
import QtQuick.Window
import "../../common/qml"

// Backup: two pages on the left, the open one on the right.
// Texts use qsTr(); the translations are in ../i18n and ../../common/i18n.
Window {
    id: win

    width: 940
    height: 620
    minimumWidth: 820
    minimumHeight: 520
    visible: true
    title: qsTr("Backup")
    color: theme.window
    // Colours for the standard controls (text fields, scroll bars), light or dark
    palette { window: theme.window; windowText: theme.ink; base: theme.card; text: theme.ink; button: theme.field
              buttonText: theme.ink; highlight: theme.accent; highlightedText: "white"; placeholderText: theme.faint; mid: theme.track }

    property string page: startPage
    readonly property var pages: [
        { key: "home", file: "HomeFolder.qml", label: qsTr("Home folder"), icon: "M4 11l8-7 8 7v8a1 1 0 0 1-1 1h-4v-6H9v6H5a1 1 0 0 1-1-1z" },
        { key: "system", file: "WholeSystem.qml", label: qsTr("Whole system"), icon: "M5 5h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1zM4 14h16M16 16.5h.01" }
    ]

    Connections { target: tasks; function onDone(t) { toast.say(t, false) } function onFailed(t) { toast.say(t, true) } }

    // Closing the window would stop what is being copied
    onClosing: (close) => {
        if (["copy", "backup", "restore"].includes(tasks.what)) {
            close.accepted = false;
            toast.say(qsTr("Backup is still busy. Wait until it is ready, or stop it first."), true);
        }
    }

    // ---- the pages on the left -----------------------------------------------
    Item {
        id: side
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 18; leftMargin: 10 }
        width: Math.round(220 * Math.max(1, theme.textScale))      // the list lies on the window, only the page is a card

        Text {
            id: heading
            x: 20; y: 18
            text: qsTr("Backup")
            font.family: "Inter"; font.pixelSize: Math.round(20 * theme.textScale); font.weight: Font.Bold; color: theme.ink
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }
        Column {
            anchors { top: heading.bottom; topMargin: 14; left: parent.left; right: parent.right; margins: 10 }
            spacing: 2
            Repeater {
                model: win.pages
                delegate: Rectangle {
                    id: entry
                    required property var modelData
                    readonly property bool chosen: win.page === modelData.key
                    objectName: "page-" + modelData.key
                    width: parent.width
                    height: Math.round(38 * Math.max(1, theme.textScale))
                    radius: 11
                    color: chosen ? theme.soft : (area.containsMouse ? theme.field : "transparent")
                    Behavior on color { ColorAnimation { duration: 120 } }
                    activeFocusOnTab: true
                    Accessible.role: Accessible.PageTab
                    Accessible.name: modelData.label
                    Accessible.selected: chosen
                    Accessible.onPressAction: win.page = modelData.key
                    Keys.onSpacePressed: win.page = modelData.key
                    Keys.onReturnPressed: win.page = modelData.key
                    FocusRing { anchors.margins: 0 }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 12
                        spacing: 11
                        Icon { path: entry.modelData.icon; size: 17; color: entry.chosen ? theme.dark : theme.muted; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            text: entry.modelData.label
                            anchors.verticalCenter: parent.verticalCenter
                            font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale)
                            font.weight: entry.chosen ? Font.DemiBold : Font.Normal
                            color: entry.chosen ? theme.dark : theme.ink
                        }
                    }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.page = entry.modelData.key }
                }
            }
        }
    }

    // ---- the open page -------------------------------------------------------
    Rectangle {
        anchors { left: side.right; leftMargin: 14; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 18 }
        radius: 18
        color: theme.card
        border.color: theme.line
        clip: true

        Text {
            id: title
            x: 26; y: 20
            text: win.pages.find(p => p.key === win.page).label
            font.family: "Inter"; font.pixelSize: Math.round(20 * theme.textScale); font.weight: Font.Bold; color: theme.ink
        }
        HelpButton {
            anchors { right: parent.right; rightMargin: 22; verticalCenter: title.verticalCenter }
            page: win.page
        }
        Loader {
            objectName: "loader"
            anchors { top: title.bottom; topMargin: 16; left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 26; rightMargin: 26; bottomMargin: 20 }
            source: win.pages.find(p => p.key === win.page).file
        }
    }

    Toast { id: toast }
}
