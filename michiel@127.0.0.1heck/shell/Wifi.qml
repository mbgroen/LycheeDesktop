pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking

// Wi-Fi through NetworkManager: on/off, the current network and the list.
Singleton {
    id: root

    readonly property var device: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired) ?? null
    readonly property bool none: device === null      // a computer without Wi-Fi
    readonly property bool enabled: Networking.wifiEnabled
    readonly property var networks: device ? device.networks.values : []
    readonly property var current: networks.find(n => n.connected) ?? null
    readonly property bool wiredConnected: wired !== null && wired.connected

    // Strongest first, the connected one at the top, one entry per name.
    readonly property var sorted: {
        const seen = {};
        return networks
            .filter(n => n.name && !seen[n.name] && (seen[n.name] = true))
            .sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength));
    }

    // Look for networks only while someone is looking at the list.
    property bool scanning: false
    onScanningChanged: if (device) device.scannerEnabled = scanning

    function setEnabled(on) { Networking.wifiEnabled = on; }

    function isOpen(n) { return n.security === WifiSecurityType.Open; }

    // 0 to 3 bars
    function bars(n) { return !n ? 0 : n.signalStrength > 0.66 ? 3 : n.signalStrength > 0.33 ? 2 : 1; }

    readonly property string summary: none ? (wiredConnected ? I18n.tr("Cable") : I18n.tr("Not connected"))
        : !enabled ? I18n.tr("Off")
        : current ? current.name
        : wiredConnected ? I18n.tr("Cable")
        : I18n.tr("Not connected")
}
