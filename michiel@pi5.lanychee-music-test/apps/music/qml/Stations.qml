import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"
import "Roving.js" as Roving

// Radio stations, two next to each other where there is room: logo, name, country and
// style, a heart to keep it. The arrow keys choose, Enter plays, Tab goes to the heart.
Item {
    id: root

    property var stations: []
    property bool loading: false
    property string empty: ""

    GridView {
        id: list
        anchors.fill: parent
        model: root.stations
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: false
        readonly property int columns: width >= 620 * Math.max(1, theme.textScale) ? 2 : 1
        cellWidth: width / columns
        cellHeight: Math.max(64, theme.textBody + theme.textHint + 34)

        Basic.ScrollBar.vertical: ScrollLine { flick: list; gap: 4 }
        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            readonly property bool current: GridView.isCurrentItem
            readonly property bool playing: player.state !== "stopped" && player.now.uuid === modelData.uuid
            readonly property bool favourite: { radio.favourites; return radio.isFavourite(modelData.uuid) }
            property alias row: row
            readonly property string about: [modelData.countrycode === radio.country ? "" : modelData.country, modelData.tags,
                modelData.bitrate > 0 ? modelData.bitrate + " kbit/s" : ""].filter(t => t).join(" · ")
            width: list.cellWidth
            height: list.cellHeight
            function press() { if (playing) player.stop(); else win.playStation(modelData); }

            Rectangle {
                id: row
                anchors { fill: parent; margins: 2 }
                radius: theme.radiusControl
                color: cell.playing ? theme.soft : (area.containsMouse ? theme.subtle : "transparent")
                activeFocusOnTab: cell.current
                Accessible.role: Accessible.Button
                Accessible.name: cell.modelData.name
                Accessible.description: cell.about
                Accessible.onPressAction: cell.press()
                Keys.onSpacePressed: cell.press()
                Keys.onReturnPressed: cell.press()
                Keys.onEnterPressed: cell.press()
                Keys.onLeftPressed: Roving.go(list, cell.index - 1)
                Keys.onRightPressed: Roving.go(list, cell.index + 1)
                Keys.onUpPressed: Roving.go(list, cell.index - list.columns)
                Keys.onDownPressed: Roving.go(list, cell.index + list.columns)
                FocusRing { anchors.margins: 0 }

                Cover {
                    id: logo
                    x: 10; anchors.verticalCenter: parent.verticalCenter
                    size: 44
                    source: cell.modelData.favicon || ""
                    icon: win.icons.radio
                    color: theme.field
                    around: row.color.a > 0 ? row.color : theme.card
                }
                Column {
                    anchors { left: logo.right; leftMargin: 12; right: heart.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: 3
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: cell.modelData.name
                        font.family: "Inter"; font.pixelSize: theme.textBody
                        font.weight: cell.playing ? Font.DemiBold : Font.Medium
                        color: cell.playing ? theme.dark : win.ink
                    }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: cell.about
                        font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted
                    }
                }
                MouseArea {
                    id: area
                    anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: heart.left }
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { list.currentIndex = cell.index; cell.press() }
                }
                Rectangle {
                    id: heart
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    width: 36; height: 36; radius: theme.radiusPanel
                    color: heartArea.containsMouse ? theme.field : "transparent"
                    function press() { radio.toggleFavourite(cell.modelData); }
                    activeFocusOnTab: cell.current
                    Accessible.role: Accessible.CheckBox
                    Accessible.name: qsTr("Keep %1 as a favourite").arg(cell.modelData.name)
                    Accessible.checkable: true
                    Accessible.checked: cell.favourite
                    Accessible.onPressAction: press()
                    Accessible.onToggleAction: press()
                    Keys.onSpacePressed: press()
                    Keys.onReturnPressed: press()
                    FocusRing {}
                    Icon {
                        anchors.centerIn: parent
                        path: win.icons.favourites
                        size: 18
                        color: cell.favourite ? theme.accent : win.muted
                    }
                    Icon {   // filled in: a smaller heart drawn thick inside the outline
                        anchors.centerIn: parent
                        visible: cell.favourite
                        path: "M12 18.5s-5.5-3.6-5.5-8a3 3 0 0 1 5.5-1.8a3 3 0 0 1 5.5 1.8c0 4.4-5.5 8-5.5 8z"
                        size: 18
                        stroke: 3
                        color: theme.accent
                    }
                    MouseArea {
                        id: heartArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: heart.press()
                    }
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        width: Math.min(420, parent.width - 40)
        visible: root.stations.length === 0
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: root.loading ? qsTr("Loading stations…") : root.empty
        font.family: "Inter"; font.pixelSize: theme.textBody; color: win.muted
    }
}
