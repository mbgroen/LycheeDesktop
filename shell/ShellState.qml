pragma Singleton

import QtQuick
import Quickshell

// State that several parts of the shell share.
Singleton {
    property bool compassOpen: false
    property bool quickOpen: false     // the quick panel at the top right
    property bool calendarOpen: false  // the calendar under the clock
    property bool calendarZonesOpen: false  // the list of time zones in it
    property bool wifiListOpen: false  // the list of Wi-Fi networks in the quick panel
    property bool remoteOpen: false    // "Remote access" in the quick panel
    property bool bluetoothOpen: false // the list of Bluetooth devices in the quick panel
    property string barHint: ""
    property string compassQuery: ""   // text Compass starts with (from the shelf)
    property string shelfQuery: ""     // what is typed in the search field of the shelf
    property int shelfCurrent: 0       // the chosen result in the list above the shelf
    readonly property var shelfResults: shelfQuery.trim() === "" ? [] : Search.search(shelfQuery)
    property real shelfWidth: 0
    property real shelfHeight: 0        // show an icon's explanation without the mouse (for tests)

    signal shelfStop()
    signal lockRequested()             // lock the screen (LockScreen.qml)
    signal shelfType(string text)      // for tests: put text in the search field                 // empty the search field of the shelf
    function openCompassWith(text) { compassQuery = text; quickOpen = false; calendarOpen = false; compassOpen = true; }
    function toggleCompass() { quickOpen = false; calendarOpen = false; compassOpen = !compassOpen; }
    function toggleQuick() { compassOpen = false; calendarOpen = false; quickOpen = !quickOpen; }
    function toggleCalendar() { compassOpen = false; quickOpen = false; calendarOpen = !calendarOpen; }
}
