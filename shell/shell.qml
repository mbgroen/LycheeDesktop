//@ pragma IconTheme PiXtrix

// Lychee Shell — the LycheeOS desktop, built on Quickshell.
// Start with:  qs -p <this folder>
// Quickshell reloads automatically when a file in this folder changes.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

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

    // Open or close Kompas from a key binding:  qs -p <folder> ipc call kompas toggle
    IpcHandler {
        target: "kompas"
        function toggle(): void { ShellState.toggleKompas(); }
        function open(): void { ShellState.kompasOpen = true; }
        function close(): void { ShellState.kompasOpen = false; }
        function isOpen(): bool { return ShellState.kompasOpen; }
    }

    // For testing: which windows are open, by app id
    IpcHandler {
        target: "vensters"
        function list(): string { return ToplevelManager.toplevels.values.map(t => t.appId + " | " + t.title).join("\n"); }
    }

    Kompas { screen: Quickshell.screens[0] }
    QuickPanel { screen: Quickshell.screens[0] }
    Toasts { screen: Quickshell.screens[0] }

    // Open or close the quick panel:  qs -p <folder> ipc call snelpaneel toggle
    IpcHandler {
        target: "snelpaneel"
        function toggle(): void { ShellState.toggleQuick(); }
        function open(): void { ShellState.kompasOpen = false; ShellState.quickOpen = true; }
        function close(): void { ShellState.quickOpen = false; }
        function wifi(): void { ShellState.wifiListOpen = !ShellState.wifiListOpen; }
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
