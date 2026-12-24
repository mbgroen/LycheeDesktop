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
    property bool wifiListOpen: false  // the list of Wi-Fi networks in the quick panel
    property bool remoteOpen: false    // "Remote access" in the quick panel
    property bool bluetoothOpen: false // the list of Bluetooth devices in the quick panel
    property bool soundOpen: false     // the list of speakers in the quick panel
    property string barHint: ""
    property string compassQuery: ""   // text Compass starts with (from the shelf)
    property string shelfQuery: ""     // what is typed in the search field of the shelf
    property int shelfCurrent: 0       // the chosen result in the list above the shelf
    readonly property var shelfResults: shelfQuery.trim() === "" ? [] : Search.search(shelfQuery)
    property real shelfWidth: 0
    property real shelfHeight: 0        // show an icon's explanation without the mouse (for tests)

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

    signal shelfStop()
    signal lockRequested()             // lock the screen (LockScreen.qml)
    signal sleepRequested()            // lock and sleep (Sleep.qml)
    signal shelfType(string text)      // for tests: put text in the search field                 // empty the search field of the shelf
    function openPower() { compassOpen = false; quickOpen = false; calendarOpen = false; powerOpen = true; }
    function openCompassWith(text) { compassQuery = text; quickOpen = false; calendarOpen = false; compassOpen = true; }
    function toggleCompass() { quickOpen = false; calendarOpen = false; compassOpen = !compassOpen; }
    function toggleQuick() { compassOpen = false; calendarOpen = false; quickOpen = !quickOpen; }
    function toggleCalendar() { compassOpen = false; quickOpen = false; calendarOpen = !calendarOpen; }
}
