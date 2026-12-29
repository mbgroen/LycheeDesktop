import QtQuick
import "../../common/qml"

// Seeing, listening and typing: help for who needs the desktop another way.
SettingsPage {
    component Heading: Text {
        topPadding: 18
        bottomPadding: 2
        font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
    }
    function keysOf(id) { return (shortcuts.shortcuts.find(s => s.id === id) || { keys: "" }).keys.split(" · ")[0]; }

    Heading { topPadding: 6; text: qsTr("Seeing") }
    Setting {
        title: qsTr("High contrast")
        hint: qsTr("Black on white, or white on black in dark mode, with clear lines around everything.")
        Switch { on: accessibility.values.highContrast; onClicked: accessibility.set("highContrast", !on) }
    }
    Setting {
        title: qsTr("Text size")
        hint: qsTr("For the desktop, window titles and apps. To make everything larger, buttons too, change the size in Screens.")
        Choice {
            width: 240
            value: look.textSize
            options: [{ value: "0.9", label: qsTr("Small") }, { value: "1", label: qsTr("Normal") }, { value: "1.15", label: qsTr("Large") },
                      { value: "1.3", label: qsTr("Extra large") }, { value: "1.5", label: qsTr("Largest") }]
            onPicked: v => look.setTextSize(v)
        }
    }
    Setting {
        title: qsTr("Pointer size")
        hint: qsTr("Fully used after logging out and in again.")
        Choice {
            width: 240
            value: String(input.values.cursorSize || 24)
            options: [{ value: "24", label: qsTr("Normal") }, { value: "32", label: qsTr("Large") }, { value: "48", label: qsTr("Larger") }]
            onPicked: v => input.set("cursorSize", parseInt(v))
        }
    }
    Setting {
        title: qsTr("Magnifier")
        hint: qsTr("Hold Super and scroll to zoom in and out. With the keyboard: larger with %1, smaller with %2.").arg(keysOf("zoom-in")).arg(keysOf("zoom-out"))
        Choice {
            width: 240
            value: accessibility.magnifier
            options: [{ value: "lens", label: qsTr("A lens at the pointer") }, { value: "screen", label: qsTr("The whole screen") }]
            onPicked: v => accessibility.setMagnifier(v)
        }
    }

    Setting {
        title: qsTr("Less motion")
        hint: qsTr("Panels, switches and colours change at once, without moving or fading.")
        Switch { on: accessibility.values.lessMotion; onClicked: accessibility.set("lessMotion", !on) }
    }

    Heading { text: qsTr("Listening") }
    Setting {
        title: qsTr("Screen reader")
        hint: accessibility.busy === "screenReader" ? qsTr("Installing it first. This takes a few minutes…")
              : qsTr("Orca reads aloud what you reach with the Tab and arrow keys. On or off with %1. Its own keyboard commands do not work in every app.").arg(keysOf("screen-reader"))
        Switch { on: accessibility.values.screenReader; opacity: accessibility.busy ? 0.5 : 1; onClicked: accessibility.set("screenReader", !on) }
    }

    Heading { text: qsTr("Typing") }
    Setting {
        title: qsTr("On-screen keyboard")
        hint: accessibility.busy === "keyboard" ? qsTr("Installing it first. This takes a few minutes…")
              : qsTr("At the bottom of the screen; the button in the top bar hides it for a moment. On or off with %1. The lock screen and the login screen have one of their own.").arg(keysOf("screen-keyboard"))
        Switch { on: accessibility.values.keyboard; opacity: accessibility.busy ? 0.5 : 1; onClicked: accessibility.set("keyboard", !on) }
    }
    Setting {
        visible: computer.has.touchscreen
        title: qsTr("Always with a touch screen")
        hint: accessibility.busy === "keyboardTouch" ? qsTr("Installing it first. This takes a few minutes…")
              : qsTr("The on-screen keyboard comes by itself while a touch screen is connected.")
        Switch { on: accessibility.values.keyboardTouch; opacity: accessibility.busy ? 0.5 : 1; onClicked: accessibility.set("keyboardTouch", !on) }
    }
    Setting {
        title: qsTr("Sticky keys")
        hint: qsTr("Press Shift, Ctrl or Alt and then the other key, instead of both at once. Press it twice to keep it down, and once more to let go.")
        Switch { on: accessibility.values.stickyKeys; onClicked: accessibility.set("stickyKeys", !on) }
    }
    Setting {
        title: qsTr("Slow keys")
        hint: qsTr("A key only counts when you hold it down this long. For everybody on this computer, also when logging in.")
        Choice {
            width: 240
            busy: accessibility.busy === "slowKeys"
            value: accessibility.slowKeys
            options: [{ value: "0", label: qsTr("Off") }, { value: "250", label: qsTr("A quarter of a second") },
                      { value: "500", label: qsTr("Half a second") }, { value: "1000", label: qsTr("One second") }]
            onPicked: v => accessibility.setSlowKeys(v)
        }
    }
}
