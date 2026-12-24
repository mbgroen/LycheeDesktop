import QtQuick
import QtQuick.Controls.Basic

// A text field in the style of Settings
TextField {
    width: 220; height: 36
    font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale)
    color: theme.ink
    placeholderTextColor: theme.faint
    background: Rectangle { radius: 11; color: theme.field; border.color: parent.activeFocus ? theme.accent : "transparent" }
}
