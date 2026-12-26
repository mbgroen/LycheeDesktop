//@ pragma IconTheme PiXtrix

// Lychee Shell — the Lychee Desktop, built on Quickshell.
// Start with:  qs -p <this folder>
// Quickshell reloads automatically when a file in this folder changes.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    // The clock of Settings → Language and region, also for GTK apps and the login screen
    Component.onCompleted: Formats.apply()
    Connections {
        target: Formats
        function onClockChanged() { Formats.apply() }
    }

    // Change the theme from a terminal:  qs -p <folder> ipc call theme set Kiwi
    IpcHandler {
        target: "theme"
        function set(name: string): string {
            if (!Theme.names.includes(name)) return "Unknown theme. Choose from: " + Theme.names.join(", ");
            Theme.name = name;
            return "Theme: " + name;
        }
        function get(): string { return Theme.name + (Theme.isDark ? " (dark)" : " (light)"); }
        // light, dark or auto (dark from 20:00 to 7:00):  ... ipc call theme mode dark
        function mode(value: string): string {
            if (!Theme.modes.includes(value)) return "Choose from: " + Theme.modes.join(", ");
            Theme.setMode(value);
            return "Mode: " + value;
        }
    }

    IpcHandler {
        target: "dock"
        function list(): string { return Apps.docked.join(" "); }
        function add(id: string): string { Apps.dock(id); return Apps.docked.join(" "); }
        function remove(id: string): string { Apps.undock(id); return Apps.docked.join(" "); }
        function move(id: string, to: int): string { Apps.moveTo(id, to); return Apps.docked.join(" "); }
        function reset(): string { Apps.reset(); return Apps.docked.join(" "); }
        function width(): int { return ShellState.shelfWidth; }
    }

    // Open or close Compass from a key binding:  qs -p <folder> ipc call compass toggle
    IpcHandler {
        target: "compass"
        function toggle(): void { ShellState.toggleCompass(); }
        function open(): void { ShellState.compassOpen = true; }
        function close(): void { ShellState.compassOpen = false; }
        function search(text: string): void { ShellState.openCompassWith(text); }   // for tests: as if you typed it
        function isOpen(): bool { return ShellState.compassOpen; }
        function text(): string { return compass.query; }
        // For tests: what is chosen (its kind and name), all that is shown, one per line, and whether it fits (0)
        function chosen(): string { return compass.status(); }
        function results(): string { return compass.resultList(); }
        function outside(): int { return compass.outside(); }
    }

    // Pi health. For testing without a bad power supply:
    //   qs -p <folder> ipc call health simulate 0x50005    (0x1 = too little power now, 0x10000 = earlier, 0x4 = throttled)
    //   qs -p <folder> ipc call health real
    IpcHandler {
        target: "health"
        function simulate(value: string): string { Health.simulated = value; return Health.summary; }
        function real(): string { Health.simulated = ""; Health.warned = {}; return Health.summary; }
        function status(): string {
            return Health.summary + " | throttled=0x" + Health.throttled.toString(16) + " | " + Health.clockMHz + " MHz | fan " + Health.fanRpm
                + " | " + Health.watts.toFixed(2) + " W | " + Health.supplyVolts.toFixed(2) + " V";
        }
    }

    // The battery. For testing without one (on a computer that has a battery, or with
    // LYCHEE_COMPUTER=laptop):  qs -p <folder> ipc call battery simulate "8 discharging 1200"    ("" = real)
    IpcHandler {
        target: "battery"
        function simulate(value: string): string { Battery.simulated = value; return status(); }
        function status(): string {
            return !Battery.available ? "no battery" : Battery.percent + "% " + Battery.state + " | " + Battery.status
                + " | " + (Battery.profiles.join(" ") || "no profiles") + " | " + Battery.profile;
        }
        function profile(name: string): void { Battery.setProfile(name); }
    }

    Compass { id: compass; screen: ShellState.mainScreen }
    QuickPanel { id: quick; screen: ShellState.mainScreen }
    CalendarPanel { screen: ShellState.mainScreen }
    Toasts { screen: ShellState.mainScreen }
    LockScreen {}
    Drives {}
    Windows {}
    LaptopKeys { id: keys }
    Screens { keys: keys }
    PowerDialog { screen: ShellState.mainScreen }

    // Open or close the calendar:  qs -p <folder> ipc call calendar toggle
    IpcHandler {
        target: "calendar"
        function toggle(): void { ShellState.toggleCalendar(); }
        function zones(): void { ShellState.calendarOpen = true; ShellState.calendarZonesOpen = true; }
    }

    IpcHandler {
        target: "bar"
        // Show an icon's explanation as if the mouse rests on it: temp, wifi, sound, notifications; "" hides it
        function hint(name: string): void { ShellState.barHint = name; }
        function volume(percent: int): void { Audio.setVolume(percent / 100); }
        function brightness(percent: int): void { Brightness.set(percent / 100); }
    }

    // Bluetooth pairing questions, for testing without a device:
    //   qs -p <folder> ipc call bluetooth simulate confirm    (or display, pin, passkey, authorize; "" hides it)
    IpcHandler {
        target: "bluetooth"
        function simulate(type: string): void {
            Bluetooth.request = type ? { type: type, id: -1, device: "", name: "Test keyboard", passkey: "123456" } : null;
        }
    }

    // Open or close the quick panel:  qs -p <folder> ipc call quickpanel toggle
    IpcHandler {
        target: "quickpanel"
        function toggle(): void { ShellState.toggleQuick(); }
        function open(): void { ShellState.compassOpen = false; ShellState.quickOpen = true; }
        function close(): void { ShellState.quickOpen = false; }
        // wifi, bluetooth, sound, computer, remote or power; "" goes back to the panel itself
        function page(name: string): void { ShellState.quickPage = name; }
        // For tests: "closed", or "open" and the page; how many tiles, and how many of
        // them do not fit in it; where it ends; the kind of computer
        function status(): string { return !ShellState.quickOpen ? "closed" : ("open " + ShellState.quickPage).trim(); }
        function bottom(): int { return quick.fromTop + quick.panelHeight; }
        function tiles(): int { return Bluetooth.available ? 4 : 3; }
        function outside(): int { return quick.tilesOutside(); }
        function kind(): string { return Computer.surelyPi ? "pi" : "other"; }
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: perScreen
            required property var modelData

            Wallpaper { screen: perScreen.modelData }
            // The top bar, the shelf and the desktop icons only on the main screen (and its mirrors)
            readonly property bool bars: ShellState.showsBars(modelData)
            Desktop { screen: perScreen.modelData; visible: perScreen.bars }
            TopBar { screen: perScreen.modelData; visible: perScreen.bars }
            Shelf { screen: perScreen.modelData; visible: perScreen.bars }
        }
    }
}
