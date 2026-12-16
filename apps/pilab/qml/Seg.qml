import QtQuick

// A row of choices where exactly one is picked (a segmented control).
Rectangle {
    id: root

    property var options: []      // [{ value, label }]
    property string value: ""
    signal picked(string value)

    implicitHeight: 38
    radius: 12
    color: "#EEF0F4"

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
                color: chosen ? "white" : (area.containsMouse ? "#F6F7FA" : "transparent")
                border.color: chosen ? "#E2E4EB" : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.centerIn: parent
                    text: modelData.label
                    font.family: "Inter"
                    font.pixelSize: 13
                    font.weight: chosen ? Font.DemiBold : Font.Normal
                    color: chosen ? theme.dark : "#5B6072"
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
