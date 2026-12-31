pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

// The speaker or headphones that sound goes to, and its volume.
Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    // A left-out AirPlay 2 speaker (see hidden below) is not ready either: the
    // volume and mute controls leave it alone, as it never plays
    readonly property bool ready: sink !== null && sink.audio !== null && !hidden
    // PipeWire only shows the volume of an AirPlay speaker once it has played, and says
    // 100% before that. It plays at the volume session/lychee-airplay remembers for it
    readonly property bool known: ready && !(sink.name.startsWith("raop_sink.") && sink.audio.volumes.length === 0)
    readonly property real volume: known ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : false
    // PipeWire's stand-in when there is nothing to play on: a Pi 5 only has
    // sound over HDMI, so without a monitor (only VNC) there is no speaker
    readonly property bool none: !sink || sink.name === "auto_null" || hidden
    readonly property string deviceName: none ? I18n.tr("No speakers") : (sink.description || sink.nickname || sink.name)

    // The microphone that is listened to, for the key that turns it off (MediaKeys.qml)
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool microphone: source !== null && source.audio !== null
    readonly property bool micMuted: microphone ? source.audio.muted : false
    function toggleMicMute() { if (microphone) source.audio.muted = !source.audio.muted; }

    // Every speaker is tracked: Pipewire only fills in volume and mute for tracked
    // objects, and a node's properties (where the AirPlay mark below lives) only
    // too. A node in both lists is fine; a tracker counts the objects it binds.
    PwObjectTracker { objects: [root.sink, root.source].concat(root.sinks) }

    function setVolume(v) {
        if (!known) return;
        sink.audio.volume = Math.max(0, Math.min(1, v));
        if (sink.audio.muted && v > 0) sink.audio.muted = false;
    }
    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted; }

    // Everything sound can go to (speakers, HDMI, headphones, Bluetooth, AirPlay)
    readonly property var sinks: Pipewire.nodes.values
        .filter(n => n.isSink && !n.isStream && n.audio && n.name !== "auto_null")

    // Macs, Apple TVs and HomePods only take AirPlay 2, with a pairing PipeWire
    // cannot do: session/lychee-airplay marks them lychee.airplay = "2", and they
    // are left out of the list, as in Music (docs/airplay.md). PipeWire may give
    // the mark as a number rather than a string.
    function airplay2(n) { return !!n && String((n.properties || {})["lychee.airplay"] || "") === "2"; }

    // The speakers that can play, by name. Choosing one makes it the default;
    // WirePlumber remembers it.
    readonly property var outputs: sinks
        .filter(n => !airplay2(n))
        .sort((a, b) => nameOf(a).localeCompare(nameOf(b)))
    function nameOf(n) { return n.description || n.nickname || n.name; }
    function choose(n) { Pipewire.preferredDefaultAudioSink = n; }

    // One of the left-out speakers is the one that plays: chosen before this list
    // hid them, or remembered by WirePlumber. It never plays, so it counts as no
    // speaker, and the choice goes back to PipeWire, which picks one that can play.
    readonly property bool hidden: airplay2(sink)
    onHiddenChanged: if (hidden) Pipewire.preferredDefaultAudioSink = null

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
    // The programs that play (Music, a browser). Kept from the start: Quickshell only begins to look for them when
    // someone asks, so the first question would find none.
    readonly property var players: Mpris.players.values

    // Sound is for who is at the screen. Once someone else has logged in (not yet at the login screen), players
    // pause and WirePlumber, which connects programs to speakers and microphones, stops here: that frees the
    // speaker for the other one, whose WirePlumber waits for it (session/lychee-sound-wait).
    // Nothing is kept of it: back at the screen, or at the next login, WirePlumber simply starts.
    readonly property bool shared: Seat.canSwitch && !Quickshell.env("LYCHEE_TEST")
    onSharedChanged: if (shared) connector.go()
    Connections {
        target: Seat
        function onMineChanged() {
            if (!Seat.mine) for (const p of players) if (p.isPlaying && p.canPause) p.pause();
            if (root.shared) connector.go();
        }
    }
    Process {
        id: connector
        function go() { running = false; command = ["systemctl", "--user", Seat.mine ? "start" : "stop", "wireplumber.service"]; running = true; }
    }
    Process {
        running: root.airplay && Seat.mine
        // session/lychee-airplay runs PipeWire with pipewire-airplay.conf, plus the
        // passwords some speakers ask for (Music keeps those)
        command: ["python3", Theme.lycheeDir + "/session/lychee-airplay"]
    }
}
