import QtQuick
import "../../common/qml"

// Language, keyboard and time zone. (The Wi-Fi country is on the page Wi-Fi and network.)
SettingsPage {
    Setting {
        title: qsTr("Language")
        hint: qsTr("For menus, dates and numbers, for the whole computer.")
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
        title: qsTr("Clock")
        hint: qsTr("Your language writes the time as %1.").arg(formats.localeHour12 ? "2:30 PM" : "14:30")
        Seg {
            width: Math.max(330, implicitWidth)
            options: [{ value: "auto", label: qsTr("Automatic") }, { value: "24", label: qsTr("24-hour") },
                      { value: "12", label: qsTr("12-hour") }]
            value: formats.values.clock
            onPicked: v => formats.set("clock", v)
        }
    }
    Setting {
        title: qsTr("First day of the week")
        hint: qsTr("Automatic follows your language: %1.").arg(formats.localeFirstDay)
        Choice {
            options: [{ value: "auto", label: qsTr("Automatic") }, { value: "monday", label: qsTr("Monday") },
                      { value: "saturday", label: qsTr("Saturday") }, { value: "sunday", label: qsTr("Sunday") }]
            value: formats.values.weekStart
            onPicked: v => formats.set("weekStart", v)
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
