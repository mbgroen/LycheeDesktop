import QtQuick

// A button with a text, the same as in the apps (apps/common/qml/Btn.qml).
// `primary` fills it with the theme colour, `quiet` leaves it white or grey, `small` is for in a list.
Rectangle {
    id: root

    property string label: ""
    property bool primary: false
    property bool quiet: false
    property bool small: false
    signal clicked()

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.onPressAction: root.clicked()
    Keys.onSpacePressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    FocusRing {}

    implicitWidth: Math.max(text.implicitWidth + (small ? 24 : 32), small ? 64 : 80)
    implicitHeight: Math.max(small ? Theme.heightCompact : Theme.heightControl, text.implicitHeight + 10)
    radius: height / 2
    scale: area.pressed && Theme.fast > 0 ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
    color: primary ? (area.containsMouse ? Theme.accentDeep : Theme.accent)
         : quiet ? (area.containsMouse ? Theme.hover : Theme.card)
         : area.containsMouse ? Qt.tint(Theme.accentSoft, Qt.alpha(Theme.accent, 0.1)) : Theme.accentSoft
    border.width: quiet && Theme.contrast ? 1 : 0
    border.color: Theme.line
    Behavior on color { ColorAnimation { duration: Theme.fast } }

    Text {
        id: text
        anchors.centerIn: parent
        text: root.label
        color: root.primary ? "white" : root.quiet ? Theme.ink : Theme.accentDark
        font { family: Theme.font; pixelSize: root.small ? Theme.textHint : Theme.textBody; weight: Font.DemiBold }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
