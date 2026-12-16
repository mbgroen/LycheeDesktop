pragma Singleton

import QtQuick
import Quickshell

// State that several parts of the shell share.
Singleton {
    property bool kompasOpen: false
    property bool quickOpen: false     // the quick panel at the top right
    property bool calendarOpen: false  // the calendar under the clock
    property bool calendarZonesOpen: false  // the list of time zones in it
    property bool wifiListOpen: false  // the list of Wi-Fi networks in the quick panel
    property bool remoteOpen: false    // "Op afstand" in the quick panel
    property string barHint: ""        // show an icon's explanation without the mouse (for tests)

    function toggleKompas() { quickOpen = false; calendarOpen = false; kompasOpen = !kompasOpen; }
    function toggleQuick() { kompasOpen = false; calendarOpen = false; quickOpen = !quickOpen; }
    function toggleCalendar() { kompasOpen = false; quickOpen = false; calendarOpen = !calendarOpen; }
}
