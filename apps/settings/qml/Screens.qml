import QtQuick
import "../../common/qml"

// Resolution, scale and rotation of each screen, and when the screen
// turns off and locks.
SettingsPage {
    Component.onCompleted: screens.refresh()

    Repeater {
        model: screens.outputs
        delegate: Column {
            id: out
            required property var modelData
            width: parent.width
            spacing: 0

            Text {
                topPadding: 6
                bottomPadding: 2
                text: out.modelData.title
                font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
            }
            Text {
                visible: out.modelData.virtual
                width: parent.width
                wrapMode: Text.WordWrap
                text: qsTr("The Pi has no screen right now. This is the size of the desktop you see over VNC.")
                font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
            }
            Setting {
                title: qsTr("Resolution")
                Choice {
                    options: out.modelData.modes
                    value: out.modelData.mode
                    onPicked: v => screens.setMode(out.modelData.name, v)
                }
            }
            Setting {
                visible: !out.modelData.virtual
                title: qsTr("Size of text and buttons")
                hint: qsTr("Bigger is easier to read on a small or far-away screen.")
                Seg {
                    width: 280
                    value: String(out.modelData.scale)
                    options: [{ value: "1", label: "100 %" }, { value: "1.25", label: "125 %" },
                              { value: "1.5", label: "150 %" }, { value: "2", label: "200 %" }]
                    onPicked: v => screens.setScale(out.modelData.name, parseFloat(v))
                }
            }
            Setting {
                visible: !out.modelData.virtual
                title: qsTr("Rotation")
                Seg {
                    width: 280
                    value: out.modelData.transform
                    options: [{ value: "normal", label: "0°" }, { value: "90", label: "90°" },
                              { value: "180", label: "180°" }, { value: "270", label: "270°" }]
                    onPicked: v => screens.setTransform(out.modelData.name, v)
                }
            }
            Item { width: 1; height: 18 }
        }
    }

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
}
