// For the part "volume" of tools/music-test.sh: tells what the bar and the quick panel think of the volume
import QtQuick
import Quickshell

ShellRoot {
    Timer {
        interval: 300; running: true; repeat: true
        property string told
        onTriggered: {
            const now = `known=${Audio.known} volume=${Audio.volume.toFixed(2)}`;
            if (Audio.ready && now !== told) { told = now; console.log("SHELL", now); }
            if (!Audio.known) Audio.setVolume(0.95);      // must do nothing
        }
    }
}
