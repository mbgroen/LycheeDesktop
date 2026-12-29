import QtQuick
import QtQuick.Controls.Basic as C

// Larger letters and high contrast before anyone is logged in, on the login screen and at the first start.
// `theme` is there the Look of apps/greeter/greeter.py, which keeps the choice.
Pill {
    id: root
    property bool iconOnly: false
    signal closed()                     // where the keyboard goes then

    icon: "M3 18l5-12 5 12M4.8 14h6.4M15 18l3-7 3 7M16 15.8h4"
    label: iconOnly ? "" : qsTr("Readability")
    name: qsTr("Readability")
    onClicked: popup.visible ? popup.close() : popup.open()

    C.Popup {
        id: popup
        y: -height - 10
        margins: 8
        width: Math.min(root.Window.width - 16, 340 * theme.textScale)
        padding: 16
        focus: true
        closePolicy: C.Popup.CloseOnEscape | C.Popup.CloseOnPressOutsideParent
        onOpened: size.forceActiveFocus()
        onClosed: root.closed()
        background: Rectangle { radius: theme.radiusCard; color: theme.card; border.color: theme.line }
        contentItem: Column {
            spacing: 10
            Text {
                text: qsTr("Text size")
                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
            }
            Seg {
                id: size
                name: qsTr("Text size")
                width: parent.width
                height: Math.max(theme.heightControl, theme.textBody + 20)
                options: [{ value: "1", label: qsTr("Normal") }, { value: "1.15", label: qsTr("Large") }, { value: "1.5", label: qsTr("Largest") }]
                value: theme.textChoice
                onPicked: v => theme.read(v, theme.highContrast)
            }
            Item {
                width: parent.width
                height: Math.max(40, words.implicitHeight + 8)
                Text {
                    id: words
                    anchors { left: parent.left; right: contrast.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    wrapMode: Text.WordWrap
                    text: qsTr("High contrast")
                    font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
                }
                Switch {
                    id: contrast
                    anchors { right: parent.right; rightMargin: 3; verticalCenter: parent.verticalCenter }
                    name: qsTr("High contrast")
                    on: theme.highContrast
                    onClicked: theme.read(theme.textChoice, !theme.highContrast)
                }
            }
        }
    }
}
