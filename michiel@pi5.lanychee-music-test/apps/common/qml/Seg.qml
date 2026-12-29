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

    // Every choice is as wide as the widest text needs, also where it is the chosen, bold one
    readonly property real widest: {
        bold.font.pixelSize;   // measure again when the text size changes
        return Math.ceil(Math.max(0, ...options.map(o => bold.advanceWidth(o.label))));
    }
    implicitWidth: options.length * (widest + 20) + 6
    FontMetrics {
        id: bold
        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold
    }
    implicitHeight: theme.heightControl
    radius: theme.radiusControl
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
                radius: theme.radiusSmall
                color: chosen ? theme.card : (area.containsMouse ? theme.subtle : "transparent")
                border.color: chosen ? theme.line : "transparent"
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.label
                Accessible.checkable: true
                Accessible.checked: chosen
                Accessible.onPressAction: if (!chosen) root.picked(modelData.value)
                Behavior on color { ColorAnimation { duration: theme.fast } }

                Text {
                    anchors.centerIn: parent
                    // Where there is no room for the whole control: smaller, never into the next choice
                    width: parent.width - 6
                    horizontalAlignment: Text.AlignHCenter
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 11
                    elide: Text.ElideRight
                    text: modelData.label
                    font.family: "Inter"
                    font.pixelSize: theme.textBody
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
