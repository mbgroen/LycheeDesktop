pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// The speaker or headphones that sound goes to, and its volume.
Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink !== null && sink.audio !== null
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : false
    readonly property string deviceName: sink ? (sink.description || sink.nickname || sink.name) : I18n.tr("No sound device")

    // Pipewire only fills in volume and mute for objects that are tracked.
    PwObjectTracker { objects: [root.sink] }

    function setVolume(v) {
        if (!ready) return;
        sink.audio.volume = Math.max(0, Math.min(1, v));
        if (sink.audio.muted && v > 0) sink.audio.muted = false;
    }
    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted; }
}
