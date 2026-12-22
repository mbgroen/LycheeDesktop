import QtQuick
import "../../common/qml"

// Radio stations as rows: logo, name, country and style, a heart to keep it.
Item {
    id: root

    property var stations: []
    property bool loading: false
    property string empty: ""

    ListView {
        id: list
        anchors.fill: parent
        model: root.stations
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        spacing: 2

        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property bool playing: player.state !== "stopped" && player.now.uuid === modelData.uuid
            readonly property bool favourite: { radio.favourites; return radio.isFavourite(modelData.uuid) }
            width: list.width
            height: 60
            radius: 12
            color: playing ? theme.soft : (area.containsMouse ? theme.subtle : "transparent")

            Cover {
                id: logo
                x: 10; anchors.verticalCenter: parent.verticalCenter
                size: 44
                source: row.modelData.favicon || ""
                icon: win.icons.radio
                color: theme.field
                around: row.color.a > 0 ? row.color : theme.card
            }
            Column {
                anchors { left: logo.right; leftMargin: 14; right: heart.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                spacing: 3
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: row.modelData.name
                    font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale)
                    font.weight: row.playing ? Font.DemiBold : Font.Medium
                    color: row.playing ? theme.dark : win.ink
                }
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: [row.modelData.countrycode === radio.country ? "" : row.modelData.country, row.modelData.tags,
                           row.modelData.bitrate > 0 ? row.modelData.bitrate + " kbit/s" : ""].filter(t => t).join(" · ")
                    font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: win.muted
                }
            }
            Rectangle {
                id: heart
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                width: 36; height: 36; radius: 18
                color: heartArea.containsMouse ? theme.field : "transparent"
                Icon {
                    anchors.centerIn: parent
                    path: win.icons.favourites
                    size: 18
                    color: row.favourite ? theme.accent : win.muted
                }
                Icon {   // filled in: a smaller heart drawn thick inside the outline
                    anchors.centerIn: parent
                    visible: row.favourite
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
                    onClicked: radio.toggleFavourite(row.modelData)
                }
            }
            MouseArea {
                id: area
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: heart.left }
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: row.playing ? player.stop() : win.playStation(row.modelData)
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
        font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); color: win.muted
    }
}
