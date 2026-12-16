import QtQuick
import Quickshell
import Quickshell.Wayland

// New notifications appear for a few seconds at the top right.
PanelWindow {
    id: root

    visible: Notifs.popups.length > 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "lychee-notifications"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins { top: 52; right: 12 }
    implicitWidth: 360
    implicitHeight: Math.max(1, stack.implicitHeight)
    color: "transparent"

    Column {
        id: stack
        width: parent.width
        spacing: 8

        Repeater {
            model: Notifs.popups.slice(-3)
            NotificationCard {
                id: card
                required property var modelData
                notification: modelData
                popup: true
                width: stack.width

                Timer {
                    running: true
                    // Urgent notifications stay until you close them.
                    interval: card.modelData.expireTimeout > 0 ? card.modelData.expireTimeout * 1000 : 6000
                    onTriggered: if (card.modelData.urgency !== 2) Notifs.hidePopup(card.modelData)
                }
            }
        }
    }
}
