import QtQuick

// One setting: a title and a short explanation on the left, the control on the right.
Item {
    id: root

    property string title: ""
    property string hint: ""
    readonly property string settingTitle: title   // the name of the control for the screen reader (A11y.js)
    default property alias control: slot.data

    width: parent ? parent.width : 400
    // A wide control (large text, a long language) goes under the texts instead of squeezing them
    readonly property bool stacked: slot.childrenRect.width > 0
                                    && width - slot.childrenRect.width - 20 < 200 * theme.textScale
    implicitHeight: stacked ? texts.implicitHeight + slot.childrenRect.height + 36
                            : Math.max(texts.implicitHeight, slot.childrenRect.height) + 26

    Column {
        id: texts
        width: root.stacked ? root.width : root.width - slot.width - 20
        y: root.stacked ? 13 : Math.round((root.height - height) / 2)
        spacing: 3
        Accessible.role: Accessible.StaticText
        Accessible.name: root.title + (root.hint ? ". " + root.hint : "")
        Text {
            text: root.title
            width: parent.width
            wrapMode: Text.WordWrap
            font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink
        }
        Text {
            visible: root.hint !== ""
            text: root.hint
            width: parent.width
            wrapMode: Text.WordWrap
            font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
        }
    }
    Item {
        id: slot
        x: root.stacked ? 0 : root.width - width
        y: root.stacked ? texts.y + texts.height + 10 : Math.round((root.height - height) / 2)
        width: childrenRect.width
        height: childrenRect.height
    }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: theme.line }
}
