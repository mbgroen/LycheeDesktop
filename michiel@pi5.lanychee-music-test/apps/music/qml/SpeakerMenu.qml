import QtQuick
import "../../common/qml"

// The speakers, opened from the player bar: a tick at the one that plays, and the
// AirPlay switch. The same setting as Sound in the quick panel.
Item {
    id: root

    property bool open: false
    property real above: 112      // from the bottom of the window to the bottom of the card
    visible: open
    // Ask the AirPlay speakers again each time: a setting may have changed meanwhile
    onOpenChanged: if (open) { speakers.recheck(); first.restart(); }
    // The keyboard goes to the first speaker (else it stays where it was)
    Timer { id: first; interval: 0; onTriggered: { const item = choices.itemAt(0); if (item) item.forceActiveFocus(Qt.TabFocusReason); } }

    // A click outside closes it
    MouseArea { anchors.fill: parent; onClicked: root.open = false }

    Rectangle {
        id: card
        anchors { right: parent.right; rightMargin: 30; bottom: parent.bottom; bottomMargin: root.above }
        width: 320
        height: col.height + 20
        radius: theme.radiusPanel
        color: theme.card
        border.color: win.line

        MouseArea { anchors.fill: parent }   // clicks on the card stay on it

        Column {
            id: col
            x: 10; y: 10
            width: parent.width - 20
            spacing: 2

            Text {
                leftPadding: 10; topPadding: 4; bottomPadding: 6
                text: qsTr("Play on")
                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: win.ink
            }

            Repeater {
                id: choices
                model: speakers.speakers
                Rectangle {
                    id: row
                    required property var modelData
                    readonly property bool chosen: speakers.current === modelData.id
                    width: col.width
                    height: modelData.refused || modelData.locked ? 50 : 40
                    radius: theme.radiusControl
                    color: chosen ? theme.soft : (area.containsMouse ? theme.subtle : "transparent")
                    activeFocusOnTab: true
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData.name
                    Accessible.checkable: true
                    Accessible.checked: chosen
                    Accessible.onPressAction: speakers.choose(modelData.id)
                    Keys.onSpacePressed: speakers.choose(modelData.id)
                    Keys.onReturnPressed: speakers.choose(modelData.id)
                    FocusRing { anchors.margins: 0 }
                    Icon {
                        id: kind
                        x: 10; anchors.verticalCenter: parent.verticalCenter
                        size: 16
                        path: row.modelData.airplay ? "M6 18H4a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h16a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2h-2M12 15l5 6H7z" : win.icons.speaker
                        color: row.chosen ? theme.dark : win.muted
                    }
                    Column {
                        anchors { left: kind.right; leftMargin: 11; right: tick.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        spacing: 1
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: row.modelData.name
                            font.family: "Inter"; font.pixelSize: theme.textBody
                            font.weight: row.chosen ? Font.DemiBold : Font.Normal
                            color: row.modelData.refused || row.modelData.locked ? win.muted : (row.chosen ? theme.dark : win.ink)
                        }
                        Text {   // asks for a password: a click asks for it
                            visible: !!row.modelData.locked
                            width: parent.width
                            elide: Text.ElideRight
                            text: qsTr("Asks for a password · click to type it")
                            font.family: "Inter"; font.pixelSize: theme.textSmall; color: win.muted
                        }
                        Text {   // a Mac or Apple TV that only allows its own Apple account
                            visible: !!row.modelData.refused
                            width: parent.width
                            elide: Text.ElideRight
                            text: qsTr("Does not allow this computer · click for help")
                            font.family: "Inter"; font.pixelSize: theme.textSmall; color: "#B4434F"
                        }
                    }
                    Icon {
                        id: tick
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        visible: row.chosen
                        path: "M5 12.5l4.5 4.5L19 7"
                        size: 16
                        color: theme.dark
                    }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: speakers.choose(row.modelData.id) }
                }
            }
            Text {
                visible: speakers.speakers.length === 0
                width: col.width
                leftPadding: 10; rightPadding: 10; bottomPadding: 4
                wrapMode: Text.WordWrap
                text: speakers.showAirplay ? qsTr("No speakers. Connect a screen with speakers, headphones or a Bluetooth speaker, or turn on AirPlay speakers.")
                                           : qsTr("No speakers. Connect a screen with speakers, headphones or a Bluetooth speaker.")
                font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted
            }

            Rectangle { visible: speakers.showAirplay; width: col.width; height: 1; color: win.line }

            Item {   // AirPlay speakers are left out of Music for now (see speakers.py)
                visible: speakers.showAirplay
                width: col.width
                height: 52
                Column {
                    anchors { left: parent.left; leftMargin: 10; right: airSwitch.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    Text {
                        text: qsTr("AirPlay speakers")
                        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: win.ink
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: speakers.airplay && !speakers.speakers.some(s => s.airplay)
                              ? qsTr("Looking for AirPlay speakers…") : qsTr("Receivers and speakers")
                        font.family: "Inter"; font.pixelSize: theme.textSmall; color: win.muted
                    }
                }
                Switch {
                    id: airSwitch
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    on: speakers.airplay
                    onClicked: speakers.setAirplay(!speakers.airplay)
                }
            }
        }
    }
}
