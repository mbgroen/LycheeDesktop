import QtQuick
import Quickshell
import Quickshell.Wayland

// The window of the power button: shut down, restart, sleep, lock or cancel.
// Pressing the button again shuts down (LockScreen.qml).
PanelWindow {
    id: root

    visible: ShellState.powerOpen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "lychee-power"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "#66000000"

    function close() { ShellState.powerOpen = false; }

    MouseArea { anchors.fill: parent; onClicked: root.close() }
    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.close()
    }

    Shadow { target: dialog }
    Rectangle {
        id: dialog
        anchors.centerIn: parent
        width: row.implicitWidth + 40
        height: content.implicitHeight + 40
        radius: Theme.radiusPanel
        color: Theme.panel
        border.color: Theme.glassBorder
        MouseArea { anchors.fill: parent }   // a click on the window itself does not close it

        Column {
        id: content
        anchors.centerIn: parent
        spacing: 14
        WarnBox {      // someone else is still logged in
            visible: Seat.stillHere !== ""
            width: row.implicitWidth
            title: Seat.stillHere
            text: Seat.whatCloses
            readonly property bool say: root.visible && visible && Accessibility.screenReader
            onSayChanged: if (say) Speech.say(title + " " + text)
        }
        WarnBox {      // software is being installed
            visible: Software.busy !== ""
            width: row.implicitWidth
            title: Software.busy
            text: Software.meaning
            readonly property bool say: root.visible && visible && Accessibility.screenReader
            onSayChanged: if (say) Speech.say(title + " " + text)
        }
        Row {
            id: row
            spacing: 10
            Repeater {
                model: [
                    { label: I18n.tr("Shut down"), icon: Icons.power, run: () => Software.leave("poweroff") },
                    { label: I18n.tr("Restart"), icon: Icons.restart, run: () => Software.leave("reboot") },
                    { label: I18n.tr("Lock"), icon: "M7 11V8a5 5 0 0 1 10 0v3M6 11h12v9H6z", run: () => ShellState.lockRequested() },
                    { label: I18n.tr("Cancel"), icon: Icons.close, run: () => {} }
                ]
                Rectangle {
                    required property var modelData
                    width: Math.round(112 * Theme.textScale)
                    height: Math.round(96 * Theme.textScale)
                    radius: Theme.radiusCard
                    function press() { root.close(); modelData.run(); }
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.label
                    Accessible.onPressAction: press()
                    Keys.onSpacePressed: press()
                    Keys.onReturnPressed: press()
                    FocusRing {}
                    color: area.containsMouse ? Theme.accentSoft : Theme.subtle
                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 8
                        spacing: 10
                        Icon { anchors.verticalCenter: undefined; anchors.horizontalCenter: parent.horizontalCenter; path: modelData.icon; size: 26; color: Theme.accentDark }
                        Text {
                            width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                            text: modelData.label
                            color: Theme.ink
                            font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.DemiBold }
                        }
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: parent.press()
                    }
                }
            }
        }
        }
    }
}
