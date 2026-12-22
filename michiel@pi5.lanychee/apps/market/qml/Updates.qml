import QtQuick
import "../../common/qml"

// Newer versions of the software on this Pi, with one button for all of them.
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
                : market.updates.length === 0 ? qsTr("Everything is up to date.")
                : qsTr("%n update(s) ready to install.", "", market.updates.length)
            font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); color: win.ink
        }
        Btn { id: check; label: qsTr("Check again"); onClicked: market.refresh(); anchors.verticalCenter: parent.verticalCenter }
        Btn {
            id: all
            visible: market.updates.length > 0 && market.busy === ""
            primary: true
            label: qsTr("Update all")
            onClicked: market.upgradeAll()
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    ListView {
        anchors { top: top.bottom; topMargin: 16; left: parent.left; right: parent.right; bottom: parent.bottom }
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
}
