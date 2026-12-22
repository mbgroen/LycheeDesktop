import QtQuick
import "../../common/qml"

// A media server on the network: its folders, then the songs in a folder.
// The path at the top goes back up.
Item {
    id: root

    // Where you are: Server › Music › Albums
    Flow {
        id: crumbs
        anchors { left: parent.left; right: parent.right; leftMargin: 8 }
        spacing: 4
        visible: network.path.length > 1
        Repeater {
            model: network.path
            Row {
                id: crumb
                required property var modelData
                required property int index
                readonly property bool last: index === network.path.length - 1
                spacing: 4
                Text {
                    text: crumb.modelData.title
                    font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale)
                    font.weight: crumb.last ? Font.DemiBold : Font.Normal
                    color: crumb.last ? win.ink : (crumbArea.containsMouse ? theme.dark : win.muted)
                    MouseArea { id: crumbArea; anchors.fill: parent; enabled: !crumb.last; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: network.back(crumb.index) }
                }
                Text { visible: !crumb.last; text: "›"; font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: win.muted }
            }
        }
    }

    Flickable {
        id: flick
        anchors { top: crumbs.visible ? crumbs.bottom : parent.top; topMargin: crumbs.visible ? 12 : 0; left: parent.left; right: parent.right; bottom: parent.bottom }
        contentHeight: col.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: col
            width: flick.width
            spacing: 2

            Repeater {
                model: network.folders
                Rectangle {
                    id: folder
                    required property var modelData
                    width: col.width
                    height: 52
                    radius: 12
                    color: area.containsMouse ? theme.subtle : "transparent"
                    Cover {
                        id: pic
                        x: 10; anchors.verticalCenter: parent.verticalCenter
                        size: 36
                        source: folder.modelData.art || ""
                        icon: win.icons.folder
                    }
                    Text {
                        anchors { left: pic.right; leftMargin: 14; right: count.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideRight
                        text: folder.modelData.title
                        font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.Medium; color: win.ink
                    }
                    Text {
                        id: count
                        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                        text: (folder.modelData.count > 0 ? folder.modelData.count + "  " : "") + "›"
                        font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: win.muted
                    }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: network.enter(folder.modelData.id, folder.modelData.title) }
                }
            }

            Row {
                visible: network.songs.length > 0
                spacing: 8
                topPadding: network.folders.length ? 14 : 0
                bottomPadding: 8
                leftPadding: 8
                Btn { primary: true; icon: win.icons.play; label: qsTr("Play all"); onClicked: player.playList(network.songs, 0) }
            }
            SongList {
                width: col.width
                height: contentHeight
                interactive: false
                songs: network.songs
            }
        }
    }

    Text {
        anchors.centerIn: parent
        width: Math.min(420, parent.width - 40)
        visible: network.loading || (network.folders.length === 0 && network.songs.length === 0)
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: network.loading ? qsTr("Opening…") : qsTr("This folder is empty.")
        font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); color: win.muted
    }
}
