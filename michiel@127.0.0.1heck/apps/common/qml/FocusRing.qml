import QtQuick

// The line around a control you reached with the Tab key.
Rectangle {
    property Item control: parent
    anchors.fill: control
    anchors.margins: -3
    radius: (control && control.radius !== undefined ? control.radius : control ? control.height / 2 : 0) + 3
    visible: control && control.activeFocus
    color: "transparent"
    border.width: 2
    border.color: theme.dark
}
