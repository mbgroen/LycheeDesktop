import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Window

// The switches for I²C, SPI, serial and 1-Wire, with a bar to restart the Pi
// when a change needs it. Used by Pi Lab; needs `interfaces`
// (interfaces.py) and `theme` in the QML context.
Item {
    id: root

    readonly property color ink: theme.ink
    readonly property color muted: theme.muted
    readonly property string powerIcon: "M12 3v8M7.5 6.5a7 7 0 1 0 9 0"

    // Large letters or a small window: the switches scroll above the bar instead of running into it
    Flickable {
        id: list
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: bar.top
        anchors.bottomMargin: 8
        clip: true
        Basic.ScrollBar.vertical: ScrollLine { flick: list; gap: 4 }
        contentHeight: switches.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        // The keyboard can reach a switch that is scrolled out of sight
        function reveal(item) {
            for (let p = item; p; p = p.parent) {
                if (p !== switches) continue;
                const y = item.mapToItem(switches, 0, 0).y;
                if (y - 24 < contentY) contentY = Math.max(0, y - 24);
                else if (y + item.height + 24 > contentY + height)
                    contentY = Math.max(0, Math.min(contentHeight - height, y + item.height + 24 - height));
                return;
            }
        }
        Connections {
            target: list.Window.window
            function onActiveFocusItemChanged() { list.reveal(list.Window.activeFocusItem); }
        }
    Column {
        id: switches
        width: parent.width
        spacing: 8

        Repeater {
            model: interfaces.items
            delegate: Rectangle {
                id: item
                required property var modelData
                width: parent.width
                height: Math.max(74, about.implicitHeight + 20)
                radius: theme.radiusCard
                color: modelData.on ? theme.soft : theme.subtle
                Behavior on color { ColorAnimation { duration: theme.fast } }

                Column {
                    id: about
                    anchors.left: parent.left
                    anchors.right: toggle.left
                    anchors.leftMargin: 14
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Row {
                        spacing: 8
                        Text {
                            text: item.modelData.name
                            font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold
                            color: item.modelData.on ? theme.dark : root.ink
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: item.modelData.pins
                            font.family: "Inter"; font.pixelSize: theme.textSmall; color: root.muted
                        }
                        Rectangle {
                            visible: item.modelData.restart
                            anchors.verticalCenter: parent.verticalCenter
                            width: badge.implicitWidth + 12
                            height: 18
                            radius: theme.radiusSmall
                            color: "white"
                            border.color: theme.accent
                            Text {
                                id: badge
                                anchors.centerIn: parent
                                text: qsTr("after restart")
                                font.family: "Inter"; font.pixelSize: theme.textTiny; font.weight: Font.DemiBold
                                color: theme.accent
                            }
                        }
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: item.modelData.about
                        font.family: "Inter"; font.pixelSize: theme.textHint; color: root.muted
                    }
                }

                Switch {
                    id: toggle
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    on: item.modelData.on
                    opacity: interfaces.busy === item.modelData.key ? 0.5 : 1
                    onClicked: interfaces.setOn(item.modelData.key, !item.modelData.on)
                }
            }
        }
    }

    }

    // Restart, or where these settings also live
    Rectangle {
        id: bar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Math.max(54, note.implicitHeight + 16)
        radius: theme.radiusCard
        color: interfaces.needsRestart ? root.ink : "transparent"

        property bool sure: false
        Timer { id: unsure; interval: 4000; onTriggered: parent.sure = false }

        Text {
            id: note
            anchors.left: parent.left
            anchors.right: restartBtn.visible ? restartBtn.left : parent.right
            anchors.leftMargin: interfaces.needsRestart ? 16 : 4
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            wrapMode: Text.WordWrap
            font.family: "Inter"; font.pixelSize: theme.textHint
            color: interfaces.needsRestart ? "white" : root.muted
            text: interfaces.needsRestart
                ? qsTr("Restart the computer to make the change work.")
                : qsTr("The same settings as in raspi-config, under Interface Options.")
        }
        Btn {
            id: restartBtn
            visible: interfaces.needsRestart
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            primary: true
            icon: root.powerIcon
            label: parent.sure ? qsTr("Click once more") : qsTr("Restart now")
            onClicked: {
                if (parent.sure) interfaces.restart();
                else { parent.sure = true; unsure.restart(); }
            }
        }
    }
}
