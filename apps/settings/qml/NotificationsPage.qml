import QtQuick
import "../../common/qml"

// Do not disturb, notifications on the lock screen, and which apps may notify.
SettingsPage {
    Setting {
        title: qsTr("Do not disturb")
        hint: qsTr("No pop-ups and no alert sound. Notifications are kept in the quick panel.")
        Switch { on: notifications.doNotDisturb; onClicked: notifications.setDoNotDisturb(!on) }
    }
    Setting {
        title: qsTr("Show on the lock screen")
        hint: qsTr("The app and title of new notifications. Anyone who sees the screen can read them.")
        Switch { on: notifications.onLockScreen; onClicked: notifications.setOnLockScreen(!on) }
    }
    Text {
        topPadding: 18
        bottomPadding: 2
        text: qsTr("Apps")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Text {
        visible: notifications.apps.length === 0
        width: parent.width
        wrapMode: Text.WordWrap
        topPadding: 8
        text: qsTr("Apps appear here after their first notification.")
        font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
    }
    Repeater {
        model: notifications.apps
        Setting {
            required property var modelData
            title: modelData.name
            Switch { on: modelData.allowed; onClicked: notifications.setAllowed(modelData.name, !on) }
        }
    }
}
