import QtQuick
import "../../common/qml"

// What Flathub is, and the switch for it, above its apps.
Item {
    id: root

    readonly property string turn: { market.queue; return market.turn("flatpak:") }
    readonly property bool coming: turn === "running" || turn === "waiting"
    readonly property bool on: { win.tick; return market.flathubOn }

    height: box.height + 10

    Rectangle {
        id: box
        y: 5
        width: parent.width
        height: words.implicitHeight + 28
        radius: theme.radiusCard
        color: theme.subtle
        Column {
            id: words
            anchors { left: parent.left; leftMargin: 16; right: toggle.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
            spacing: 4
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: qsTr("Show apps from Flathub")
                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: win.ink
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: qsTr("Flathub is a large collection of apps, many straight from their makers and newer than those of Debian. Each app is closed off from the rest and says what it may use. They are larger: the first one also brings parts that they share, often 1 GB.")
                font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted
            }
            Text {
                visible: root.turn !== ""
                width: parent.width; wrapMode: Text.Wrap
                text: root.turn === "failed" ? market.problem("flatpak:") : root.turn === "waiting" ? qsTr("Waiting") : root.turn === "running" ? qsTr("Getting the newest list of software…") : ""
                font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: root.turn === "failed" ? theme.danger : theme.dark
            }
        }
        Switch {
            id: toggle
            anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            name: qsTr("Show apps from Flathub")
            on: root.on || root.coming
            opacity: root.turn === "running" ? 0.5 : 1
            onClicked: root.turn === "running" ? undefined : root.turn === "waiting" ? market.cancel("flatpak:") : market.setFlathub(!root.on)
        }
    }
}
