import QtQuick
import "../../common/qml"

// When the screen turns off and locks, what the power button does, and sleep and the lid.
SettingsPage {
    // ---- turning off and locking (the shell applies it: shell/LockScreen.qml) ----
    Text {
        topPadding: 6
        bottomPadding: 2
        text: qsTr("Turning off and locking")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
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
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Setting {
        title: qsTr("When you press the power button")
        hint: qsTr("Holding it down for a few seconds always switches the computer off.")
        Choice {
            width: 240
            value: lock.values.powerButton === "sleep" && !sleep.can ? "ask" : lock.values.powerButton
            options: [{ value: "ask", label: qsTr("Ask what to do") }, { value: "shutdown", label: qsTr("Shut down") }].concat(sleep.can ? [{ value: "sleep", label: qsTr("Sleep") }] : [], [
                      { value: "lock", label: qsTr("Lock the screen") }, { value: "off", label: qsTr("Turn the screen off") },
                      { value: "nothing", label: qsTr("Do nothing") }])
            onPicked: v => lock.set("powerButton", v)
        }
    }

    // ---- sleep and the lid (shell/Sleep.qml), for a computer that can sleep or has a lid ----
    Column {
        id: sleep
        readonly property bool can: computer.has.sleep && !computer.has.stick
        readonly property bool lid: computer.has.lid && !computer.has.stick
        visible: can || lid
        width: parent.width
        spacing: parent.spacing

        Text {
            topPadding: 18
            bottomPadding: 2
            text: sleep.can && sleep.lid ? qsTr("Sleep and the lid") : sleep.can ? qsTr("Sleep") : qsTr("Lid")
            font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
        }
        Setting {
            visible: sleep.can
            title: qsTr("Sleep after")
            hint: qsTr("When you have not used the computer for this long, and no music or film plays. It locks first, and your apps stay open. Not reachable from other computers while it sleeps.")
            Choice {
                width: 240
                value: String(lock.values.sleep)
                options: [{ value: "0", label: qsTr("Never") },
                          { value: "15", label: qsTr("%1 minutes").arg(15) }, { value: "30", label: qsTr("%1 minutes").arg(30) },
                          { value: "60", label: qsTr("1 hour") }, { value: "120", label: qsTr("2 hours") }]
                onPicked: v => lock.set("sleep", parseInt(v))
            }
        }
        Setting {
            visible: sleep.lid
            title: qsTr("When you close the lid")
            hint: lock.values.lid === "nothing" ? qsTr("The computer stays on and does not lock. Do not put it in a bag like this.")
                                                : qsTr("After opening it, your password unlocks the screen.")
            Choice {
                width: 240
                value: lock.values.lid === "sleep" && !sleep.can ? "lock" : lock.values.lid
                options: (sleep.can ? [{ value: "sleep", label: qsTr("Sleep") }] : []).concat([
                          { value: "lock", label: qsTr("Lock and screen off") }, { value: "nothing", label: qsTr("Do nothing") }])
                onPicked: v => lock.set("lid", v)
            }
        }
        Setting {
            visible: sleep.lid
            title: qsTr("With another screen connected")
            hint: qsTr("Going on moves every window to the other screen when you close the lid.")
            Choice {
                width: 240
                value: lock.values.lidExternal
                options: [{ value: "screen", label: qsTr("Go on with the other screen") }, { value: "same", label: qsTr("The same as without it") }]
                onPicked: v => lock.set("lidExternal", v)
            }
        }
    }
}
