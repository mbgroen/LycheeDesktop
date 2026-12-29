import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"
import "Roving.js" as Roving

// A media server on the network: its folders, then the songs in a folder.
// The path at the top goes back up.
Item {
    id: root

    property int current: 0      // the folder the arrow keys are on
    function goFolder(i) {
        const item = folders.itemAt(Math.max(0, Math.min(folders.count - 1, i)));
        if (item) item.forceActiveFocus(Qt.TabFocusReason);
    }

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
                    font.family: "Inter"; font.pixelSize: theme.textBody
                    font.weight: crumb.last ? Font.DemiBold : Font.Normal
                    color: crumb.last ? win.ink : (crumbArea.containsMouse ? theme.dark : win.muted)
                    activeFocusOnTab: !crumb.last
                    Accessible.role: crumb.last ? Accessible.StaticText : Accessible.Button
                    Accessible.name: text
                    Accessible.onPressAction: if (!crumb.last) network.back(crumb.index)
                    Keys.onSpacePressed: network.back(crumb.index)
                    Keys.onReturnPressed: network.back(crumb.index)
                    FocusRing { radius: theme.radiusSmall }
                    MouseArea { id: crumbArea; anchors.fill: parent; enabled: !crumb.last; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: network.back(crumb.index) }
                }
                Text { visible: !crumb.last; text: "›"; font.family: "Inter"; font.pixelSize: theme.textBody; color: win.muted }
            }
        }
    }

    Flickable {
        id: flick
        anchors { top: crumbs.visible ? crumbs.bottom : parent.top; topMargin: crumbs.visible ? 12 : 0; left: parent.left; right: parent.right; bottom: parent.bottom }
        contentHeight: col.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Basic.ScrollBar.vertical: ScrollLine { flick: flick; gap: 4 }
        Column {
            id: col
            width: flick.width
            spacing: 2

            Repeater {
                id: folders
                model: network.folders
                Rectangle {
                    id: folder
                    required property var modelData
                    required property int index
                    function press() { network.enter(modelData.id, modelData.title); }
                    activeFocusOnTab: index === Math.min(root.current, folders.count - 1)
                    onActiveFocusChanged: if (activeFocus) { root.current = index; Roving.reveal(folder, flick) }
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.title
                    Accessible.onPressAction: press()
                    Keys.onSpacePressed: press()
                    Keys.onReturnPressed: press()
                    Keys.onEnterPressed: press()
                    Keys.onUpPressed: root.goFolder(index - 1)
                    Keys.onDownPressed: root.goFolder(index + 1)
                    FocusRing { anchors.margins: 0 }
                    width: col.width
                    height: 52
                    radius: theme.radiusControl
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
                        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.Medium; color: win.ink
                    }
                    Text {
                        id: count
                        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                        text: (folder.modelData.count > 0 ? folder.modelData.count + "  " : "") + "›"
                        font.family: "Inter"; font.pixelSize: theme.textBody; color: win.muted
                    }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: folder.press() }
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
                scroller: flick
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
        font.family: "Inter"; font.pixelSize: theme.textBody; color: win.muted
    }
}
