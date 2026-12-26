pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// State that several parts of the shell share.
Singleton {
    property bool compassOpen: false
    property bool quickOpen: false     // the quick panel at the top right
    property bool calendarOpen: false  // the calendar under the clock
    property bool powerOpen: false     // the window of the power button
    property bool calendarZonesOpen: false  // the list of time zones in it
    property string quickPage: ""      // the page in the quick panel, one step deeper: wifi, bluetooth, sound, computer, remote or power
    property string barHint: ""        // show an icon's explanation without the mouse (for tests)
    property string compassQuery: ""   // text Compass starts with (for tests)
    property real shelfWidth: 0        // the Dock
    property real shelfHeight: 0

    // The main screen (Settings → Screens): the top bar, the shelf and the panels go
    // there, and to screens that show the same place (mirrored). The screen at the top
    // left when none is chosen or the chosen one is not connected.
    property string mainName: ""
    FileView {
        path: Quickshell.env("HOME") + "/.config/lychee/main-screen"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: mainName = text().trim()
        onLoadFailed: mainName = ""
    }
    readonly property var mainScreen: Quickshell.screens.find(s => s.name === mainName)
        ?? Quickshell.screens.slice().sort((a, b) => a.x - b.x || a.y - b.y)[0]
    function showsBars(screen) {
        const m = mainScreen;
        // One of another size shows the bars of the main screen itself, so not a second time
        return !m || screen === m || (screen.x === m.x && screen.y === m.y
            && Math.abs(screen.width - m.width) < 6 && Math.abs(screen.height - m.height) < 6);
    }

    signal lockRequested()             // lock the screen (LockScreen.qml)
    signal sleepRequested()            // lock and sleep (Sleep.qml)
    function openPower() { compassOpen = false; quickOpen = false; calendarOpen = false; powerOpen = true; }
    function openCompassWith(text) { compassQuery = text; quickOpen = false; calendarOpen = false; compassOpen = true; }
    function toggleCompass() { quickOpen = false; calendarOpen = false; compassOpen = !compassOpen; }
    function toggleQuick() { compassOpen = false; calendarOpen = false; quickOpen = !quickOpen; }
    function toggleCalendar() { compassOpen = false; quickOpen = false; calendarOpen = !calendarOpen; }
}
