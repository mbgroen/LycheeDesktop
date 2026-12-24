import QtQuick
import "../../common/qml"

// My music: the albums in your Music folder as covers; a click shows its songs.
// While you search: the songs that match.
Item {
    id: root

    readonly property bool searching: win.query.trim() !== ""
    readonly property var hits: { library.albums; return searching ? library.search(win.query) : [] }

    // ---- all albums ------------------------------------------------------------------
    GridView {
        id: grid
        anchors.fill: parent
        visible: !win.album && !root.searching && library.albums.length > 0
        model: library.albums
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        readonly property int columns: Math.max(2, Math.floor(width / 190))
        cellWidth: width / columns
        cellHeight: cellWidth + 52

        delegate: Item {
            id: cell
            required property var modelData
            width: grid.cellWidth
            height: grid.cellHeight
            Rectangle {
                anchors { fill: parent; margins: 6 }
                radius: 14
                color: area.containsMouse ? theme.subtle : "transparent"
                Cover {
                    id: cover
                    x: 8; y: 8
                    size: parent.width - 16
                    source: cell.modelData.cover
                }
                Column {
                    anchors { top: cover.bottom; topMargin: 8; left: cover.left; right: cover.right }
                    spacing: 1
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: cell.modelData.name
                        font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); font.weight: Font.DemiBold; color: win.ink
                    }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: cell.modelData.artist || qsTr("Various artists")
                        font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: win.muted
                    }
                }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.album = cell.modelData }
            }
        }
    }

    // ---- one album ---------------------------------------------------------------------
    Item {
        anchors.fill: parent
        visible: !!win.album && !root.searching

        Cover {
            id: big
            x: 8; y: 4
            size: 150
            source: win.album ? win.album.cover : ""
        }
        Column {
            anchors { left: big.right; leftMargin: 22; right: parent.right; verticalCenter: big.verticalCenter }
            spacing: 6
            Text {
                width: parent.width; elide: Text.ElideRight
                text: win.album ? (win.album.artist || qsTr("Various artists")) : ""
                font.family: "Inter"; font.pixelSize: Math.round(15 * theme.textScale); font.weight: Font.DemiBold; color: win.ink
            }
            Text {
                text: win.album ? [win.album.year, qsTr("%n song(s)", "", win.album.songs.length)].filter(t => t).join(" · ") : ""
                font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: win.muted
            }
            Row {
                spacing: 8
                topPadding: 8
                Btn { primary: true; icon: win.icons.play; label: qsTr("Play"); onClicked: player.playList(win.album.songs, 0) }
                Btn { icon: "M15 18l-6-6 6-6"; label: qsTr("All albums"); onClicked: win.album = null }
            }
        }
        SongList {
            anchors { top: big.bottom; topMargin: 16; left: parent.left; right: parent.right; bottom: parent.bottom }
            songs: win.album ? win.album.songs : []
            numbered: true
            showAlbum: false
        }
    }

    // ---- search results ------------------------------------------------------------------
    SongList {
        anchors.fill: parent
        visible: root.searching && root.hits.length > 0
        songs: root.hits
    }

    // ---- nothing (yet) ---------------------------------------------------------------------
    Column {
        anchors.centerIn: parent
        width: Math.min(440, parent.width - 40)
        spacing: 14
        visible: (library.albums.length === 0 && !root.searching) || (root.searching && root.hits.length === 0)
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: root.searching ? qsTr("No songs found for “%1”.").arg(win.query.trim())
                : library.scanning ? qsTr("Looking for music…")
                : qsTr("There is no music in your Music folder yet. Copy songs into it, from a USB stick for example, and they appear here.")
            font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); color: win.muted
        }
        Btn {
            visible: !root.searching && !library.scanning
            anchors.horizontalCenter: parent.horizontalCenter
            icon: win.icons.folder
            label: qsTr("Open the Music folder")
            onClicked: library.openFolder()
        }
    }
}
