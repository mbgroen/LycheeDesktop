import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// A round button with only an icon; its name shows when the mouse rests on it.
Rectangle {
    id: root

    property string label: ""
    property string icon: ""
    property bool on: false             // chosen, or a heart that is filled
    signal clicked()

    width: theme.heightControl
    height: theme.heightControl
    radius: height / 2
    color: on ? theme.soft : area.containsMouse ? theme.hover : "transparent"
    opacity: enabled ? 1 : 0.4
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.onPressAction: root.clicked()
    Keys.onSpacePressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    FocusRing {}
    Icon { anchors.centerIn: parent; path: root.icon; size: 20; color: root.on ? theme.dark : theme.ink }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
    Basic.ToolTip {
        visible: area.containsMouse && !area.pressed
        delay: 600
        y: root.height + 6
        contentItem: Text { text: root.label; font.family: "Inter"; font.pixelSize: theme.textSmall; color: "white" }
        background: Rectangle { radius: theme.radiusSmall; color: theme.toast }
    }
}
