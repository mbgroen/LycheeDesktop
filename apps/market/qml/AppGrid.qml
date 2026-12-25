import QtQuick
import "../../common/qml"

// The apps of a group, as cards. A click shows one app in full.
GridView {
    id: grid

    readonly property var rows: { win.tick; return market.ready ? market.apps(win.page, win.query) : [] }
    readonly property int columns: Math.max(2, Math.floor(width / 250))

    model: rows
    clip: true
    cellWidth: width / columns
    cellHeight: Math.max(92, Math.round(74 * theme.textScale) + 18)
    boundsBehavior: Flickable.StopAtBounds

    delegate: Item {
        id: cell
        required property var modelData
        width: grid.cellWidth
        height: grid.cellHeight

        Rectangle {
            anchors { fill: parent; margins: 5 }
            radius: theme.radiusCard
            color: area.containsMouse ? theme.subtle : theme.card
            border.color: win.line
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: cell.modelData.name
            Accessible.onPressAction: win.open = cell.modelData.package
            Keys.onSpacePressed: win.open = cell.modelData.package
            Keys.onReturnPressed: win.open = cell.modelData.package
            FocusRing { anchors.margins: 0 }

            AppLogo {
                id: logo
                x: 14; anchors.verticalCenter: parent.verticalCenter
                size: 46
                source: cell.modelData.icon
                name: cell.modelData.name
            }
            Column {
                anchors { left: logo.right; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                spacing: 3
                Row {
                    width: parent.width
                    spacing: 6
                    Text {
                        width: Math.min(implicitWidth, parent.width - (tick.visible ? tick.width + 6 : 0))
                        elide: Text.ElideRight
                        text: cell.modelData.name
                        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: win.ink
                    }
                    Rectangle {
                        id: tick
                        visible: cell.modelData.installed
                        width: 16; height: 16; radius: theme.radiusSmall; color: theme.soft
                        anchors.verticalCenter: parent.verticalCenter
                        Icon { anchors.centerIn: parent; size: 11; stroke: 2.4; color: theme.dark; path: "M5 12.5l4.5 4.5L19 7" }
                    }
                }
                Text {
                    width: parent.width
                    maximumLineCount: 2
                    wrapMode: Text.WordWrap
                    elide: Text.ElideRight
                    text: cell.modelData.summary
                    font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted
                    lineHeight: 1.1
                }
            }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.open = cell.modelData.package }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: grid.count === 0
        width: parent.width - 80
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: !market.ready ? qsTr("Reading the list of software…")
            : win.query.trim() !== "" ? qsTr("No apps found for “%1”. Turn on Advanced to search all packages.").arg(win.query.trim())
            : win.page === "installed" ? qsTr("No apps installed from Market yet.") : qsTr("Nothing here yet.")
        font.family: "Inter"; font.pixelSize: theme.textBody; color: win.muted
    }
}
