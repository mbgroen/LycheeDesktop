pragma Singleton

import QtQuick
import Quickshell

// State that several parts of the shell share.
Singleton {
    property bool kompasOpen: false

    function toggleKompas() { kompasOpen = !kompasOpen; }
}
