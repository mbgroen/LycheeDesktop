// Lychee Shell — the LycheeOS desktop, built on Quickshell.
// Start with:  qs -p <this folder>
// Quickshell reloads automatically when a file in this folder changes.

import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    // Change the theme from a terminal:  qs -p <folder> ipc call theme set Kiwi
    IpcHandler {
        target: "theme"
        function set(name: string): string {
            if (!Theme.names.includes(name)) return "Onbekend thema. Kies uit: " + Theme.names.join(", ");
            Theme.name = name;
            return "Thema: " + name;
        }
        function get(): string { return Theme.name; }
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: perScreen
            required property var modelData

            Wallpaper { screen: perScreen.modelData }
            TopBar { screen: perScreen.modelData }
            Shelf { screen: perScreen.modelData }
        }
    }
}
