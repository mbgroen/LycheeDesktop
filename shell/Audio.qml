pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// The speaker or headphones that sound goes to, and its volume.
Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink !== null && sink.audio !== null
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : false
    // PipeWire's stand-in when there is nothing to play on: a Pi 5 only has
    // sound over HDMI, so without a monitor (only VNC) there is no speaker
    readonly property bool none: !sink || sink.name === "auto_null"
    readonly property string deviceName: none ? I18n.tr("No speakers") : (sink.description || sink.nickname || sink.name)

    // Pipewire only fills in volume and mute for objects that are tracked.
    PwObjectTracker { objects: [root.sink] }

    function setVolume(v) {
        if (!ready) return;
        sink.audio.volume = Math.max(0, Math.min(1, v));
        if (sink.audio.muted && v > 0) sink.audio.muted = false;
    }
    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted; }

    // Everything sound can go to (speakers, HDMI, headphones, Bluetooth, AirPlay),
    // by name. Choosing one makes it the default; WirePlumber remembers it.
    readonly property var outputs: Pipewire.nodes.values
        .filter(n => n.isSink && !n.isStream && n.audio && n.name !== "auto_null")
        .sort((a, b) => nameOf(a).localeCompare(nameOf(b)))
    function nameOf(n) { return n.description || n.nickname || n.name; }
    function choose(n) { Pipewire.preferredDefaultAudioSink = n; }

    // AirPlay speakers: ~/.config/lychee/airplay says "on". Then a second, small
    // PipeWire runs session/pipewire-airplay.conf (through session/lychee-airplay),
    // which finds AirPlay speakers on
    // the network and adds them as outputs; it stops with the switch or the session.
    property bool airplay: false
    FileView {
        id: airplayFile
        path: Quickshell.env("HOME") + "/.config/lychee/airplay"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.airplay = text().trim() === "on"
        onLoadFailed: root.airplay = false
    }
    function setAirplay(on) {
        airplay = on;
        airplayFile.setText((on ? "on" : "off") + "\n");
    }
    Process {
        running: root.airplay
        // session/lychee-airplay runs PipeWire with pipewire-airplay.conf, plus the
        // passwords some speakers ask for (Music keeps those)
        command: ["python3", Theme.lycheeDir + "/session/lychee-airplay"]
    }
}
