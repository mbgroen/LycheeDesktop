pragma Singleton

import QtQuick
import Quickshell

// Reading aloud what happens in the shell. Quickshell does not show its windows to
// screen readers (its list of windows on the accessibility bus is empty), so while
// the screen reader is on, the shell speaks itself, through the same speech
// service (speech-dispatcher). A new text interrupts the one before it.
// The caller checks that the screen reader is on; lock.qml uses this too.
Singleton {
    function say(text) {
        const plain = String(text).replace(/<[^>]*>/g, "").trim().slice(0, 500);
        if (plain !== "") Quickshell.execDetached(["spd-say", "-l", Qt.locale().name.split("_")[0], "--", plain]);
    }
}
