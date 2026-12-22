import QtQuick
import "../../common/qml"

// Songs as rows: number, title and artist, album, length. A click plays the
// list from that song on.
ListView {
    id: list

    property var songs: []
    property bool showAlbum: true
    property bool numbered: false    // track numbers instead of covers (one album)

    model: songs
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    spacing: 2

    delegate: Rectangle {
        id: row
        required property var modelData
        required property int index
        readonly property bool playing: player.state !== "stopped" && player.now.uri === modelData.uri
        width: list.width
        height: 52
        radius: 12
        color: playing ? theme.soft : (area.containsMouse ? theme.subtle : "transparent")

        Item {
            id: lead
            x: 10; width: 40; height: parent.height
            Text {
                visible: list.numbered && !row.playing
                anchors.centerIn: parent
                text: row.modelData.track > 0 ? row.modelData.track : row.index + 1
                font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: win.muted
            }
            Cover {
                visible: !list.numbered && !row.playing
                anchors.centerIn: parent
                size: 38
                source: row.modelData.art || ""
            }
            Icon {
                visible: row.playing
                anchors.centerIn: parent
                path: player.state === "paused" ? win.icons.pause : win.icons.speaker
                size: 18
                color: theme.dark
            }
        }
        Column {
            anchors { left: lead.right; leftMargin: 12; right: album.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 2
            Text {
                width: parent.width; elide: Text.ElideRight
                text: row.modelData.title
                font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale)
                font.weight: row.playing ? Font.DemiBold : Font.Medium
                color: row.playing ? theme.dark : win.ink
            }
            Text {
                visible: text !== ""
                width: parent.width; elide: Text.ElideRight
                text: row.modelData.artist || ""
                font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: win.muted
            }
        }
        Text {
            id: album
            anchors { right: dur.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
            width: list.showAlbum ? Math.min(260, list.width * 0.3) : 0
            visible: list.showAlbum
            elide: Text.ElideRight
            text: row.modelData.album || ""
            font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: win.muted
        }
        Text {
            id: dur
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            width: 48
            horizontalAlignment: Text.AlignRight
            text: row.modelData.length > 0 ? win.time(row.modelData.length) : ""
            font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: win.muted
            font.features: { "tnum": 1 }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: row.playing ? player.toggle() : player.playList(list.songs, row.index)
        }
    }
}
