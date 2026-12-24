import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland

// The keys for brightness, sound, media and flight mode, and the picture that shows for a
// moment what they did. labwc sends them here (session/labwc/rc.xml):
//   qs -p <folder> ipc call keys volumeUp
Scope {
    id: root

    // What the picture shows: an icon, a title, and a bar (0 to 1) or a second line
    property string icon: ""
    property string title: ""
    property string detail: ""
    property real level: -1          // -1: no bar
    property bool shown: false

    function show(icon, title, level, detail) {
        root.icon = icon;
        root.title = title;
        root.level = level;
        root.detail = detail;
        root.shown = true;
        hide.restart();
    }
    Timer { id: hide; interval: 1600; onTriggered: root.shown = false }

    IpcHandler {
        target: "keys"
        function brightnessUp(): void { root.brightness(1); }
        function brightnessDown(): void { root.brightness(-1); }
        function volumeUp(): void { root.volume(0.05); }
        function volumeDown(): void { root.volume(-0.05); }
        function mute(): void { Audio.toggleMute(); root.showSound(); }
        function micMute(): void {
            Audio.toggleMicMute();
            root.show(!Audio.microphone || Audio.micMuted ? Icons.micOff : Icons.mic,
                !Audio.microphone ? I18n.tr("No microphone") : Audio.micMuted ? I18n.tr("Microphone off") : I18n.tr("Microphone on"), -1, "");
        }
        function playPause(): void { root.media("playPause"); }
        function stop(): void { root.media("stop"); }
        function next(): void { root.media("next"); }
        function previous(): void { root.media("previous"); }
        function flight(): void { flightLater.restart(); }
        // For tests: what the picture says
        function status(): string { return root.shown ? root.title + " | " + root.detail + " | " + (root.level < 0 ? "" : Math.round(root.level * 100)) : ""; }
    }

    // ---------- brightness ----------
    function brightness(direction) {
        if (!Brightness.available) return;       // nothing to dim, so nothing to tell
        // Smaller steps when it is dark, where each one shows more
        const step = Brightness.value < 0.1 || (direction < 0 && Brightness.value <= 0.1) ? 0.02 : 0.05;
        Brightness.set(Math.round((Brightness.value + direction * step) * 100) / 100);
        show(Brightness.value < 0.4 ? Icons.sunDim : Icons.sun, I18n.tr("Brightness"), Brightness.value, "");
    }

    // ---------- sound ----------
    function volume(by) {
        // To whole steps of 5, whatever it was
        Audio.setVolume(Math.round((Audio.volume + by) * 20) / 20);
        showSound();
    }
    function showSound() {
        if (!Audio.ready || Audio.none) { show(Icons.volumeOff, I18n.tr("No speakers"), -1, ""); return; }
        const off = Audio.muted || Audio.volume === 0;
        show(off ? Icons.volumeOff : Audio.volume < 0.5 ? Icons.volume : Icons.volumeHigh,
             Audio.muted ? I18n.tr("Sound off") : I18n.tr("Sound"), Audio.muted ? 0 : Audio.volume, "");
    }

    // ---------- media ----------
    // Music and other players (the browser, VLC) tell the desktop what they play (MPRIS).
    // The one that plays gets the key; else the one that was used last.
    property var lastPlayer: null
    function player() {
        const all = Mpris.players.values.filter(p => p.canControl);
        const found = all.find(p => p.isPlaying) ?? (all.includes(lastPlayer) ? lastPlayer : all[0]);
        lastPlayer = found ?? null;
        return found ?? null;
    }
    property string pressed: ""
    function media(what) {
        const p = player();
        if (!p) { show(Icons.music, I18n.tr("Nothing to play"), -1, ""); return; }
        if (what === "playPause") { if (p.canTogglePlaying) p.togglePlaying(); }
        else if (what === "stop") p.stop();
        else if (what === "next") { if (p.canGoNext) p.next(); }
        else if (what === "previous") { if (p.canGoPrevious) p.previous(); }
        pressed = what;
        mediaLater.restart();
    }
    // A moment later, when the player has said what it plays now
    Timer {
        id: mediaLater
        interval: 300
        onTriggered: {
            const p = root.lastPlayer;
            if (!p) return;
            const what = root.pressed;
            root.show(what === "next" ? Icons.skipNext : what === "previous" ? Icons.skipPrevious
                        : what === "stop" ? Icons.stopped : p.isPlaying ? Icons.playing : Icons.paused,
                      p.trackTitle || p.identity, -1, p.trackArtist || "");
        }
    }

    // ---------- flight mode ----------
    // Most laptops: the kernel itself switches the radios off at this key, before it gets
    // here. So wait a moment, and only switch when nothing changed.
    property real radioChanged: 0
    // For tests: a folder that stands for /sys/class/rfkill; then no radio is ever switched
    readonly property string pretend: Quickshell.env("LYCHEE_RFKILL_DIR") || ""
    Process {
        running: true
        command: ["sh", "-c", "exec stdbuf -oL rfkill event 2>/dev/null || exec stdbuf -oL /usr/sbin/rfkill event"]
        stdout: SplitParser { onRead: line => { if (/ op 2 /.test(line)) root.radioChanged = Date.now(); } }
    }
    Timer { id: flightLater; interval: 600; onTriggered: if (!radios.running) radios.running = true }
    Process {
        id: radios
        // "1" for each radio that is off, "0" for each that is on
        command: ["sh", "-c", 'for r in "$1"/*; do [ -r "$r/soft" ] || continue; ' +
                              'if [ "$(cat "$r/soft")$(cat "$r/hard")" = 00 ]; then echo 0; else echo 1; fi; done', "sh", root.pretend || "/sys/class/rfkill"]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = text.trim().split("\n").filter(l => l !== "");
                if (all.length === 0) return;       // no radios: no flight mode
                let on = all.every(l => l === "1");
                if (Date.now() - root.radioChanged > 2000) {
                    on = !on;
                    if (root.pretend === "") {
                        if (!Wifi.none) Wifi.setEnabled(!on);
                        if (Bluetooth.available) Bluetooth.setEnabled(!on);
                    }
                }
                root.show(on ? Icons.plane : Icons.wifi, on ? I18n.tr("Flight mode on") : I18n.tr("Flight mode off"), -1, "");
            }
        }
    }

    // ---------- the picture ----------
    PanelWindow {
        id: window
        screen: ShellState.mainScreen
        visible: root.shown || card.opacity > 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "lychee-keys"
        exclusionMode: ExclusionMode.Ignore
        anchors.bottom: true
        margins.bottom: 108              // above the Dock
        implicitWidth: card.width + 48   // room for the shadow
        implicitHeight: card.height + 48
        mask: Region {}                  // clicks go through it
        color: "transparent"

        Shadow { target: card }
        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.round(300 * Math.max(1, Theme.textScale))
            height: Math.round(68 * Math.max(1, Theme.textScale))
            radius: 22
            color: Theme.panel
            border.color: Theme.glassBorder
            opacity: root.shown ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 140 } }

            Accessible.role: Accessible.Notification
            Accessible.name: root.title + (root.level < 0 ? " " + root.detail : " " + Math.round(root.level * 100) + "%")

            Rectangle {
                id: tile
                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                width: 44; height: 44; radius: 14
                color: Theme.accentSoft
                Icon { anchors.centerIn: parent; path: root.icon; size: 22; color: Theme.accentDark }
            }
            Column {
                anchors { left: tile.right; leftMargin: 12; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                spacing: root.level < 0 ? 2 : 8
                Text {
                    width: parent.width
                    text: root.title
                    elide: Text.ElideRight
                    font.family: "Inter"; font.pixelSize: Math.round(14 * Theme.textScale); font.weight: Font.DemiBold
                    color: Theme.ink
                }
                Text {
                    visible: root.level < 0 && root.detail !== ""
                    width: parent.width
                    text: root.detail
                    elide: Text.ElideRight
                    font.family: "Inter"; font.pixelSize: Math.round(12 * Theme.textScale)
                    color: Theme.inkMuted
                }
                Row {
                    visible: root.level >= 0
                    width: parent.width
                    spacing: 10
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - percent.width - 10
                        height: 8; radius: 4
                        color: Theme.track
                        Rectangle {
                            visible: root.level > 0
                            width: Math.max(height, parent.width * Math.min(1, root.level))
                            height: parent.height; radius: 4
                            color: Theme.accent
                        }
                    }
                    Text {
                        id: percent
                        width: Math.round(38 * Theme.textScale)
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(root.level * 100) + "%"
                        font.family: "Inter"; font.pixelSize: Math.round(12 * Theme.textScale)
                        color: Theme.inkMuted
                    }
                }
            }
        }
    }
}
