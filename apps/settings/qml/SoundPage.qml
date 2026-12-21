import QtQuick
import "../../common/qml"

// Sound: where it goes and comes from, how loud, per app, and the alert sound.
SettingsPage {
    id: page

    readonly property var s: sound.state
    readonly property var out: s.output
    readonly property var mic: s.input

    Component.onCompleted: sound.watch(true)
    Component.onDestruction: sound.watch(false)

    function options(list) { return list.map(d => ({ value: d.name, label: d.label })); }

    readonly property string speaker: "M4 9h4l5-4v14l-5-4H4zM16.5 8.5a5 5 0 0 1 0 7"
    readonly property string mutedSpeaker: "M4 9h4l5-4v14l-5-4H4zM16 9l5 6M21 9l-5 6"
    readonly property string microphone: "M12 3a3 3 0 0 0-3 3v5a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3zM6 11a6 6 0 0 0 12 0M12 17v4"
    readonly property string mutedMicrophone: microphone + "M4 4l16 16"

    component Level: Row {
        id: level
        property real value: 0
        property bool muted: false
        property string icon: ""
        property bool canMute: true
        signal moved(real value)
        signal muteClicked()
        spacing: 10
        Btn {
            visible: level.canMute
            icon: level.icon
            label: level.muted ? qsTr("Off") : ""
            anchors.verticalCenter: parent.verticalCenter
            onClicked: level.muteClicked()
        }
        Slider {
            width: 220
            anchors.verticalCenter: parent.verticalCenter
            value: level.muted ? 0 : level.value
            onMoved: v => level.moved(v)
        }
        Text {
            width: Math.round(40 * theme.textScale)
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: Math.round((level.muted ? 0 : level.value) * 100) + "%"
            font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.muted
        }
    }

    // ---- output --------------------------------------------------------------
    Setting {
        title: qsTr("Play sound on")
        hint: page.s.outputs.length === 0 ? qsTr("No speakers found. A Pi 5 has sound over HDMI, USB, Bluetooth and the network.") : ""
        Choice {
            visible: page.s.outputs.length > 0
            options: page.options(page.s.outputs)
            value: page.out.name || ""
            placeholder: qsTr("Choose speakers")
            onPicked: v => sound.chooseOutput(v)
        }
    }
    Setting {
        visible: !!page.out.name
        title: qsTr("Volume")
        Level {
            value: page.out.volume || 0
            muted: page.out.muted === true
            icon: muted ? page.mutedSpeaker : page.speaker
            onMoved: v => sound.setOutputVolume(v)
            onMuteClicked: sound.toggleMute("output")
        }
    }
    Setting {
        visible: page.out.stereo === true
        title: qsTr("Balance")
        hint: qsTr("Left or right louder.")
        Row {
            spacing: 10
            Text { text: qsTr("Left"); anchors.verticalCenter: parent.verticalCenter; font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted }
            Slider {
                width: 220
                anchors.verticalCenter: parent.verticalCenter
                value: ((page.out.balance || 0) + 1) / 2
                onMoved: v => sound.setBalance(v * 2 - 1)
            }
            Text { text: qsTr("Right"); anchors.verticalCenter: parent.verticalCenter; font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted }
        }
    }
    Setting {
        title: qsTr("AirPlay speakers")
        hint: qsTr("Play on speakers such as a receiver or AirPort Express.")
        Switch {
            on: page.s.airplay
            onClicked: sound.setAirplay(!on)
        }
    }

    // ---- input ---------------------------------------------------------------
    Setting {
        title: qsTr("Microphone")
        hint: page.s.inputs.length === 0 ? qsTr("No microphone found. Connect one over USB or Bluetooth.") : ""
        Choice {
            visible: page.s.inputs.length > 0
            options: page.options(page.s.inputs)
            value: page.mic.name || ""
            placeholder: qsTr("Choose a microphone")
            onPicked: v => sound.chooseInput(v)
        }
    }
    Setting {
        visible: !!page.mic.name
        title: qsTr("Input level")
        hint: qsTr("Say something: the bar below shows what the microphone hears.")
        Column {
            spacing: 8
            Level {
                value: page.mic.volume || 0
                muted: page.mic.muted === true
                icon: muted ? page.mutedMicrophone : page.microphone
                onMoved: v => sound.setInputVolume(v)
                onMuteClicked: sound.toggleMute("input")
            }
            Rectangle {
                width: 320; height: 6; radius: 3
                color: theme.track
                Rectangle {
                    width: parent.width * Math.min(1, Math.sqrt(sound.level))
                    height: parent.height; radius: 3
                    color: theme.accent
                    Behavior on width { NumberAnimation { duration: 80 } }
                }
            }
        }
    }

    // ---- per app -------------------------------------------------------------
    Setting {
        visible: page.s.apps.length === 0
        title: qsTr("Volume per app")
        hint: qsTr("Apps show up here while they play sound.")
    }
    Repeater {
        model: page.s.apps.length
        delegate: Setting {
            required property int index
            readonly property var app: page.s.apps[index] || ({})
            title: app.label || ""
            hint: app.detail || ""
            Level {
                canMute: false
                value: app.volume || 0
                muted: app.muted === true
                onMoved: v => sound.setAppVolume(app.index, v)
            }
        }
    }

    // ---- alert sound ---------------------------------------------------------
    Setting {
        title: qsTr("Alert sound")
        hint: qsTr("Plays when a notification arrives, not while Do not disturb is on.")
        Row {
            spacing: 8
            Btn {
                visible: page.s.alert !== "off"
                height: 36
                label: qsTr("Play")
                onClicked: sound.playAlert()
            }
            Choice {
                width: 200
                options: [{ value: "off", label: qsTr("No sound") },
                          { value: "message", label: qsTr("Message") },
                          { value: "message-new-instant", label: qsTr("Chime") },
                          { value: "bell", label: qsTr("Bell") },
                          { value: "complete", label: qsTr("Done") },
                          { value: "dialog-information", label: qsTr("Soft tone") }]
                value: page.s.alert
                onPicked: v => sound.setAlert(v)
            }
        }
    }
}
