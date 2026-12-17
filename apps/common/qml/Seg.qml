import QtQuick

// A row of choices where exactly one is picked (a segmented control).
Rectangle {
    id: root

    property var options: []      // [{ value, label }]
    property string value: ""
    signal picked(string value)

    implicitHeight: 38
    radius: 12
    color: theme.field

    Row {
        id: row
        anchors.fill: parent
        anchors.margins: 3

        Repeater {
            model: root.options
            delegate: Rectangle {
                required property var modelData
                readonly property bool chosen: modelData.value === root.value
                width: row.width / root.options.length
                height: row.height
                radius: 9
                color: chosen ? theme.card : (area.containsMouse ? theme.subtle : "transparent")
                border.color: chosen ? theme.line : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.centerIn: parent
                    text: modelData.label
                    font.family: "Inter"
                    font.pixelSize: Math.round(13 * theme.textScale)
                    font.weight: chosen ? Font.DemiBold : Font.Normal
                    color: chosen ? theme.dark : theme.muted
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (!parent.chosen) root.picked(modelData.value)
                }
            }
        }
    }
}
