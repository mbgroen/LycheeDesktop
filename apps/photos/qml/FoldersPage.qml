import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// Which folders are in the library.
Flickable {
    id: root
    contentHeight: col.height
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Basic.ScrollBar.vertical: ScrollLine { flick: root; gap: 4 }

    Column {
        id: col
        width: Math.min(root.width - 16, 680)
        spacing: 12
        Text {
            width: parent.width; wrapMode: Text.WordWrap
            text: qsTr("The library shows the photos and videos in these folders, and in the folders in them. The files stay where they are.")
            font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
            Accessible.role: Accessible.StaticText; Accessible.name: text
        }
        Repeater {
            model: photos.folders
            Rectangle {
                id: card
                required property var modelData
                required property int index
                width: col.width
                height: words.height + 28
                radius: theme.radiusCard
                color: theme.subtle
                border.color: theme.line
                IconTile { id: tile; x: 16; anchors.verticalCenter: parent.verticalCenter; size: 36; tint: "#4F7BD9"; path: win.icons.folder }
                Column {
                    id: words
                    anchors { left: tile.right; leftMargin: 14; right: away.visible ? away.left : parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    Text { width: parent.width; elide: Text.ElideRight; text: card.modelData.name; font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink }
                    Text {
                        width: parent.width; elide: Text.ElideMiddle
                        text: card.modelData.where + "  ·  " + (!card.modelData.there && card.modelData.own ? qsTr("Not connected") : qsTr("Photos and videos: %1").arg(card.modelData.count))
                        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
                        Accessible.role: Accessible.StaticText; Accessible.name: card.modelData.name + ": " + text
                    }
                }
                SmallBtn { id: away; objectName: "remove" + card.index; visible: card.modelData.own; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } label: qsTr("Remove from the library"); onClicked: photos.removeFolder(card.modelData.path) }
            }
        }
        Btn { objectName: "addFolder"; label: qsTr("Add a folder"); icon: win.icons.plus; onClicked: photos.addFolder() }
    }
}
