pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What the Pi is doing: model, processor load, temperature and memory.
Singleton {
    id: root

    property string model: "Raspberry Pi"
    property int temperature: 0      // °C
    property int cpu: 0              // % busy
    property real memUsed: 0         // GB
    property real memTotal: 0        // GB

    property var lastCpu: null

    FileView { id: modelFile; path: "/proc/device-tree/model" }
    FileView { id: tempFile; path: "/sys/class/thermal/thermal_zone0/temp" }
    FileView { id: statFile; path: "/proc/stat" }
    FileView { id: memFile; path: "/proc/meminfo" }

    Timer {
        interval: 3000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            modelFile.reload(); tempFile.reload(); statFile.reload(); memFile.reload();

            const m = modelFile.text().replace(/\0/g, "").replace(/ Model B| Rev [\d.]+/g, "").trim();
            if (m) root.model = m;

            root.temperature = Math.round(parseInt(tempFile.text()) / 1000) || 0;

            // First line of /proc/stat: time spent per kind of work since boot.
            const f = statFile.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = f[3] + (f[4] || 0);
            const total = f.reduce((a, b) => a + b, 0);
            if (root.lastCpu && total > root.lastCpu.total)
                root.cpu = Math.round(100 * (1 - (idle - root.lastCpu.idle) / (total - root.lastCpu.total)));
            root.lastCpu = { idle: idle, total: total };

            const mem = {};
            for (const line of memFile.text().split("\n")) {
                const p = line.match(/^(\w+):\s+(\d+)/);
                if (p) mem[p[1]] = parseInt(p[2]);
            }
            if (mem.MemTotal) {
                root.memTotal = mem.MemTotal / 1048576;
                root.memUsed = (mem.MemTotal - (mem.MemAvailable ?? mem.MemFree)) / 1048576;
            }
        }
    }
}
