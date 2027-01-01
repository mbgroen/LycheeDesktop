import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// The apps of a group, as cards. A click shows one app in full.
GridView {
    id: grid

    // Made again when the catalogue changes, not after installing: you keep your place.
    // Only "Installed" follows what is installed.
    readonly property var rows: {
        market.version;
        if (win.page === "installed") win.tick;
        return market.ready ? market.apps(win.page, win.query) : [];
    }
    readonly property int columns: Math.max(2, Math.floor(width / 250))

    model: rows
    clip: true
    cellWidth: width / columns
    cellHeight: Math.max(126, Math.round(74 * theme.textScale) + theme.heightCompact + 24)
    boundsBehavior: Flickable.StopAtBounds

    Basic.ScrollBar.vertical: ScrollLine { flick: grid; gap: 4 }
    header: Item {
        width: grid.width
        height: week.active && week.item ? week.item.height : flathub.active && flathub.item ? flathub.item.height : line.active && line.item ? line.item.height : 0
        onHeightChanged: if (grid.atTop) Qt.callLater(grid.positionViewAtBeginning)     // the queue came or grew: in sight
        Loader {
            id: line
            x: 5
            width: parent.width - 10
            active: win.page === "installed" && win.query.trim() === "" && market.queue.length > 0
            sourceComponent: QueueList { width: line.width }
        }
        Loader {
            id: week
            width: parent.width
            active: win.page === "picks" && win.query.trim() === ""
            sourceComponent: WeekCard { width: week.width }
        }
        Loader {
            id: flathub
            x: 5
            width: parent.width - 10
            active: win.page === "flathub" && win.query.trim() === ""
            sourceComponent: FlathubCard { width: flathub.width }
        }
    }
    onRowsChanged: Qt.callLater(positionViewAtBeginning)
    property bool atTop: true
    onContentYChanged: atTop = atYBeginning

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
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.open = cell.modelData.package }
            Column {
                anchors { left: logo.right; leftMargin: 12; right: parent.right; rightMargin: 12; top: parent.top; topMargin: 10 }
                spacing: 3
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: cell.modelData.name
                    font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: win.ink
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
            Text {      // under Installed: where it came from; elsewhere: from Flathub, and how large
                anchors { left: logo.right; leftMargin: 12; right: button.left; rightMargin: 8; verticalCenter: button.verticalCenter }
                visible: text !== ""
                elide: Text.ElideRight
                text: { win.tick; return win.page === "installed" ? market.source(cell.modelData.package) : cell.modelData.note }
                font.family: "Inter"; font.pixelSize: theme.textSmall; font.weight: Font.DemiBold; color: win.muted
            }
            InstallButton {
                id: button
                anchors { right: parent.right; rightMargin: 10; bottom: parent.bottom; bottomMargin: 8 }
                width: implicitWidth; height: implicitHeight
                pkg: cell.modelData.package
                name: cell.modelData.name
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: grid.count === 0 && !(win.page === "flathub" && win.query.trim() === "") && !(win.page === "installed" && market.queue.length > 0)
        width: parent.width - 80
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: !market.ready ? qsTr("Reading the list of software…")
            : win.query.trim() !== "" ? qsTr("No apps found for “%1”. Turn on Advanced to search all packages.").arg(win.query.trim())
            : win.page === "installed" ? qsTr("No apps installed from Market yet.") : qsTr("Nothing here yet.")
        font.family: "Inter"; font.pixelSize: theme.textBody; color: win.muted
    }
}
