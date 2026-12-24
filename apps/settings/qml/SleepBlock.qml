import QtQuick
import "../../common/qml"

// Sleep and the lid on the page Power and lock (the shell does it: shell/Sleep.qml);
// nothing on a computer that cannot sleep and has no lid.
Column {
    id: sleep
    readonly property bool can: computer.has.sleep && !computer.has.stick
    readonly property bool lid: computer.has.lid && !computer.has.stick
    visible: can || lid
    width: parent ? parent.width : 400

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
