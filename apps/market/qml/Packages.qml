import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// Advanced: every package that matches the search, with Install or Remove.
ListView {
    id: list

    property var rows: []
    Connections { target: market; function onPackagesFound(r) { list.rows = r } }
    Connections { target: market; function onChanged() { if (win.query.trim().length >= 2) market.searchPackages(win.query) } }

    model: win.query.trim().length >= 2 ? rows : []
    clip: true
    spacing: 4
    boundsBehavior: Flickable.StopAtBounds

    Basic.ScrollBar.vertical: ScrollLine { flick: list; gap: 4 }
    delegate: Rectangle {
        id: row
        required property var modelData
        width: list.width
        height: 54
        radius: theme.radiusControl
        color: hover.containsMouse ? theme.subtle : "transparent"
        MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true }
        Column {
            anchors { left: parent.left; leftMargin: 14; right: button.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 2
            Row {
                spacing: 8
                Text { text: row.modelData.package; font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: win.ink }
                Text {
                    anchors.baseline: parent.children[0].baseline
                    visible: !!row.modelData.version
                    // the short version; the full one while the pointer is on the row
                    text: (hover.containsMouse ? row.modelData.version : row.modelData.versionShort) || ""
                    font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted
                }
                Text {
                    anchors.baseline: parent.children[0].baseline
                    visible: !!row.modelData.source
                    text: "· " + row.modelData.source
                    font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted
                }
            }
            Text { width: parent.width; elide: Text.ElideRight; text: row.modelData.summary; font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted }
        }
        Btn {
            id: button
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            readonly property string turn: { market.queue; return market.turn(row.modelData.package) }
            visible: turn !== "running" && market.busy !== row.modelData.package && !(row.modelData.installed && row.modelData.keep)
            primary: !row.modelData.installed && turn !== "waiting"
            icon: turn === "waiting" ? win.clock : ""
            label: turn === "waiting" ? qsTr("Waiting") : row.modelData.installed ? qsTr("Remove") : qsTr("Install")
            Accessible.name: turn === "waiting" ? qsTr("%1 is waiting. Take it out of the queue").arg(row.modelData.package) : label
            onClicked: turn === "waiting" ? market.cancel(row.modelData.package) : row.modelData.installed ? market.remove(row.modelData.package) : market.install(row.modelData.package)
        }
        // The desktop itself cannot be removed here: say so instead of a button.
        Text {
            anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
            visible: !!row.modelData.installed && !!row.modelData.keep
            text: qsTr("Required")
            font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: win.muted
        }
    }

    Text {
        anchors.centerIn: parent
        visible: list.count === 0
        width: parent.width - 80
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: win.query.trim().length < 2 ? qsTr("Search for any package by its name or what it does. Packages without an app, like libraries and tools for the terminal, are here too.")
                                          : qsTr("No packages found for “%1”.").arg(win.query.trim())
        font.family: "Inter"; font.pixelSize: theme.textBody; color: win.muted
    }
}
