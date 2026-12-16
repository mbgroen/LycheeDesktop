//@ pragma IconTheme PiXtrix

// Lychee Shell — the Lychee Desktop, built on Quickshell.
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

    // Pi-gezondheid. For testing without a bad power supply:
    //   qs -p <folder> ipc call gezondheid simuleer 0x50005    (0x1 = too little power now, 0x10000 = earlier, 0x4 = throttled)
    //   qs -p <folder> ipc call gezondheid echt
    IpcHandler {
        target: "gezondheid"
        function simuleer(value: string): string { Health.simulated = value; return Health.summary; }
        function echt(): string { Health.simulated = ""; Health.warned = {}; return Health.summary; }
        function status(): string {
            return Health.summary + " | throttled=0x" + Health.throttled.toString(16) + " | " + Health.clockMHz + " MHz | fan " + Health.fanRpm
                + " | " + Health.watts.toFixed(2) + " W | " + Health.supplyVolts.toFixed(2) + " V";
        }
    }

    Kompas { screen: Quickshell.screens[0] }
    QuickPanel { screen: Quickshell.screens[0] }
    CalendarPanel { screen: Quickshell.screens[0] }
    Toasts { screen: Quickshell.screens[0] }

    // Open or close the quick panel:  qs -p <folder> ipc call snelpaneel toggle
    IpcHandler {
        target: "kalender"
        function toggle(): void { ShellState.toggleCalendar(); }
        function zones(): void { ShellState.calendarOpen = true; ShellState.calendarZonesOpen = true; }
    }

    IpcHandler {
        target: "balk"
        // Show an icon's explanation as if the mouse rests on it: temp, wifi, geluid, meldingen; "" hides it
        function uitleg(naam: string): void { ShellState.barHint = naam; }
        function volume(procent: int): void { Audio.setVolume(procent / 100); }
    }

    IpcHandler {
        target: "snelpaneel"
        function toggle(): void { ShellState.toggleQuick(); }
        function open(): void { ShellState.kompasOpen = false; ShellState.quickOpen = true; }
        function close(): void { ShellState.quickOpen = false; }
        function wifi(): void { ShellState.remoteOpen = false; ShellState.wifiListOpen = !ShellState.wifiListOpen; }
        function afstand(): void { ShellState.wifiListOpen = false; ShellState.remoteOpen = !ShellState.remoteOpen; }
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
