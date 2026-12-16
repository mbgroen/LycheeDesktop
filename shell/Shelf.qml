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
    // The search field takes the keyboard when you click it
    WlrLayershell.keyboardFocus: letGo ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
    property bool letGo: false
    Timer { id: regain; interval: 150; onTriggered: root.letGo = false }

    Component.onCompleted: { ShellState.shelfWidth = Qt.binding(() => shelf.width); ShellState.shelfHeight = Qt.binding(() => shelf.height); }

    // Empty the field and give the keyboard back to the windows
    function stop() {
        input.text = "";
        ShellState.shelfQuery = "";
        letGo = true;
        regain.restart();
    }
    function start(item) {
        if (!item) return;
        stop();
        item.run();
    }
    function typeForTest(text) { input.text = text; }   // see the "shelf" IPC in shell.qml
    function toCompass() {
        const text = input.text;
        stop();
        ShellState.openCompassWith(text);
    }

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

            // Search field: type to search right here (the results appear above
            // the shelf), or open Compass with the button on the right.
            Rectangle {
                id: field
                width: 220; height: 50; radius: 15
                anchors.verticalCenter: parent.verticalCenter
                color: Qt.rgba(1, 1, 1, input.activeFocus ? 1 : 0.85)
                border.color: input.activeFocus ? Theme.accent : (fieldMouse.containsMouse ? Theme.accent : "transparent")
                border.width: input.activeFocus ? 2 : 1.5

                MouseArea {
                    id: fieldMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.IBeamCursor
                    onClicked: input.forceActiveFocus()
                }
                // The magnifying glass opens Compass too
                Rectangle {
                    id: glass
                    x: 7; anchors.verticalCenter: parent.verticalCenter
                    width: 32; height: 32; radius: 10
                    color: glassMouse.containsMouse ? Theme.accentSoft : "transparent"
                    Icon {
                        anchors.centerIn: parent
                        path: Icons.search; size: 18
                        color: glassMouse.containsMouse || input.activeFocus ? Theme.accent : Theme.inkMuted
                    }
                    MouseArea {
                        id: glassMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toCompass()
                    }
                }
                TextInput {
                    id: input
                    anchors { left: glass.right; leftMargin: 4; right: toCompass.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    font { family: Theme.font; pixelSize: 14; weight: Font.Medium }
                    color: Theme.ink
                    selectionColor: Theme.accentSoft
                    selectedTextColor: Theme.ink
                    clip: true
                    onTextChanged: { ShellState.shelfQuery = text; ShellState.shelfCurrent = 0; }
                    onActiveFocusChanged: if (!activeFocus) forget.restart()
                    Connections {   // after a result was started from the list above the shelf
                        target: ShellState
                        function onShelfStop() { root.stop(); }
                        function onShelfType(text) { root.typeForTest(text); }
                    }
                    Text {
                        visible: input.text === ""
                        text: I18n.tr("Search or start…")
                        color: Theme.inkMuted
                        font: input.font
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Keys.onPressed: event => {
                        const n = Math.min(ShellState.shelfResults.length, 6);
                        if (event.key === Qt.Key_Escape) { root.stop(); event.accepted = true; }
                        else if (event.key === Qt.Key_Down) { if (n) ShellState.shelfCurrent = (ShellState.shelfCurrent + 1) % n; event.accepted = true; }
                        else if (event.key === Qt.Key_Up) { if (n) ShellState.shelfCurrent = (ShellState.shelfCurrent - 1 + n) % n; event.accepted = true; }
                        else if (event.key === Qt.Key_Tab) { root.toCompass(); event.accepted = true; }
                        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            if (input.text.trim() === "") root.toCompass();
                            else root.start(ShellState.shelfResults[ShellState.shelfCurrent]);
                            event.accepted = true;
                        }
                    }
                }
                // Opens Compass, with what you typed
                Rectangle {
                    id: toCompass
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    width: 32; height: 32; radius: 10
                    color: compassMouse.containsMouse ? Theme.accentSoft : "transparent"
                    Icon { anchors.centerIn: parent; path: Icons.compass; size: 18; color: compassMouse.containsMouse ? Theme.accentDark : Theme.inkMuted }
                    MouseArea {
                        id: compassMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toCompass()
                    }
                }
                Timer { id: forget; interval: 250; onTriggered: if (!input.activeFocus) root.stop() }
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
