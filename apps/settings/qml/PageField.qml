import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// A text field in the style of Settings
TextField {
    EditMenu {}
    width: 220; height: theme.heightControl
    font.family: "Inter"; font.pixelSize: theme.textBody
    color: theme.ink
    placeholderTextColor: theme.faint
    background: Rectangle { radius: theme.radiusControl; color: theme.field; border.color: parent.activeFocus ? theme.accent : "transparent" }
}
