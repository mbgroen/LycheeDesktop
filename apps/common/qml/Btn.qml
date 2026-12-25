import QtQuick

// A rounded button with an optional icon. `primary` fills it with the accent colour.
Rectangle {
    id: root

    property string label: ""
    property string icon: ""
    property bool primary: false
    property bool dark: false          // for use on a dark background
    signal clicked()

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.onPressAction: root.clicked()
    Keys.onSpacePressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
    FocusRing {}

    implicitWidth: content.implicitWidth + 32
    implicitHeight: theme.heightControl
    radius: height / 2
    scale: area.pressed && theme.fast > 0 ? 0.97 : 1       // it gives way a little under the finger
    Behavior on scale { NumberAnimation { duration: theme.fast; easing.type: Easing.OutCubic } }
    color: primary ? (area.containsMouse ? theme.deep : theme.accent)
         : dark ? (area.containsMouse ? "#3A3F5A" : "#2C3048")
         : (area.containsMouse ? Qt.tint(theme.soft, Qt.alpha(theme.accent, 0.1)) : theme.soft)
    Behavior on color { ColorAnimation { duration: theme.fast } }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 7
        Icon {
            visible: root.icon !== ""
            path: root.icon
            size: 16
            anchors.verticalCenter: parent.verticalCenter
            color: label.color
        }
        Text {
            id: label
            text: root.label
            font.family: "Inter"
            font.pixelSize: theme.textBody
            font.weight: Font.DemiBold
            color: root.primary || root.dark ? "white" : theme.dark
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
