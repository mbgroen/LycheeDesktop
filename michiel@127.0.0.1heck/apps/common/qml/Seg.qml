import QtQuick
import "A11y.js" as A11y

// A row of choices where exactly one is picked (a segmented control).
Rectangle {
    id: root

    property var options: []      // [{ value, label }]
    property string value: ""
    signal picked(string value)

    property string name: ""     // for the screen reader; else the title of the setting
    readonly property int index: options.findIndex(o => o.value === value)
    function step(by) {
        const next = options[index + by];
        if (!next) return;
        picked(next.value);
        Accessible.announce(next.label);
    }
    // One stop for the Tab key; the arrow keys choose
    activeFocusOnTab: true
    Accessible.role: Accessible.ComboBox
    Accessible.name: A11y.nameFor(root, root.name) + (index >= 0 ? ": " + options[index].label : "")
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    FocusRing {}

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
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.label
                Accessible.checkable: true
                Accessible.checked: chosen
                Accessible.onPressAction: if (!chosen) root.picked(modelData.value)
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
