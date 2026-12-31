pragma Singleton

import QtQuick
import Quickshell

// Line icons as SVG paths on a 24×24 grid.
Singleton {
    id: root

    readonly property string trash: "M4 7h16M10 11v6M14 11v6M5 7l1 12a2 2 0 0 0 2 2h8a2 2 0 0 0 2-2l1-12M9 7V4a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v3"
    // The Wastebasket with something in it: no lid, crumpled paper sticking out
    readonly property string trashFull: "M4 11h16M5 11l1 8a2 2 0 0 0 2 2h8a2 2 0 0 0 2-2l1-8M10 14.5v3M14 14.5v3M7 11L5.5 7l4.5-3 2.5 3.5L16 4.5l3 3.5-2 3M9.5 11l3-3.5"
    readonly property string folder: "M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"
    readonly property string globe: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M3 12h18M12 3c3 3.5 3 14.5 0 18M12 3c-3 3.5-3 14.5 0 18"
    readonly property string terminal: "M5 4h14a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2zM7 9l3 3-3 3M13 15h4"
    readonly property string note: "M7 3h7l5 5v11a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2zM14 3v5h5M9 13h6M9 17h4"
    readonly property string code: "M8 8l-4 4 4 4M16 8l4 4-4 4M14 5l-4 14"
    readonly property string play: "M5 4h14a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2zM10 9v6l5-3z"
    readonly property string bag: "M5 8h14l-1 12H6zM9 8a3 3 0 0 1 6 0"
    // A shop front with a scalloped awning and a door (Market)
    readonly property string drive: "M5 5h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1zM4 14h16M16 16.5h.01"
    readonly property string disks: "M4 7c0-1.7 3.6-3 8-3s8 1.3 8 3-3.6 3-8 3-8-1.3-8-3zM4 7v10c0 1.7 3.6 3 8 3s8-1.3 8-3V7M4 12c0 1.7 3.6 3 8 3s8-1.3 8-3"
    readonly property string archive: "M4 4h16v5H4zM5.5 9v10a1 1 0 0 0 1 1h11a1 1 0 0 0 1-1V9M10 13h4"
    readonly property string pulse: "M3 12h4l3-7 4 14 3-7h4"
    readonly property string store: "M3 9l1.5-5h15L21 9a3 3 0 0 1-6 0a3 3 0 0 1-6 0a3 3 0 0 1-6 0zM5 12v8h14v-8M10 20v-5h4v5"
    readonly property string music: "M9 18V6l11-2v12M9 18a3 3 0 1 1-6 0a3 3 0 0 1 6 0zM20 16a3 3 0 1 1-6 0a3 3 0 0 1 6 0z"
    readonly property string expand: "M14 4h6v6M20 4l-7 7M10 20H4v-6M4 20l7-7"
    readonly property string compass: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M15.5 8.5l-2 5-5 2 2-5z"
    readonly property string mail: "M4 6h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1zM3.5 7l8.5 6.5L20.5 7"
    readonly property string download: "M12 4v11M7.5 10.5L12 15l4.5-4.5M5 19h14"
    readonly property string search: "M11 4a7 7 0 1 0 0 14a7 7 0 1 0 0-14M20 20l-3.5-3.5"
    readonly property string wifi: "M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0M2 9a15 15 0 0 1 20 0M12 19h.01"
    readonly property string volume: "M4 10v4h4l5 4V6L8 10zM16 9a4 4 0 0 1 0 6"
    readonly property string bell: "M6 16v-5a6 6 0 0 1 12 0v5l2 2H4zM10 20a2 2 0 0 0 4 0"
    readonly property string contrast: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M12 3v18M12 7.5h4.5M12 12h6M12 16.5h4.5"
    readonly property string palette: "M12 3a9 9 0 0 0 0 18c1.1 0 2-.9 2-2 0-.5-.2-1-.5-1.3-.3-.4-.5-.8-.5-1.2 0-1.1.9-2 2-2h2.3A4.7 4.7 0 0 0 21 9.8C21 6 17 3 12 3zM7.5 11h.01M10 7.5h.01M14.5 7.5h.01"
    readonly property string wrench: "M14.7 6.3a4.5 4.5 0 0 0-5.9 5.7L3.6 17.2a2 2 0 0 0 3.2 3.2L12 15.2a4.5 4.5 0 0 0 5.7-5.9l-2.7 2.700-2.500-.5-.5-2.500zM19 3v4M17 5h4"
    readonly property string camera: "M4 8h3l2-3h6l2 3h3a1 1 0 0 1 1 1v9a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V9a1 1 0 0 1 1-1zM12 10a3.5 3.5 0 1 0 0 7a3.5 3.5 0 1 0 0-7"
    // A picture with a sun and hills (Photos)
    readonly property string photos: "M5 4h14a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2zM8.5 8a1.5 1.5 0 1 0 0 3a1.5 1.5 0 1 0 0-3M3.5 17.5l5-4.5 3.5 3 4.5-5 4.5 4.5"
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
    // A shield with a keyhole: a VPN is connected
    readonly property string shield: "M12 3l7.5 2.5V11c0 4.7-3.1 8.3-7.5 10-4.4-1.7-7.5-5.3-7.5-10V5.5zM12 10.5v3.5"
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
    readonly property string screen: "M4 5h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1zM9 21h6M12 17v4"
    readonly property string screens: "M3 6h8v9H3zM13 6h8v9h-8zM5 19h4M15 19h4M7 15v4M17 15v4"
    readonly property string screenMirror: "M8 4h13v9h-3M3 8h13v9H3zM7 21h5M9.500 17v4"
    readonly property string remote: "M3 5h18v11H3zM8 20h8M12 16v4"
    readonly property string sliders: "M4 7h16M4 12h16M4 17h16M9 5v4M15 10v4M8 15v4"
    readonly property string bluetooth: "M7 7l10 10-5 4V3l5 4L7 17"
    readonly property string keyboard: "M4 6h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1zM7 10h.01M10 10h.01M13 10h.01M16 10h.01M8 14h8"
    readonly property string mouse: "M12 3a6 6 0 0 1 6 6v6a6 6 0 0 1-12 0V9a6 6 0 0 1 6-6zM12 7v3"
    readonly property string headphones: "M4 15v-3a8 8 0 0 1 16 0v3M4 15h3v5H5a1 1 0 0 1-1-1zM20 15h-3v5h2a1 1 0 0 0 1-1z"
    readonly property string gamepad: "M7 8h10a4 4 0 0 1 4 4v1a3 3 0 0 1-5.2 2H8.2A3 3 0 0 1 3 13v-1a4 4 0 0 1 4-4zM7 11v3M5.5 12.5h3M15 11.5h.01M17 13.5h.01"
    // Sun: bright and dim, for the brightness of the screen
    readonly property string sun: "M12 8a4 4 0 1 0 0 8a4 4 0 1 0 0-8M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"
    readonly property string sunDim: "M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6M12 4.5v.01M12 19.5v.01M4.5 12h.01M19.5 12h.01M6.7 6.7h.01M17.3 17.3h.01M6.7 17.3h.01M17.3 6.7h.01"
    // The media keys of a keyboard (MediaKeys.qml)
    readonly property string playing: "M8 5l11 7-11 7z"
    readonly property string paused: "M9 5v14M15 5v14"
    readonly property string stopped: "M7 7h10v10H7z"
    readonly property string skipNext: "M6 6l9 6-9 6zM18 6v12"
    readonly property string skipPrevious: "M18 6l-9 6 9 6zM6 6v12"
    readonly property string mic: "M12 3a3 3 0 0 1 3 3v5a3 3 0 0 1-6 0V6a3 3 0 0 1 3-3zM5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21"
    readonly property string micOff: "M12 3a3 3 0 0 1 3 3v5a3 3 0 0 1-6 0V6a3 3 0 0 1 3-3zM5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21M4 4l16 16"
    readonly property string plane: "M12 2.5c.8 0 1.5.9 1.5 2.2V9l7.5 4.5v2l-7.5-2.2v4.2l2.2 1.8V21L12 20l-3.7 1v-1.7l2.2-1.8v-4.2L3 15.5v-2L10.5 9V4.7c0-1.3.7-2.2 1.5-2.2z"
    readonly property string thermometer: "M14 14.8V5a2 2 0 0 0-4 0v9.8a4 4 0 1 0 4 0z"

    readonly property string more: "M5 12h.01M12 12h.01M19 12h.01"

    // The icon that fits the kind of file, by its extension
    readonly property var fileIcons: ({
        camera: ["png", "jpg", "jpeg", "gif", "webp", "bmp", "svg", "tif", "tiff", "heic"],
        play: ["mp4", "mkv", "webm", "avi", "mov", "m4v", "mpg", "mpeg"],
        headphones: ["mp3", "ogg", "oga", "flac", "wav", "m4a", "aac", "opus"],
        code: ["py", "sh", "js", "ts", "c", "h", "cpp", "hpp", "rs", "go", "java", "qml", "html", "css", "json", "xml", "yaml", "yml", "toml", "ino"],
        download: ["zip", "tar", "gz", "tgz", "xz", "bz2", "7z", "rar", "deb", "img", "iso"]
    })
    function forFile(name, isFolder) {
        if (isFolder) return folder;
        const dot = name.lastIndexOf(".");
        const ext = dot > 0 ? name.slice(dot + 1).toLowerCase() : "";
        for (const icon in fileIcons)
            if (fileIcons[icon].includes(ext)) return root[icon];
        return note;
    }
}
