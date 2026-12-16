pragma Singleton

import QtQuick
import Quickshell

// State that several parts of the shell share.
Singleton {
    property bool kompasOpen: false
    property bool quickOpen: false     // the quick panel at the top right
    property bool wifiListOpen: false  // the list of Wi-Fi networks in the quick panel
    property bool remoteOpen: false    // "Op afstand" in the quick panel

    function toggleKompas() { quickOpen = false; kompasOpen = !kompasOpen; }
    function toggleQuick() { kompasOpen = false; quickOpen = !quickOpen; }
}
