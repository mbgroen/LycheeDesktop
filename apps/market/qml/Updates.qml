import QtQuick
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
            text: market.checking ? qsTr("Looking for updates…")
                : market.updateCount === 0 ? qsTr("Everything is up to date.")
                : qsTr("%n update(s) ready to install.", "", market.updateCount)
            font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); color: win.ink
        }
        Btn { id: check; label: qsTr("Check again"); onClicked: market.refresh(); anchors.verticalCenter: parent.verticalCenter }
        Btn {
            id: all
            visible: market.updateCount > 0 && market.busy === ""
            primary: true
            label: qsTr("Update all")
            onClicked: market.upgradeAll()
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Column {
        id: notes
        anchors { top: top.bottom; topMargin: 16; left: parent.left; right: parent.right }
        spacing: 8

        Rectangle {
            visible: market.restartNeeded && market.busy === ""
            width: parent.width; height: restart.implicitHeight + 20; radius: 12
            color: theme.soft
            Text {
                id: restart
                x: 12; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 24
                wrapMode: Text.WordWrap
                text: qsTr("Restart the Pi to finish updating.")
                font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); font.weight: Font.DemiBold; color: theme.dark
            }
        }

        // The bootloader is not a package, so it has a row of its own
        Item {
            readonly property var boot: market.bootloader
            visible: boot.to !== undefined && !boot.waiting
            width: parent.width; height: Math.max(48, bootText.implicitHeight + 12)
            Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; size: 20; color: win.muted; path: "M7 7h10v10H7zM10 3v4M14 3v4M10 17v4M14 17v4M3 10h4M3 14h4M17 10h4M17 14h4" }
            Column {
                id: bootText
                anchors { left: parent.left; leftMargin: 52; right: bootVersion.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: qsTr("Bootloader")
                    font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold; color: win.ink
                }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: qsTr("The Pi's own firmware. It works from the next restart.")
                    font.family: "Inter"; font.pixelSize: Math.round(11 * theme.textScale); color: win.muted
                }
            }
            Text {
                id: bootVersion
                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                text: parent.boot.to !== undefined ? parent.boot.from + "  →  " + parent.boot.to : ""
                font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: win.muted
            }
        }
    }

    ListView {
        anchors { top: notes.bottom; topMargin: notes.height > 0 ? 8 : 0; left: parent.left; right: parent.right; bottom: auto.top; bottomMargin: 10 }
        model: market.updates
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        delegate: Rectangle {
            id: row
            required property var modelData
            width: ListView.view.width
            height: 48
            radius: 12
            color: hover.containsMouse ? theme.subtle : "transparent"
            // Short versions; the full ones while the pointer is on the row.
            MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true }
            AppLogo { id: logo; x: 10; anchors.verticalCenter: parent.verticalCenter; size: 30; source: row.modelData.icon; name: row.modelData.name }
            Text {
                anchors { left: logo.right; leftMargin: 12; right: version.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                elide: Text.ElideRight
                text: row.modelData.name
                font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold; color: win.ink
            }
            Text {
                id: version
                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                readonly property bool full: hover.containsMouse
                                             || row.modelData.fromShort === row.modelData.toShort
                text: full ? (row.modelData.from ? row.modelData.from + "  →  " : "") + row.modelData.to
                           : (row.modelData.fromShort ? row.modelData.fromShort + "  →  " : "") + row.modelData.toShort
                font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: win.muted
            }
        }
    }

    Rectangle {
        id: auto
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: autoText.implicitHeight + 20
        radius: 12
        color: theme.subtle
        Column {
            id: autoText
            anchors { left: parent.left; leftMargin: 14; right: autoSwitch.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
            spacing: 2
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: qsTr("Install updates automatically")
                font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); font.weight: Font.DemiBold; color: win.ink
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: qsTr("Every day, in the background. The bootloader is only updated when you choose Update all.")
                font.family: "Inter"; font.pixelSize: Math.round(11 * theme.textScale); color: win.muted
            }
            Text {
                readonly property var last: market.lastAuto
                visible: market.autoUpdates && last.date !== undefined
                width: parent.width; wrapMode: Text.WordWrap
                text: last.date === undefined ? ""
                    : !last.ok ? qsTr("The last time, %1, it did not work.").arg(last.date)
                    : qsTr("Last checked %1.").arg(last.date) + " " + qsTr("%n update(s) installed.", "", last.count)
                font.family: "Inter"; font.pixelSize: Math.round(11 * theme.textScale); color: win.muted
            }
        }
        Switch {
            id: autoSwitch
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            name: qsTr("Install updates automatically")
            on: market.autoUpdates
            onClicked: market.setAutoUpdates(!market.autoUpdates)
        }
    }
}
