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

    implicitWidth: content.implicitWidth + 28
    implicitHeight: 34
    radius: height / 2
    color: primary ? (area.containsMouse ? theme.deep : theme.accent)
         : dark ? (area.containsMouse ? "#3A3F5A" : "#2C3048")
         : (area.containsMouse ? theme.soft : theme.field)
    Behavior on color { ColorAnimation { duration: 120 } }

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
            font.pixelSize: Math.round(13 * theme.textScale)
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
