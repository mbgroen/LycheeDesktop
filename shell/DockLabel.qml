import QtQuick

// The name above a button of the Dock, under the mouse.
Rectangle {
    id: root
    required property Item above
    property bool shown: false
    property alias text: label.text

    visible: shown
    anchors { horizontalCenter: above.horizontalCenter; bottom: above.top; bottomMargin: 8 }
    width: label.implicitWidth + 16; height: 24; radius: Theme.radiusSmall
    color: Theme.glassHover              // glass, like the top bar (see Theme.labelInk)
    border.color: Theme.glassBorder
    Text {
        id: label
        anchors.centerIn: parent
        color: Theme.labelInk
        font { family: Theme.font; pixelSize: Theme.textHint; weight: Font.Medium }
    }
}
