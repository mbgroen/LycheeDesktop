import QtQuick
import QtQuick.Controls.Basic

// The scroll bar beside a page or list: always there while not everything fits, so you see
// where you are and that there is more. Drag it or click beside it. It lies in the margin
// to the right of what scrolls, never over the controls:
//   import QtQuick.Controls.Basic as Basic     (named, or its Switch hides ours)
//   Basic.ScrollBar.vertical: ScrollLine { flick: page }
ScrollBar {
    id: bar
    required property Flickable flick
    property int gap: 6                 // between the page and the bar
    readonly property bool needed: flick.contentHeight > flick.height + 1
    parent: flick.parent
    x: flick.x + flick.width + gap
    y: flick.y
    height: flick.height
    width: 10
    padding: 0
    visible: needed && flick.visible
    policy: needed ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
    minimumSize: 0.1
    background: null
    contentItem: Item {
        Rectangle {
            anchors { top: parent.top; bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
            width: bar.hovered || bar.pressed ? 8 : 6
            radius: width / 2
            color: bar.hovered || bar.pressed ? theme.dark : theme.muted
            opacity: bar.hovered || bar.pressed || theme.highContrast ? 1 : 0.55
        }
    }
}
