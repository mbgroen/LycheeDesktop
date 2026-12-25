import QtQuick
import QtQuick.Window
import "../../common/qml"

// Drives: every disk on the left, the chosen one with its partitions on the right.
// Texts use qsTr(); the translations are in ../i18n and ../../common/i18n.
Window {
    id: win

    width: 960
    height: 640
    minimumWidth: 840
    minimumHeight: 540
    visible: true
    title: qsTr("Drives")
    color: theme.window
    // Colours for the standard controls (text fields, scroll bars), light or dark
    palette { window: theme.window; windowText: theme.ink; base: theme.card; text: theme.ink; button: theme.field
              buttonText: theme.ink; highlight: theme.accent; highlightedText: "white"; placeholderText: theme.faint; mid: theme.track }

    readonly property string page: "drives"     // the topic of the help
    property string device: ""        // the chosen disk, such as /dev/sda
    readonly property var disks: drives.disks
    readonly property int index: Math.max(0, disks.findIndex(d => d.device === device))
    readonly property var disk: disks[index]
    readonly property var icons: ({
        sd: "M7 3h8l4 4v13a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1zM10 6v3M13 6v3",
        usb: "M8 10V4h8v6M6 10h12v8a3 3 0 0 1-3 3H9a3 3 0 0 1-3-3zM10.5 7h.01M13.5 7h.01",
        disk: "M5 5h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1zM4 14h16M16 16.5h.01"
    })
    function iconOf(disk) { return icons[disk && disk.kind] ?? icons.disk; }

    Connections {
        target: drives
        function onDone(_what, t) { toast.say(t, false) }
        function onFailed(t) { toast.say(t, true) }
    }

    // Closing the window would leave a drive half formatted
    onClosing: (close) => {
        if (["format", "rename"].includes(drives.busy.what)) {
            close.accepted = false;
            toast.say(qsTr("Drives is still busy. Wait until it is ready."), true);
        }
    }

    // ---- the disks on the left -------------------------------------------------
    Item {
        id: side
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 18; leftMargin: 10 }
        width: Math.min(Math.round(260 * Math.max(1, theme.textScale)), Math.round(win.width * 0.36))      // the list lies on the window, only the page is a card

        Text {
            id: heading
            x: 20; y: 18
            text: qsTr("Drives")
            font.family: "Inter"; font.pixelSize: Math.round(20 * theme.textScale); font.weight: Font.Bold; color: theme.ink
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }
        Flickable {
            id: scroll
            anchors { top: heading.bottom; topMargin: 6; left: parent.left; right: parent.right; bottom: plugged.top; bottomMargin: 8; leftMargin: 10; rightMargin: 10 }
            contentHeight: list.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: list
                width: parent.width
                spacing: 2

                // One stop for the Tab key: the chosen disk. The arrow keys choose another.
                function go(i) {
                    const item = entries.itemAt(i);
                    if (!item) return;
                    item.entry.forceActiveFocus();   // first: Qt keeps the old entry a Tab stop while it has the focus
                    win.device = item.disk.device;
                    scroll.contentY = Math.max(0, Math.min(Math.max(scroll.contentY, item.y + item.height - scroll.height), item.y));
                }
                Repeater {
                    id: entries
                    model: win.disks.length       // a number, so an entry stays when only its free space changes
                    delegate: Column {
                        id: one
                        required property int index
                        readonly property var disk: win.disks[index] ?? ({})
                        // Under Connected drives: what can be taken out
                        readonly property bool mine: disk.id !== undefined && disk.id !== "" && !disk.internal
                        readonly property bool first: index === 0 || !mine && (win.disks[index - 1] ?? {}).id !== "" && !(win.disks[index - 1] ?? {}).internal
                        readonly property alias entry: entry
                        width: list.width
                        Text {
                            visible: one.first
                            width: parent.width - 20
                            leftPadding: 10; topPadding: 12; bottomPadding: 6
                            wrapMode: Text.WordWrap
                            text: one.mine ? qsTr("Connected drives") : qsTr("In this computer")
                            font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); font.weight: Font.DemiBold; color: theme.muted
                        }
                        Rectangle {
                            id: entry
                            readonly property bool chosen: win.index === one.index
                            objectName: "disk-" + one.disk.device
                            width: parent.width
                            height: names.implicitHeight + 16
                            radius: 11
                            color: chosen ? theme.soft : (area.containsMouse ? theme.field : "transparent")
                            Behavior on color { ColorAnimation { duration: 120 } }
                            activeFocusOnTab: chosen
                            Accessible.role: Accessible.PageTab
                            Accessible.name: [one.disk.title, one.disk.note, one.mine ? qsTr("Connected drives") : qsTr("In this computer")].join(", ")
                            Accessible.selected: chosen
                            Accessible.onPressAction: win.device = one.disk.device
                            Keys.onSpacePressed: win.device = one.disk.device
                            Keys.onReturnPressed: win.device = one.disk.device
                            Keys.onDownPressed: list.go(one.index + 1)
                            Keys.onUpPressed: list.go(one.index - 1)
                            FocusRing { anchors.margins: 0 }
                            IconTile { id: tile; x: 10; anchors.verticalCenter: parent.verticalCenter; size: 28; tint: "#2B8C8C"; path: win.iconOf(one.disk) }
                            Column {
                                id: names
                                anchors { left: tile.right; leftMargin: 11; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                Text {
                                    width: parent.width; elide: Text.ElideRight
                                    text: one.disk.title ?? ""
                                    font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale)
                                    font.weight: entry.chosen ? Font.DemiBold : Font.Normal
                                    color: entry.chosen ? theme.dark : theme.ink
                                }
                                Text {
                                    width: parent.width; elide: Text.ElideRight
                                    text: {      // the names of what is on it say most
                                        const on = (one.disk.parts ?? []).map(p => p.label).filter(l => l);
                                        return [one.disk.size].concat(on.length ? [on.join(", ")] : []).join("  ·  ");
                                    }
                                    font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
                                }
                            }
                            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.device = one.disk.device }
                        }
                    }
                }
                Text {
                    visible: drives.ready && !win.disks.some(d => d.id !== "" && !d.internal)
                    width: parent.width - 20
                    x: 10; topPadding: 14
                    wrapMode: Text.WordWrap
                    text: qsTr("No USB drive, stick or memory card is connected.")
                    font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
                }
            }
        }

        // The choice is a setting, so it is in Settings
        Rectangle {
            id: plugged
            objectName: "plugged"
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 10; rightMargin: 10 }
            height: pluggedText.implicitHeight + 20
            radius: 11
            color: pluggedArea.containsMouse ? theme.field : "transparent"
            Behavior on color { ColorAnimation { duration: 120 } }
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: pluggedText.text + ", " + qsTr("Settings")
            Accessible.onPressAction: drives.openSettings()
            Keys.onSpacePressed: drives.openSettings()
            Keys.onReturnPressed: drives.openSettings()
            FocusRing { anchors.margins: 0 }
            Icon { id: gear; x: 14; anchors.verticalCenter: parent.verticalCenter; size: 18; color: theme.muted; path: "M4 7h10M18 7h2M4 17h2M10 17h10M16 5v4M8 15v4" }
            Text {
                id: pluggedText
                anchors { left: gear.right; leftMargin: 13; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                wrapMode: Text.WordWrap
                text: qsTr("When you plug in a drive…")
                font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.ink
            }
            MouseArea { id: pluggedArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: drives.openSettings() }
        }
    }

    // ---- the chosen disk ---------------------------------------------------------
    Rectangle {
        anchors { left: side.right; leftMargin: 14; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 18 }
        radius: 18
        color: theme.card
        border.color: theme.line
        clip: true

        IconTile { id: bigTile; x: 26; y: 22; size: 44; tint: "#2B8C8C"; visible: win.disk !== undefined; path: win.iconOf(win.disk) }
        Column {
            anchors { left: bigTile.right; leftMargin: 16; right: helpButton.left; rightMargin: 16; verticalCenter: bigTile.verticalCenter }
            spacing: 2
            Row {
                spacing: 10
                width: parent.width
                Text {
                    id: title
                    width: Math.min(implicitWidth, parent.width - (chip.visible ? chip.width + 10 : 0))
                    elide: Text.ElideRight
                    text: win.disk ? win.disk.title : ""
                    font.family: "Inter"; font.pixelSize: Math.round(20 * theme.textScale); font.weight: Font.Bold; color: theme.ink
                    Accessible.role: Accessible.Heading
                    Accessible.name: text
                }
                Rectangle {
                    id: chip
                    visible: win.disk !== undefined && (win.disk.system || win.disk.internal === true)
                    anchors.verticalCenter: title.verticalCenter
                    width: chipText.implicitWidth + 16; height: chipText.implicitHeight + 6; radius: height / 2; color: theme.soft
                    Text { id: chipText; anchors.centerIn: parent; text: win.disk && win.disk.internal ? qsTr("Built in") : qsTr("System"); font.family: "Inter"; font.pixelSize: Math.round(11 * theme.textScale); font.weight: Font.DemiBold; color: theme.dark }
                }
            }
            Text {
                width: parent.width; elide: Text.ElideRight
                text: win.disk ? win.disk.note + (win.disk.readOnly ? "  ·  " + qsTr("read-only") : "") : ""
                font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.muted
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
        }
        HelpButton {
            id: helpButton
            anchors { right: parent.right; rightMargin: 22; verticalCenter: bigTile.verticalCenter }
            page: win.page
        }
        DiskPage {
            objectName: "page"
            visible: win.disk !== undefined
            anchors { top: bigTile.bottom; topMargin: 18; left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 26; rightMargin: 26; bottomMargin: 20 }
            disk: win.disk ?? ({ id: "", device: "", title: "", size: "", parts: [], health: "" })
        }
    }

    Toast { id: toast }
}
