import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// All updates of this Pi in one place (apt, Lychee Desktop and the bootloader), with
// one button for all of them and a switch to install them automatically.
Item {
    Row {
        id: top
        width: parent.width
        spacing: 12
        Text {
            width: parent.width - (all.visible ? all.width : 0) - (check.width) - 24
            anchors.verticalCenter: parent.verticalCenter
            wrapMode: Text.WordWrap
            text: market.forgets ? qsTr("Updates wait until this Pi keeps changes again.")
                : market.checking ? qsTr("Looking for updates…")
                : market.updateCount === 0 ? qsTr("Everything is up to date.")
                : qsTr("%n update(s) ready to install.", "", market.updateCount)
            font.family: "Inter"; font.pixelSize: theme.textBody; color: win.ink
        }
        SmallBtn { id: check; label: qsTr("Check again"); onClicked: market.refresh(); anchors.verticalCenter: parent.verticalCenter }
        Btn {
            id: all
            readonly property string turn: { market.queue; return market.turn("*") }
            visible: turn !== "running" && (market.updateCount > 0 || turn === "waiting")
            primary: turn !== "waiting"
            icon: turn === "waiting" ? win.clock : ""
            label: turn === "waiting" ? qsTr("Waiting") : qsTr("Update all")
            Accessible.name: turn === "waiting" ? qsTr("%1 is waiting. Take it out of the queue").arg(qsTr("Updates")) : label
            onClicked: turn === "waiting" ? market.cancel("*") : market.upgradeAll()
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Column {
        id: notes
        anchors { top: top.bottom; topMargin: 16; left: parent.left; right: parent.right }
        spacing: 8

        Rectangle {
            visible: market.forgets
            width: parent.width; height: forgets.implicitHeight + 20; radius: theme.radiusControl
            color: theme.soft
            Text {
                id: forgets
                x: 12; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 24
                wrapMode: Text.WordWrap
                text: qsTr("This Pi forgets all changes at every restart, so updates would be gone too. To install them, turn that off in Settings → Startup and speed and restart.")
                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.dark
            }
        }
        Rectangle {
            visible: market.restartNeeded && !market.queued
            width: parent.width; height: restart.implicitHeight + 20; radius: theme.radiusControl
            color: theme.soft
            Text {
                id: restart
                x: 12; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 24
                wrapMode: Text.WordWrap
                text: qsTr("Restart the Pi to finish updating.")
                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.dark
            }
        }
    }

    ListView {
        id: updateList
        Basic.ScrollBar.vertical: ScrollLine { flick: updateList; gap: 4 }
        anchors { top: notes.bottom; topMargin: notes.height > 0 ? 8 : 0; left: parent.left; right: parent.right; bottom: auto.top; bottomMargin: 10 }
        model: market.updates
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        // The list is a plain array, so each first row of a group draws its heading itself
        delegate: Item {
            id: entry
            required property var modelData
            required property int index
            readonly property bool heads: index === 0 || market.updates[index - 1]?.group !== modelData.group
            width: ListView.view.width
            readonly property int headHeight: Math.round(36 * Math.max(1, theme.textScale))
            height: row.height + (heads ? headHeight : 0)
            Text {
                visible: entry.heads
                x: 10; y: entry.headHeight - implicitHeight - 10
                text: entry.modelData.group === "apps" ? qsTr("Applications") : qsTr("System")
                Accessible.role: Accessible.Heading
                Accessible.name: text
                font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.Bold; color: win.muted
            }
            Rectangle {
                id: row
                readonly property bool boot: entry.modelData.bootloader === true   // not a package
                y: entry.heads ? entry.headHeight : 0
                width: entry.width
                height: boot ? Math.max(48, names.implicitHeight + 12) : 48
                radius: theme.radiusControl
                color: hover.containsMouse ? theme.subtle : "transparent"
                // Short versions; the full ones while the pointer is on the row.
                MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true }
                AppLogo { id: logo; visible: !row.boot; x: 10; anchors.verticalCenter: parent.verticalCenter; size: 30; source: entry.modelData.icon; name: entry.modelData.name }
                Icon { visible: row.boot; x: 15; anchors.verticalCenter: parent.verticalCenter; size: 20; color: win.muted; path: "M7 7h10v10H7zM10 3v4M14 3v4M10 17v4M14 17v4M3 10h4M3 14h4M17 10h4M17 14h4" }
                Column {
                    id: names
                    anchors { left: parent.left; leftMargin: 52; right: version.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: row.boot ? qsTr("Bootloader") : entry.modelData.name
                        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: win.ink
                    }
                    Text {
                        visible: row.boot
                        width: parent.width; wrapMode: Text.WordWrap
                        text: qsTr("The Pi's own firmware. It works from the next restart.")
                        font.family: "Inter"; font.pixelSize: theme.textSmall; color: win.muted
                    }
                }
                Text {
                    id: version
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    readonly property bool full: hover.containsMouse
                                                 || entry.modelData.fromShort === entry.modelData.toShort
                    text: full ? (entry.modelData.from ? entry.modelData.from + "  →  " : "") + entry.modelData.to
                               : (entry.modelData.fromShort ? entry.modelData.fromShort + "  →  " : "") + entry.modelData.toShort
                    font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted
                }
            }
        }
    }

    Rectangle {
        id: auto
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: autoText.implicitHeight + 20
        radius: theme.radiusControl
        color: theme.subtle
        Column {
            id: autoText
            anchors { left: parent.left; leftMargin: 14; right: autoSwitch.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
            spacing: 2
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: qsTr("Install updates automatically")
                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: win.ink
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: qsTr("Every day, in the background. The bootloader is only updated when you choose Update all.")
                      + (market.updates.some(u => u.package.startsWith("flatpak:")) ? " " + qsTr("The same goes for apps from Flathub.") : "")
                font.family: "Inter"; font.pixelSize: theme.textSmall; color: win.muted
            }
            Text {
                readonly property var last: market.lastAuto
                visible: market.autoUpdates && last.date !== undefined
                width: parent.width; wrapMode: Text.WordWrap
                text: last.date === undefined ? ""
                    : !last.ok ? qsTr("The last time, %1, it did not work.").arg(last.date)
                    : qsTr("Last checked %1.").arg(last.date) + " " + qsTr("%n update(s) installed.", "", last.count)
                font.family: "Inter"; font.pixelSize: theme.textSmall; color: win.muted
            }
        }
        Switch {
            id: autoSwitch
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            name: qsTr("Install updates automatically")
            on: market.autoUpdates
            opacity: market.forgets ? 0.5 : 1
            onClicked: if (!market.forgets) market.setAutoUpdates(!market.autoUpdates)
        }
    }
}
