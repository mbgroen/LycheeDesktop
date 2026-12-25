import QtQuick
import "../../common/qml"

// Mouse, touchpad and keyboard. Changes work at once (labwc reads them again).
SettingsPage {
    readonly property var v: input.values
    Component.onCompleted: computer.refresh()
    function val(key, fallback) { return v[key] !== undefined ? v[key] : fallback; }

    Text {
        topPadding: 6; bottomPadding: 2
        text: qsTr("Mouse")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Setting {
        title: qsTr("Pointer speed")
        Row {
            spacing: 10
            Text { text: qsTr("Slow"); font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted; anchors.verticalCenter: parent.verticalCenter }
            Slider {
                width: 200
                value: (val("pointerSpeed", 0) + 1) / 2
                onMoved: x => input.set("pointerSpeed", Math.round((x * 2 - 1) * 20) / 20)
            }
            Text { text: qsTr("Fast"); font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    Setting {
        title: qsTr("Double-click speed")
        hint: qsTr("How quickly two clicks must follow each other.")
        Seg {
            width: Math.max(280, implicitWidth)
            value: String(val("doubleClickTime", 500))
            options: [{ value: "700", label: qsTr("Slow") }, { value: "500", label: qsTr("Normal") }, { value: "350", label: qsTr("Fast") }]
            onPicked: x => input.set("doubleClickTime", parseInt(x))
        }
    }
    Setting {
        title: qsTr("Natural scrolling")
        hint: qsTr("The page moves the way your fingers move, like on a phone.")
        Switch { on: val("naturalScroll", false); onClicked: input.set("naturalScroll", !on) }
    }
    Setting {
        title: qsTr("Left-handed")
        hint: qsTr("Swaps the left and right mouse buttons.")
        Switch { on: val("leftHanded", false); onClicked: input.set("leftHanded", !on) }
    }
    Setting {
        title: qsTr("Pointer size")
        hint: qsTr("Fully used after logging out and in again.")
        Seg {
            width: Math.max(280, implicitWidth)
            value: String(val("cursorSize", 24))
            options: [{ value: "24", label: qsTr("Normal") }, { value: "32", label: qsTr("Large") }, { value: "48", label: qsTr("Larger") }]
            onPicked: x => input.set("cursorSize", parseInt(x))
        }
    }

    Item { width: 1; height: 18; visible: computer.has.touchpad }
    Text {
        visible: computer.has.touchpad
        topPadding: 6; bottomPadding: 2
        text: qsTr("Touchpad")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Setting {
        visible: computer.has.touchpad
        title: qsTr("Touchpad speed")
        Row {
            spacing: 10
            Text { text: qsTr("Slow"); font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted; anchors.verticalCenter: parent.verticalCenter }
            Slider {
                width: 200
                value: (val("touchpadSpeed", 0) + 1) / 2
                onMoved: x => input.set("touchpadSpeed", Math.round((x * 2 - 1) * 20) / 20)
            }
            Text { text: qsTr("Fast"); font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    Setting {
        visible: computer.has.touchpad
        title: qsTr("Tap to click")
        hint: qsTr("A light tap counts as a click, a tap with two fingers as a right-click.")
        Switch { on: val("tap", true); onClicked: input.set("tap", !on) }
    }
    Setting {
        visible: computer.has.touchpad && val("tap", true)
        title: qsTr("Tap and drag")
        hint: qsTr("Tap, then tap again and keep your finger down to drag.")
        Switch { on: val("tapAndDrag", true); onClicked: input.set("tapAndDrag", !on) }
    }
    Setting {
        visible: computer.has.touchpad
        title: qsTr("Right-click")
        hint: qsTr("How you right-click by pressing the touchpad down.")
        Seg {
            width: Math.max(280, implicitWidth)
            value: val("clickMethod", "clickfinger")
            options: [{ value: "clickfinger", label: qsTr("Two fingers") }, { value: "buttonAreas", label: qsTr("Bottom right") }]
            onPicked: x => input.set("clickMethod", x)
        }
    }
    Setting {
        visible: computer.has.touchpad
        title: qsTr("Natural touchpad scrolling")
        hint: qsTr("Scroll with two fingers; the page moves the way they move.")
        Switch { on: val("touchpadNaturalScroll", false); onClicked: input.set("touchpadNaturalScroll", !on) }
    }
    Setting {
        visible: computer.has.touchpad
        title: qsTr("Scrolling speed")
        Seg {
            width: Math.max(280, implicitWidth)
            value: String(val("scrollSpeed", 1))
            options: [{ value: "0.5", label: qsTr("Slow") }, { value: "1", label: qsTr("Normal") }, { value: "2", label: qsTr("Fast") }]
            onPicked: x => input.set("scrollSpeed", parseFloat(x))
        }
    }
    Setting {
        visible: computer.has.touchpad
        title: qsTr("Ignore while typing")
        hint: qsTr("A hand that touches the touchpad while you type does nothing.")
        Switch { on: val("typingPause", true); onClicked: input.set("typingPause", !on) }
    }
    Setting {
        visible: computer.has.touchpad
        title: qsTr("Off while a mouse is plugged in")
        Switch { on: val("offWithMouse", false); onClicked: input.set("offWithMouse", !on) }
    }

    Item { width: 1; height: 18 }
    Text {
        topPadding: 6; bottomPadding: 2
        text: qsTr("Keyboard")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Setting {
        title: qsTr("Repeat delay")
        hint: qsTr("How long you hold a key before it repeats.")
        Seg {
            width: Math.max(280, implicitWidth)
            value: String(val("repeatDelay", 600))
            options: [{ value: "300", label: qsTr("Short") }, { value: "600", label: qsTr("Normal") }, { value: "900", label: qsTr("Long") }]
            onPicked: x => input.set("repeatDelay", parseInt(x))
        }
    }
    Setting {
        title: qsTr("Repeat speed")
        hint: qsTr("How fast a held key repeats.")
        Seg {
            width: Math.max(280, implicitWidth)
            value: String(val("repeatRate", 25))
            options: [{ value: "15", label: qsTr("Slow") }, { value: "25", label: qsTr("Normal") }, { value: "40", label: qsTr("Fast") }]
            onPicked: x => input.set("repeatRate", parseInt(x))
        }
    }
    Setting {
        title: qsTr("Keyboard layout")
        hint: qsTr("Under Language and region.")
        Btn { label: qsTr("Open"); onClicked: win.page = "region" }
    }
}
