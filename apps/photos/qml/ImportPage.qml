import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// Copying photos from a USB stick, memory card, camera or phone to Pictures.
Flickable {
    id: root
    contentHeight: col.height
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Basic.ScrollBar.vertical: ScrollLine { flick: root; gap: 4 }

    component Words: Text { width: col.width; wrapMode: Text.WordWrap; font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted; Accessible.role: Accessible.StaticText; Accessible.name: text }

    Column {
        id: col
        width: Math.min(root.width - 16, 680)
        spacing: 14
        Words { text: qsTr("Photos and videos are copied to Pictures, in a folder for each month. What is in the library already is left out, and nothing is deleted from the device.") }
        Repeater {
            model: bring.sources
            Rectangle {
                id: card
                required property var modelData
                required property int index
                readonly property bool busy: bring.where === modelData.uri
                width: col.width
                height: inside.height + 32
                radius: theme.radiusCard
                color: theme.subtle
                border.color: theme.line
                IconTile { id: tile; x: 16; y: 16; size: 40; tint: card.modelData.camera ? "#8A5BB8" : "#2B8C8C"; path: card.modelData.camera ? win.icons.phone : win.icons.drive }
                Column {
                    id: inside
                    anchors { left: tile.right; leftMargin: 14; right: action.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 4
                    Text { width: parent.width; elide: Text.ElideRight; text: card.modelData.name; font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink }
                    Text {
                        objectName: "found" + card.index
                        width: parent.width; wrapMode: Text.WordWrap
                        visible: text !== ""
                        text: !card.busy ? (card.modelData.camera ? qsTr("Unlock a phone first, and allow access on its screen.") : "")
                            : bring.state === "looking" ? qsTr("Looking for photos…")
                            : bring.state === "copying" ? qsTr("Copying: %1 of %2").arg(bring.copied).arg(bring.new)
                            : bring.new === 0 ? (bring.known ? qsTr("Everything is in the library already.") : qsTr("There are no photos or videos on it."))
                            : qsTr("New: %1 (%2)").arg(bring.new).arg(bring.size) + (bring.known ? "  ·  " + qsTr("In the library already: %1").arg(bring.known) : "")
                        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
                        Accessible.role: Accessible.StaticText; Accessible.name: text
                    }
                    ProgressBar { visible: card.busy && bring.state === "copying"; width: parent.width; value: bring.new ? bring.copied / bring.new : 0 }
                }
                Row {
                    id: action
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    spacing: 8
                    Btn { objectName: "look" + card.index; visible: !card.busy; enabled: bring.state !== "copying"; opacity: enabled ? 1 : 0.5; label: qsTr("Look for photos"); onClicked: bring.choose(card.modelData.uri) }
                    Btn { objectName: "stop" + card.index; visible: card.busy; label: bring.state === "copying" ? qsTr("Stop") : qsTr("Cancel"); onClicked: bring.stop() }
                    Btn { objectName: "copy" + card.index; visible: card.busy && bring.state === "ready" && bring.new > 0; primary: true; label: qsTr("Import"); onClicked: bring.go() }
                }
            }
        }
        Rectangle {
            objectName: "noSource"
            visible: bring.sources.length === 0
            width: col.width; height: none.height + 48
            radius: theme.radiusCard
            color: theme.subtle
            border.color: theme.line
            Column {
                id: none
                anchors.centerIn: parent
                width: parent.width - 48
                spacing: 10
                IconTile { anchors.horizontalCenter: parent.horizontalCenter; size: 52; tint: "#D9822F"; path: win.icons.bring }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: qsTr("Connect a USB stick, memory card, camera or phone"); font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.DemiBold; color: theme.ink; Accessible.role: Accessible.StaticText; Accessible.name: text }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: qsTr("It shows here by itself."); font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted; Accessible.role: Accessible.StaticText; Accessible.name: text }
            }
        }
    }
}
