pragma Singleton

import QtQuick
import Quickshell

// Line icons as SVG paths on a 24×24 grid.
Singleton {
    readonly property string folder: "M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"
    readonly property string globe: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M3 12h18M12 3c3 3.5 3 14.5 0 18M12 3c-3 3.5-3 14.5 0 18"
    readonly property string terminal: "M5 4h14a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2zM7 9l3 3-3 3M13 15h4"
    readonly property string note: "M7 3h7l5 5v11a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2zM14 3v5h5M9 13h6M9 17h4"
    readonly property string code: "M8 8l-4 4 4 4M16 8l4 4-4 4M14 5l-4 14"
    readonly property string play: "M5 4h14a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2zM10 9v6l5-3z"
    readonly property string bag: "M5 8h14l-1 12H6zM9 8a3 3 0 0 1 6 0"
    readonly property string expand: "M14 4h6v6M20 4l-7 7M10 20H4v-6M4 20l7-7"
    readonly property string compass: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M15.5 8.5l-2 5-5 2 2-5z"
    readonly property string mail: "M4 6h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1zM3.5 7l8.5 6.5L20.5 7"
    readonly property string download: "M12 4v11M7.5 10.5L12 15l4.5-4.5M5 19h14"
    readonly property string search: "M11 4a7 7 0 1 0 0 14a7 7 0 1 0 0-14M20 20l-3.5-3.5"
    readonly property string wifi: "M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0M2 9a15 15 0 0 1 20 0M12 19h.01"
    readonly property string volume: "M4 10v4h4l5 4V6L8 10zM16 9a4 4 0 0 1 0 6"
    readonly property string bell: "M6 16v-5a6 6 0 0 1 12 0v5l2 2H4zM10 20a2 2 0 0 0 4 0"
    readonly property string palette: "M12 3a9 9 0 0 0 0 18c1.1 0 2-.9 2-2 0-.5-.2-1-.5-1.3-.3-.4-.5-.8-.5-1.2 0-1.1.9-2 2-2h2.3A4.7 4.7 0 0 0 21 9.8C21 6 17 3 12 3zM7.5 11h.01M10 7.5h.01M14.5 7.5h.01"
    readonly property string camera: "M4 8h3l2-3h6l2 3h3a1 1 0 0 1 1 1v9a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V9a1 1 0 0 1 1-1zM12 10a3.5 3.5 0 1 0 0 7a3.5 3.5 0 1 0 0-7"
    readonly property string calculator: "M7 3h10a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2zM8 7h8M8 12h.01M12 12h.01M16 12h.01M8 16h.01M12 16h.01M16 16h.01"
    readonly property string wifiOff: "M2 9a15 15 0 0 1 6-3.4M12 5a15 15 0 0 1 10 4M5 12.5a10 10 0 0 1 4-2.3M16.5 11a10 10 0 0 1 2.5 1.5M8.5 16a5 5 0 0 1 7 0M12 19h.01M3 3l18 18"
    readonly property string cable: "M7 3v5M17 3v5M5 8h14v4a7 7 0 0 1-14 0zM12 19v2"
    readonly property string clock: "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 7v5l3 2"
    readonly property string calendar: "M5 6h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1zM4 10h16M8 4v4M16 4v4"
    // Wi-Fi with 1, 2 or 3 arcs: how strong the signal is
    readonly property string wifi1: "M8.5 16a5 5 0 0 1 7 0M12 19h.01"
    readonly property string wifi2: "M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0M12 19h.01"
    // Speaker: no waves (soft), one (medium), two (loud)
    readonly property string volumeLow: "M4 10v4h4l5 4V6L8 10z"
    readonly property string volumeHigh: "M4 10v4h4l5 4V6L8 10zM16 9a4 4 0 0 1 0 6M19 6.5a8 8 0 0 1 0 11"
    readonly property string volumeOff: "M4 10v4h4l5 4V6L8 10zM16 10l4 4M20 10l-4 4"
    readonly property string moon: "M20 14.5A8 8 0 0 1 9.5 4 8 8 0 1 0 20 14.5z"
    readonly property string lock: "M7 11V8a5 5 0 0 1 10 0v3M6 11h12v9H6z"
    readonly property string close: "M6 6l12 12M18 6L6 18"
    readonly property string chevron: "M9 6l6 6-6 6"
    readonly property string chip: "M8 4h8a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4V8a4 4 0 0 1 4-4zM9 9h6v6H9zM9 1v3M15 1v3M9 20v3M15 20v3M1 9h3M1 15h3M20 9h3M20 15h3"
    readonly property string logout: "M10 4H6a2 2 0 0 0-2 2v12a2 2 0 0 0 2 2h4M15 8l4 4-4 4M19 12H9"
    readonly property string power: "M12 3v8M7.5 6.2a7 7 0 1 0 9 0"
    readonly property string restart: "M20 12a8 8 0 1 1-2.3-5.7M20 4v5h-5"
    readonly property string swap: "M7 7h12l-3-3M17 17H5l3 3"
    readonly property string warning: "M12 4L21.5 20H2.5zM12 10v4.5M12 17.2v.3"
    readonly property string fan: "M12 10a2 2 0 1 0 0 4a2 2 0 1 0 0-4M12 10c-1-3 0-6 3-6s2.5 4-1 6.5M14 12c3-1 6 0 6 3s-4 2.5-6.5-1M12 14c1 3 0 6-3 6s-2.5-4 1-6.5M10 12c-3 1-6 0-6-3s4-2.5 6.5 1"
    readonly property string bolt: "M13 3L5 14h6l-1 7 8-11h-6z"
    readonly property string gauge: "M4 17a8 8 0 1 1 16 0M12 17l4-5"
    readonly property string check: "M5 12.5l4.5 4.5L19 7"
    readonly property string remote: "M3 5h18v11H3zM8 20h8M12 16v4"
    readonly property string sliders: "M4 7h16M4 12h16M4 17h16M9 5v4M15 10v4M8 15v4"
    readonly property string thermometer: "M14 14.8V5a2 2 0 0 0-4 0v9.8a4 4 0 1 0 4 0z"
}
