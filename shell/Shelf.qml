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

            // Search field (Kompas comes later)
            Rectangle {
                width: 200; height: 50; radius: 15
                anchors.verticalCenter: parent.verticalCenter
                color: Qt.rgba(1, 1, 1, 0.85)
                Row {
                    anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                    spacing: 10
                    Icon { path: Icons.search; color: Theme.inkMuted; size: 18 }
                    Text {
                        text: "Zoek of start…"
                        color: Theme.inkMuted
                        font { family: Theme.font; pixelSize: 14; weight: Font.Medium }
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            Rectangle { width: 1; height: 40; color: Qt.rgba(28 / 255, 32 / 255, 51 / 255, 0.15); anchors.verticalCenter: parent.verticalCenter }

            AppButton { name: "Bestanden"; desktopId: "pcmanfm"; iconPath: Icons.folder; tint: "#4F7BD9" }
            AppButton { name: "Web"; desktopId: "chromium"; iconPath: Icons.globe; tint: Theme.accent }
            AppButton { name: "Teksteditor"; desktopId: "org.xfce.mousepad"; appId: "org.xfce.mousepad"; iconPath: Icons.note; tint: "#D9A23A" }
            AppButton { name: "Terminal"; desktopId: "lxterminal"; iconPath: Icons.terminal; tint: "#2B3050" }
            AppButton { name: "Thonny"; desktopId: "org.thonny.Thonny"; appId: "thonny"; iconPath: Icons.code; tint: "#2F7D5B" }
            AppButton { name: "Media"; desktopId: "vlc"; iconPath: Icons.play; tint: "#E0784F" }
            AppButton { name: "Werkplaats"; desktopId: "rp-prefapps"; iconPath: Icons.bag; tint: "#6A6FD8" }
        }
    }
}
