pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// The choices on the right: the camera, what belongs to photo, video or timelapse, and what
// this camera lets you set. They wait while something is being recorded, except the picture.
Item {
    id: root

    property string page: ""
    property bool locked: false
    readonly property string cameraIcon: "M4 8h3l2-3h6l2 3h3a1 1 0 0 1 1 1v9a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V9a1 1 0 0 1 1-1zM12 10a3.5 3.5 0 1 0 0 7a3.5 3.5 0 1 0 0-7"
    readonly property string knobs: studio.controls.map(c => c.key).join(" ")
    readonly property var names: ({
        brightness: qsTr("Brightness"), contrast: qsTr("Contrast"), saturation: qsTr("Colour"), sharpness: qsTr("Sharpness"),
        zoom: qsTr("Zoom"), autofocus: qsTr("Focus by itself"), focus: qsTr("Focus")
    })

    function time(s) { return s < 60 ? s + " s" : s < 3600 ? s / 60 + " min" : s / 3600 + " h"; }
    function about(s) { return s < 120 ? s + " s" : s < 7200 ? Math.round(s / 60) + " min" : Math.round(s / 3600) + " h"; }

    component Heading: Text {
        width: parent ? parent.width : 0
        topPadding: 18; bottomPadding: 2
        wrapMode: Text.WordWrap
        font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: theme.muted
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }

    Flickable {
        id: choices
        objectName: "choices"
        anchors { fill: parent; topMargin: 6 }
        contentHeight: list.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Basic.ScrollBar.vertical: ScrollLine { flick: choices }

        Column {
            id: list
            width: parent.width - 4
            x: 2

            Heading { topPadding: 4; text: qsTr("Camera"); width: parent.width - 40 }
            Column {
                width: parent.width
                enabled: !root.locked
                opacity: enabled ? 1 : 0.5
                Setting {
                    title: qsTr("Which one")
                    visible: studio.cameras.length > 0
                    Choice { objectName: "camera"; width: list.width; options: studio.cameras; value: studio.camera; onPicked: v => studio.chooseCamera(v) }
                }
                Setting {
                    title: qsTr("Size of the picture")
                    visible: studio.sizes.length > 0
                    Choice { objectName: "size"; width: list.width; options: studio.sizes; value: studio.size; onPicked: v => studio.chooseSize(v) }
                }
            }
            Setting {
                title: qsTr("As in a mirror")
                hint: qsTr("Only here in the window. What you save is the right way round.")
                Switch { objectName: "mirror"; on: studio.mirror; onClicked: studio.toggleMirror() }
            }

            Column {
                width: parent.width
                enabled: !root.locked
                opacity: enabled ? 1 : 0.5
                Setting {
                    visible: studio.mode === "photo"
                    title: qsTr("Self-timer")
                    Seg {
                        objectName: "countdown"
                        width: list.width
                        options: [{ value: "0", label: qsTr("Off") }, { value: "3", label: "3 s" }, { value: "10", label: "10 s" }]
                        value: String(studio.countdown)
                        onPicked: v => studio.chooseCountdown(Number(v))
                    }
                }
                Setting {
                    visible: studio.mode === "video"
                    title: qsTr("Microphone")
                    Choice {
                        objectName: "microphone"
                        width: list.width
                        options: [...studio.microphones, { value: "none", label: qsTr("No sound") }]
                        value: studio.microphone
                        onPicked: v => studio.chooseMicrophone(v)
                    }
                }
                Setting {
                    visible: studio.mode === "timelapse"
                    title: qsTr("A photo every")
                    Choice {
                        objectName: "every"
                        width: list.width
                        options: studio.everyOptions.map(s => ({ value: String(s), label: root.time(s) }))
                        value: String(studio.every)
                        onPicked: v => studio.chooseEvery(Number(v))
                    }
                }
                Setting {
                    visible: studio.mode === "timelapse"
                    title: qsTr("Stop after")
                    hint: studio.lasts ? qsTr("The video becomes about %1 long.").arg(root.about(studio.filmSeconds(studio.every, studio.lasts)))
                                       : qsTr("An hour becomes about %1 of video.").arg(root.about(studio.filmSeconds(studio.every, 3600)))
                    Choice {
                        objectName: "lasts"
                        width: list.width
                        options: studio.lastsOptions.map(s => ({ value: String(s), label: s ? root.time(s) : qsTr("When I stop it") }))
                        value: String(studio.lasts)
                        onPicked: v => studio.chooseLasts(Number(v))
                    }
                }
            }

            Heading { visible: studio.controls.length > 0; text: qsTr("Picture") }
            Repeater {
                // By name: the sliders stay when a value changes, so you can keep dragging
                model: root.knobs === "" ? [] : root.knobs.split(" ")
                delegate: Setting {
                    id: one
                    required property string modelData
                    readonly property var c: studio.controls.find(x => x.key === modelData) ?? ({ kind: "slider", value: 0, low: 0, high: 1, step: 1, active: false })
                    title: root.names[modelData]
                    visible: c.active || c.kind === "switch"
                    Item {
                        width: one.c.kind === "switch" ? 48 : list.width
                        height: 28
                        Switch {
                            objectName: "control-" + one.modelData
                            visible: one.c.kind === "switch"
                            on: one.c.value !== 0
                            name: one.title
                            onClicked: studio.setControl(one.modelData, on ? 0 : 1)
                        }
                        Slider {
                            objectName: "control-" + one.modelData
                            visible: one.c.kind !== "switch"
                            width: parent.width
                            name: one.title
                            value: (one.c.value - one.c.low) / (one.c.high - one.c.low)
                            onMoved: v => studio.setControl(one.modelData, one.c.low + Math.round(v * (one.c.high - one.c.low) / one.c.step) * one.c.step)
                        }
                    }
                }
            }
            Item {
                visible: studio.controls.length > 0
                width: parent.width; height: reset.height + 26
                SmallBtn { id: reset; objectName: "reset"; y: 14; label: qsTr("Back to normal"); onClicked: studio.resetControls() }
            }
        }
    }

    // On top of the first heading
    HelpButton { anchors { right: parent.right; top: parent.top; topMargin: 4 } page: root.page }
}
