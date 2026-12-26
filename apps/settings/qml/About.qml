import QtQuick
import "../../common/qml"

// What this computer is, and the way to its updates.
SettingsPage {
    Repeater {
        model: about.rows
        delegate: Setting {
            id: fact
            required property var modelData
            title: modelData.label
            Text {
                text: modelData.value
                // under its name when it is long, and then over more lines
                width: Math.min(implicitWidth, fact.width)
                wrapMode: Text.Wrap
                horizontalAlignment: fact.stacked ? Text.AlignLeft : Text.AlignRight
                font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
            }
        }
    }
    Setting {
        title: qsTr("Updates")
        hint: qsTr("Market shows what can be updated, for the system and the apps.")
        Btn { objectName: "updates"; label: qsTr("Open Market"); onClicked: defaults.openUpdates() }
    }
}
