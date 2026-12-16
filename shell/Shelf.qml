import QtQuick
import Quickshell
import Quickshell.Wayland

// The shelf at the bottom: a search field and the pinned apps.
PanelWindow {
    id: root

    WlrLayershell.namespace: "lychee-shelf"
    anchors.bottom: true
    margins.bottom: 14
    implicitWidth: shelf.width
    implicitHeight: shelf.height + 34   // room for the hover label
    exclusiveZone: shelf.height + 14
    color: "transparent"

    // Only the shelf itself catches the mouse, not the empty space above it.
    mask: Region { item: shelf }

    Rectangle {
        id: shelf
        anchors.bottom: parent.bottom
        width: content.implicitWidth + 24
        height: 74
        radius: 24
        color: Theme.glass
        border.color: Theme.glassBorder

        Row {
            id: content
            anchors.centerIn: parent
            spacing: 10

            // Search field: opens Compass
            Rectangle {
                width: 200; height: 50; radius: 15
                border.color: searchMouse.containsMouse ? Theme.accent : "transparent"
                border.width: 1.5
                MouseArea {
                    id: searchMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.compassOpen = true
                }
                anchors.verticalCenter: parent.verticalCenter
                color: Qt.rgba(1, 1, 1, 0.85)
                Row {
                    anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                    spacing: 10
                    Icon { path: Icons.search; color: Theme.inkMuted; size: 18 }
                    Text {
                        text: I18n.tr("Search or start…")
                        color: Theme.inkMuted
                        font { family: Theme.font; pixelSize: 14; weight: Font.Medium }
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            Rectangle { width: 1; height: 40; color: Qt.rgba(28 / 255, 32 / 255, 51 / 255, 0.15); anchors.verticalCenter: parent.verticalCenter }

            Repeater {
                model: Apps.pinned
                AppButton {
                    required property string modelData
                    desktopId: modelData
                    name: Apps.info(modelData).name
                    iconPath: Apps.info(modelData).icon
                    tint: Apps.tintFor(modelData)
                }
            }
        }
    }
}
