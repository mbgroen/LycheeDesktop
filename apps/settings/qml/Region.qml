import QtQuick

// Language, keyboard, time zone and the country for Wi-Fi.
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
    Setting {
        title: qsTr("Wi-Fi country")
        hint: qsTr("Wi-Fi follows the rules of this country.")
        Choice {
            options: system.choices("countries")
            value: system.state.country
            busy: system.busy === "country"
            onPicked: v => system.setCountry(v)
        }
    }
}
