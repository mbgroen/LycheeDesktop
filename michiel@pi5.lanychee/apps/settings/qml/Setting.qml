import QtQuick

// One setting: a title and a short explanation on the left, the control on the right.
Item {
    id: root

    property string title: ""
    property string hint: ""
    readonly property string settingTitle: title   // the name of the control for the screen reader (A11y.js)
    default property alias control: slot.data

    width: parent ? parent.width : 400
    implicitHeight: Math.max(texts.implicitHeight, slot.childrenRect.height) + 26

    Column {
        id: texts
        anchors.left: parent.left
        anchors.right: slot.left
        anchors.rightMargin: 20
        anchors.verticalCenter: parent.verticalCenter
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
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: theme.line }
}
