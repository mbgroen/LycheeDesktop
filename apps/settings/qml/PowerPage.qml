import QtQuick
import "../../common/qml"

// When the screen turns off and locks, and what the power button does.
SettingsPage {
    Component.onCompleted: if (computer.has.bootloader) boot.refresh()
    // ---- turning off and locking (the shell applies it: shell/LockScreen.qml) ----
    Text {
        topPadding: 6
        bottomPadding: 2
        text: qsTr("Turning off and locking")
        font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
    }
    Setting {
        title: qsTr("Turn the screen off after")
        hint: qsTr("When you have not used the mouse or keyboard for this long.")
        Choice {
            width: 240
            value: String(lock.values.blank)
            options: [{ value: "0", label: qsTr("Never") },
                      { value: "5", label: qsTr("%1 minutes").arg(5) }, { value: "10", label: qsTr("%1 minutes").arg(10) },
                      { value: "15", label: qsTr("%1 minutes").arg(15) }, { value: "30", label: qsTr("%1 minutes").arg(30) },
                      { value: "60", label: qsTr("1 hour") }]
            onPicked: v => lock.set("blank", parseInt(v))
        }
    }
    Setting {
        title: qsTr("Lock")
        hint: lock.values.lock === 0 && lock.values.blank === 0
              ? qsTr("The screen never turns off, so it does not lock by itself either.")
              : qsTr("After that, your password unlocks the screen. Lock at once with Super+L.")
        Choice {
            width: 240
            value: String(lock.values.lock)
            options: [{ value: "-1", label: qsTr("Never") },
                      { value: "0", label: qsTr("When the screen turns off") },
                      { value: "5", label: qsTr("After %1 minutes").arg(5) }, { value: "15", label: qsTr("After %1 minutes").arg(15) },
                      { value: "30", label: qsTr("After %1 minutes").arg(30) }, { value: "60", label: qsTr("After 1 hour") }]
            onPicked: v => lock.set("lock", parseInt(v))
        }
    }
    Setting {
        visible: lock.values.lock === 0 && lock.values.blank !== 0
        title: qsTr("Ask for the password")
        hint: qsTr("After the screen has turned off. Within this time, moving the mouse brings you straight back.")
        Choice {
            width: 240
            value: String(lock.values.grace)
            options: [{ value: "0", label: qsTr("At once") }, { value: "30", label: qsTr("After 30 seconds") },
                      { value: "60", label: qsTr("After 1 minute") }, { value: "300", label: qsTr("After %1 minutes").arg(5) }]
            onPicked: v => lock.set("grace", parseInt(v))
        }
    }

    Text {
        topPadding: 18
        bottomPadding: 2
        text: qsTr("Power button")
        font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
    }
    Setting {
        title: qsTr("When you press the power button")
        hint: qsTr("Holding it down for a few seconds always switches the computer off.")
        Choice {
            width: 240
            value: lock.values.powerButton
            options: [{ value: "ask", label: qsTr("Ask what to do") }, { value: "shutdown", label: qsTr("Shut down") },
                      { value: "lock", label: qsTr("Lock the screen") }, { value: "off", label: qsTr("Turn the screen off") },
                      { value: "nothing", label: qsTr("Do nothing") }]
            onPicked: v => lock.set("powerButton", v)
        }
    }

    Text {
        visible: fullOff.visible
        topPadding: 18
        bottomPadding: 2
        text: qsTr("Switched off")
        font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
    }
    Setting {
        id: fullOff
        visible: computer.has.bootloader
        title: qsTr("Completely off after shutting down")
        hint: boot.busy === "halt" ? qsTr("Writing this to the bootloader… This takes a few seconds.")
              : qsTr("The computer then uses almost no power. Leave this off with an add-on board that needs power all the time, or with a power button on the GPIO pins.")
        Switch {
            on: boot.firmware.fullOff === true
            opacity: boot.busy !== "" || boot.firmware.loading ? 0.5 : 1
            onClicked: if (boot.busy === "" && !boot.firmware.loading) boot.setFullOff(!on)
        }
    }
}
