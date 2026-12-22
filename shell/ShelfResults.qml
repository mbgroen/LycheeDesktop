import QtQuick
import Quickshell
import Quickshell.Wayland

// What you type in the search field of the shelf: the best results, just above
// the shelf. The last row opens Compass with the same text, for everything else.
PanelWindow {
    id: root

    readonly property var shown: ShellState.shelfResults.slice(0, 6)
    visible: ShellState.shelfQuery.trim() !== ""
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "lychee-shelf-results"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None   // the keyboard stays in the field
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    // Larger than the list, for the shadow around it
    margins.bottom: 14 + ShellState.shelfHeight
    implicitWidth: Math.max(420, ShellState.shelfWidth * 0.6) + 40
    implicitHeight: card.height + 10 + 20
    mask: Region { item: card }
    color: "transparent"

    function start(item) {
        ShellState.shelfStop();
        if (item) item.run();
    }

    Shadow { target: card }
    Rectangle {
        id: card
        x: 20; y: 20
        width: parent.width - 40
        height: list.implicitHeight + 16
        radius: 20
        color: Theme.panel
        border.color: Theme.glassBorder

        Column {
            id: list
            x: 8; y: 8
            width: parent.width - 16

            Text {
                visible: root.shown.length === 0
                width: parent.width
                height: 44
                leftPadding: 12
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: I18n.tr("Nothing found for “%1”.").arg(ShellState.shelfQuery.trim())
                color: Theme.inkMuted
                font { family: Theme.font; pixelSize: Math.round(14 * Theme.textScale) }
            }

            Repeater {
                model: root.shown
                Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool isCurrent: index === ShellState.shelfCurrent
                    width: list.width
                    height: 48
                    radius: 12
                    color: isCurrent ? Theme.accentSoft : (hover.containsMouse ? Theme.subtle : "transparent")

                    AppIcon {
                        x: 10; anchors.verticalCenter: parent.verticalCenter
                        size: 30
                        desktopId: row.modelData.desktopId
                        systemIcon: row.modelData.icon
                        label: row.modelData.name
                        glyph: row.modelData.glyph
                    }
                    Column {
                        x: 52; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - x - 90
                        Text {
                            width: parent.width; elide: Text.ElideRight
                            text: row.modelData.name; color: Theme.ink
                            font { family: Theme.font; pixelSize: Math.round(14 * Theme.textScale); weight: Font.DemiBold }
                        }
                        Text {
                            width: parent.width; elide: Text.ElideRight
                            text: row.modelData.sub; color: Theme.inkMuted
                            font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale) }
                        }
                    }
                    Text {
                        visible: row.isCurrent
                        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        text: "↵ " + (row.modelData.kind === "calc" ? I18n.tr("Copy") : row.modelData.kind === "action" ? I18n.tr("Run") : I18n.tr("Open"))
                        color: Theme.accentDark
                        font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold }
                    }
                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: ShellState.shelfCurrent = row.index
                        onPressed: root.start(row.modelData)
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: Theme.line; visible: true }

            // Everything else: Compass, with the same text
            Rectangle {
                width: list.width
                height: 40
                radius: 12
                color: more.containsMouse ? Theme.subtle : "transparent"
                Row {
                    x: 14; anchors.verticalCenter: parent.verticalCenter
                    spacing: 10
                    Icon { path: Icons.compass; size: 16; color: Theme.accentDark; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        text: I18n.tr("Open in Compass")
                        color: Theme.accentDark
                        font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                Text {
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    text: "Tab"
                    color: Theme.inkMuted
                    font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold }
                }
                MouseArea {
                    id: more
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: {
                        const text = ShellState.shelfQuery;
                        ShellState.shelfStop();
                        ShellState.openCompassWith(text);
                    }
                }
            }
        }
    }
}
