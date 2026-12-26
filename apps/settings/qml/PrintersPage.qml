import QtQuick
import "../../common/qml"

// Printers, through CUPS: your printers with their queue, and adding one that
// is found on the network or on USB. Like the printer list of a Mac.
SettingsPage {
    id: page

    property bool adding: false
    property string removing: ""      // the printer that asks "Remove?"

    Component.onCompleted: printers.watch(true)
    Component.onDestruction: printers.watch(false)

    function statusText(s) {
        return ({ ready: qsTr("Ready"), printing: qsTr("Printing"), stopped: qsTr("Stopped"),
                  offline: qsTr("Offline") })[s] || s;
    }

    // ---- no CUPS yet (Raspberry Pi OS Lite has none) --------------------------
    Setting {
        visible: !printers.installed
        title: qsTr("Printing is not installed")
        hint: qsTr("Lychee Desktop prints with CUPS, the printing system of Linux and macOS.")
        Btn {
            primary: true
            label: printers.busy === "install" ? qsTr("One moment…") : qsTr("Install")
            onClicked: printers.install()
        }
    }

    // ---- your printers ----------------------------------------------------------
    Text {
        visible: printers.installed && printers.printers.length === 0
        width: parent.width
        topPadding: 4; bottomPadding: 14
        wrapMode: Text.WordWrap
        text: qsTr("No printers yet. Add one: printers on your network and on USB are found by themselves.")
        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
    }

    Column {
        visible: printers.installed
        width: parent.width
        spacing: 10

        Repeater {
            model: printers.printers
            delegate: Rectangle {
                id: card
                required property var modelData
                readonly property var p: modelData
                width: parent.width
                height: cardColumn.implicitHeight + 28
                radius: theme.radiusCard
                color: theme.subtle
                border.color: p.default ? theme.accent : theme.line

                Column {
                    id: cardColumn
                    x: 16; y: 14
                    width: parent.width - 32
                    spacing: 10

                    Item {
                        id: head
                        width: parent.width
                        // Large letters or a small window: the buttons go under the name instead of over it
                        readonly property bool stacked: width - buttons.implicitRow - 12 < 52 + 220 * theme.textScale
                        height: stacked ? info.implicitHeight + 10 + buttons.height : Math.max(info.implicitHeight, buttons.height)
                        Row {
                            id: info
                            spacing: 12
                            width: head.stacked ? head.width : head.width - buttons.width - 12
                            y: head.stacked ? 0 : Math.round((head.height - height) / 2)
                            Rectangle {
                                width: 40; height: 40; radius: theme.radiusControl
                                color: theme.soft
                                anchors.verticalCenter: parent.verticalCenter
                                Icon {
                                    anchors.centerIn: parent
                                    size: 22; color: theme.dark
                                    path: "M7 9V4h10v5M7 17H5a1 1 0 0 1-1-1v-5a2 2 0 0 1 2-2h12a2 2 0 0 1 2 2v5a1 1 0 0 1-1 1h-2M7 14h10v6H7z"
                                }
                            }
                            Column {
                                width: parent.width - 52
                                spacing: 2
                                anchors.verticalCenter: parent.verticalCenter
                                Row {
                                    spacing: 8
                                    Text {
                                        text: card.p.label
                                        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
                                    }
                                    Rectangle {
                                        visible: card.p.default
                                        width: defText.implicitWidth + 14; height: 20; radius: theme.radiusControl
                                        color: theme.soft
                                        anchors.verticalCenter: parent.verticalCenter
                                        Text {
                                            id: defText
                                            anchors.centerIn: parent
                                            text: qsTr("Default")
                                            font.family: "Inter"; font.pixelSize: theme.textSmall; font.weight: Font.DemiBold; color: theme.dark
                                        }
                                    }
                                }
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    // what the printer reports (a paper jam, no paper) comes first
                                    text: (card.p.problem || page.statusText(card.p.status)) + (card.p.model ? " · " + card.p.model : "")
                                    font.family: "Inter"; font.pixelSize: theme.textHint
                                    color: card.p.problem || card.p.status === "stopped" || card.p.status === "offline" ? theme.danger : theme.muted
                                }
                            }
                        }
                        Flow {
                            id: buttons
                            x: head.stacked ? 52 : head.width - width
                            y: head.stacked ? info.implicitHeight + 10 : Math.round((head.height - height) / 2)
                            // as wide as its buttons in one row; under the name they may take two
                            width: head.stacked ? head.width - 52 : implicitRow
                            readonly property real implicitRow: children.reduce((w, c) => c.visible ? w + c.width + (w ? spacing : 0) : w, 0)
                            spacing: 8
                            Btn {
                                visible: card.p.status === "stopped"
                                primary: true
                                label: qsTr("Resume")
                                onClicked: printers.resume(card.p.name)
                            }
                            Btn {
                                visible: !card.p.default
                                label: qsTr("Make default")
                                onClicked: printers.makeDefault(card.p.name)
                            }
                            Btn {
                                label: qsTr("Test page")
                                onClicked: printers.testPage(card.p.name)
                            }
                            Btn {
                                label: page.removing === card.p.name ? qsTr("Remove?") : qsTr("Remove")
                                primary: page.removing === card.p.name
                                onClicked: {
                                    if (page.removing === card.p.name) { page.removing = ""; printers.remove(card.p.name); }
                                    else page.removing = card.p.name;
                                }
                            }
                        }
                    }

                    // ink, toner and the rest: one bar each, in its own colour
                    Flow {
                        visible: card.p.supplies.length > 0
                        x: 52
                        width: cardColumn.width - 52
                        spacing: 12
                        Repeater {
                            model: card.p.supplies
                            delegate: Column {
                                required property var modelData
                                // four in a row when the names fit, else two or one
                                readonly property int across: parent.width >= 4 * 118 * theme.textScale + 36 ? 4 : parent.width >= 2 * 110 * theme.textScale + 12 ? 2 : 1
                                width: Math.min(180 * theme.textScale, Math.floor((parent.width - (across - 1) * 12) / across))
                                spacing: 4
                                Row {
                                    width: parent.width
                                    Text {
                                        width: parent.width - pct.implicitWidth
                                        rightPadding: 6
                                        elide: Text.ElideRight
                                        text: modelData.label
                                        font.family: "Inter"; font.pixelSize: theme.textSmall; color: theme.muted
                                    }
                                    Text {
                                        id: pct
                                        text: modelData.text
                                        font.family: "Inter"; font.pixelSize: theme.textSmall; font.weight: Font.DemiBold
                                        color: modelData.low ? theme.danger : theme.ink
                                    }
                                }
                                Rectangle {
                                    width: parent.width; height: 6; radius: 3
                                    color: theme.track
                                    Rectangle {   // a colour cartridge shows its colours side by side
                                        width: parent.width * Math.max(0, modelData.level) / 100
                                        height: parent.height; radius: 3
                                        clip: true
                                        color: modelData.colours[0]
                                        border.width: modelData.colours[0] === "#000000" && theme.isDark ? 1 : 0
                                        border.color: theme.faint
                                        Row {
                                            visible: modelData.colours.length > 1
                                            anchors.fill: parent
                                            Repeater {
                                                id: hues
                                                model: modelData.colours
                                                Rectangle {
                                                    required property string modelData
                                                    width: parent.width / hues.count; height: parent.height
                                                    color: modelData
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // the queue: what is waiting to be printed
                    Repeater {
                        model: card.p.jobs
                        delegate: Item {
                            required property var modelData
                            width: cardColumn.width
                            height: 40
                            Rectangle { width: parent.width; height: 1; color: theme.line }
                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 52
                                anchors.right: cancelBtn.left
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                elide: Text.ElideRight
                                text: [qsTr("Job %1").arg(modelData.id), modelData.state, modelData.progress,
                                       modelData.owner, modelData.size, modelData.time].filter(x => x).join(" · ")
                                font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.ink
                            }
                            SmallBtn {
                                id: cancelBtn
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                label: qsTr("Cancel")
                                onClicked: printers.cancel(modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- adding a printer ---------------------------------------------------------
    Item { width: 1; height: 14; visible: printers.installed }
    Btn {
        visible: printers.installed && !page.adding
        primary: true
        label: qsTr("Add a printer…")
        onClicked: { page.adding = true; printers.search(); }
    }

    Column {
        visible: printers.installed && page.adding
        width: parent.width
        spacing: 0

        Item {
            width: parent.width
            height: 40
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Add a printer")
                font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
            }
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Btn { visible: !printers.searching; label: qsTr("Search again"); onClicked: printers.search() }
                Btn { label: qsTr("Close"); onClicked: page.adding = false }
            }
        }
        Text {
            visible: printers.searching
            topPadding: 8; bottomPadding: 8
            text: qsTr("Looking for printers…")
            font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
        }
        Repeater {
            model: printers.found
            delegate: Setting {
                required property var modelData
                title: modelData.name
                hint: [modelData.kind, modelData.model === "everywhere" ? qsTr("works without a driver")
                       : modelData.model === "" ? qsTr("no driver found: install one for this printer in Market")
                       : modelData.driver].filter(x => x).join(" · ")
                Item {
                    width: addBtn.visible ? addBtn.width : addedText.implicitWidth
                    height: theme.heightControl
                    Btn {
                        id: addBtn
                        visible: !modelData.added && modelData.model !== ""
                        primary: true
                        label: printers.busy === "add" ? qsTr("One moment…") : qsTr("Add")
                        onClicked: printers.add(modelData.uri)
                    }
                    Text {
                        id: addedText
                        visible: modelData.added
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Added")
                        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.muted
                    }
                }
            }
        }
        Text {
            visible: !printers.searching
            width: parent.width
            topPadding: 10
            wrapMode: Text.WordWrap
            text: printers.found.length === 0
                  ? qsTr("No printers found. Check that the printer is on, and connected with USB or to the same network as this computer.")
                  : qsTr("Not in the list? Check that the printer is on, and connected with USB or to the same network as this computer.")
            font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
        }
    }
}
