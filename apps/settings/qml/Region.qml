import QtQuick

// Language, keyboard and time zone. (The Wi-Fi country is on the Network page.)
SettingsPage {
    Setting {
        title: qsTr("Language")
        hint: qsTr("For menus, dates and numbers, for the whole Pi.")
        Choice {
            options: system.choices("languages")
            value: system.state.language
            busy: system.busy === "language"
            onPicked: v => system.setLanguage(v)
        }
    }
    Setting {
        title: qsTr("Keyboard")
        Choice {
            options: system.choices("keyboards")
            value: system.state.keyboard
            busy: system.busy === "keyboard"
            onPicked: v => system.setKeyboard(v)
        }
    }
    Setting {
        title: qsTr("Time zone")
        hint: qsTr("Date and time themselves are set in the calendar under the clock.")
        Choice {
            options: system.choices("zones")
            value: system.state.timezone
            busy: system.busy === "timezone"
            onPicked: v => system.setTimezone(v)
        }
    }
}
