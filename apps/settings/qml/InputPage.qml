import QtQuick
import "../../common/qml"

// Mouse, touchpad and keyboard. Changes work at once (labwc reads them again).
SettingsPage {
    readonly property var v: input.values
    Component.onCompleted: computer.refresh()
    function val(key, fallback) { return v[key] !== undefined ? v[key] : fallback; }

    Text {
        topPadding: 6; bottomPadding: 2
        text: computer.has.touchpad ? qsTr("Mouse and touchpad") : qsTr("Mouse")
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
            width: 280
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
        visible: computer.has.touchpad
        title: qsTr("Tap to click")
        hint: qsTr("On a touchpad, a light tap counts as a click.")
        Switch { on: val("tap", true); onClicked: input.set("tap", !on) }
    }
    Setting {
        title: qsTr("Pointer size")
        hint: qsTr("Fully used after logging out and in again.")
        Seg {
            width: 280
            value: String(val("cursorSize", 24))
            options: [{ value: "24", label: qsTr("Normal") }, { value: "32", label: qsTr("Large") }, { value: "48", label: qsTr("Larger") }]
            onPicked: x => input.set("cursorSize", parseInt(x))
        }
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
            width: 280
            value: String(val("repeatDelay", 600))
            options: [{ value: "300", label: qsTr("Short") }, { value: "600", label: qsTr("Normal") }, { value: "900", label: qsTr("Long") }]
            onPicked: x => input.set("repeatDelay", parseInt(x))
        }
    }
    Setting {
        title: qsTr("Repeat speed")
        hint: qsTr("How fast a held key repeats.")
        Seg {
            width: 280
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
