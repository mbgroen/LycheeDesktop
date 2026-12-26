import QtQuick

// The battery in the quick panel: how full, how long, and the power profile.
Rectangle {
    id: root

    readonly property color tint: Battery.level === 2 ? Theme.danger : Battery.level === 1 ? Theme.warn : Theme.accentDark
    function label(profile) {
        return profile === "power-saver" ? I18n.tr("Saver") : profile === "performance" ? I18n.tr("Fast") : I18n.tr("Balanced");
    }

    implicitHeight: col.implicitHeight + 24
    radius: Theme.radiusCard
    color: Theme.subtle
    border.width: Theme.contrast ? 1 : 0
    border.color: Theme.line

    Column {
        id: col
        x: 14; y: 12
        width: parent.width - 28
        spacing: 10

        Item {
            width: parent.width
            height: 22
            Accessible.role: Accessible.StaticText
            Accessible.name: I18n.tr("Battery %1%").arg(Battery.percent) + ", " + Battery.status
            Row {
                spacing: 8
                anchors.verticalCenter: parent.verticalCenter
                BatteryIcon { color: root.tint }
                Text {
                    text: Battery.percent + "%"
                    color: Theme.ink
                    font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.Bold }
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            Text {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                text: Battery.status
                color: Theme.inkMuted
                font { family: Theme.font; pixelSize: Theme.textHint }
            }
        }

        // Power profile: only where the computer offers a choice
        Row {
            visible: Battery.profiles.length > 1
            width: parent.width
            spacing: 6
            Repeater {
                model: Battery.profiles
                Rectangle {
                    id: choice
                    required property string modelData
                    readonly property bool chosen: Battery.profile === modelData
                    width: (col.width - (Battery.profiles.length - 1) * 6) / Battery.profiles.length
                    height: 32
                    radius: Theme.radiusControl
                    color: chosen ? Theme.accent : mouse.containsMouse ? Theme.hover : Theme.card
                    activeFocusOnTab: true
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: root.label(modelData)
                    Accessible.checked: chosen
                    Accessible.onPressAction: Battery.setProfile(modelData)
                    Keys.onSpacePressed: Battery.setProfile(modelData)
                    Keys.onReturnPressed: Battery.setProfile(modelData)
                    FocusRing {}
                    Text {
                        anchors.centerIn: parent
                        width: parent.width - 8
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: root.label(choice.modelData)
                        color: choice.chosen ? "white" : Theme.ink
                        font { family: Theme.font; pixelSize: Theme.textHint; weight: Font.DemiBold }
                    }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Battery.setProfile(choice.modelData)
                    }
                }
            }
        }
    }
}
