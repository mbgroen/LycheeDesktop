import QtQuick
import "../../common/qml"

// What this Pi is.
SettingsPage {
    Repeater {
        model: about.rows
        delegate: Setting {
            required property var modelData
            title: modelData.label
            Text {
                text: modelData.value
                horizontalAlignment: Text.AlignRight
                font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.muted
            }
        }
    }
}
