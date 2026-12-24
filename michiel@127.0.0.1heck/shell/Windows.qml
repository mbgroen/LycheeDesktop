import QtQuick
import Quickshell.Io
import Quickshell.Wayland

// Show the desktop, for a labwc that cannot do it itself (0.8.3 of Debian; there lychee-labwc
// binds the shortcut to this):  qs -p <folder> ipc call windows showDesktop
QtObject {
    id: root

    property var order: []      // the windows by last use, the one in front at the end
    property var hidden: []     // what showDesktop put away, in the same order

    readonly property Connections watch: Connections {
        target: ToplevelManager
        function onActiveToplevelChanged() {
            const t = ToplevelManager.activeToplevel;
            if (t) root.order = root.open(root.order).filter(o => o !== t).concat([t]);
        }
    }

    // Without the windows that were closed
    function open(list) { return list.filter(t => ToplevelManager.toplevels.values.includes(t)); }

    function showDesktop() {
        const known = open(order);
        const all = ToplevelManager.toplevels.values.filter(t => !known.includes(t)).concat(known);
        const visible = all.filter(t => !t.minimized);
        if (visible.length) {
            hidden = visible;
            for (const t of visible) t.minimized = true;
            return;
        }
        const back = open(hidden);
        hidden = [];
        for (const t of back) t.minimized = false;
        if (back.length) back[back.length - 1].activate();
    }

    readonly property IpcHandler ipc: IpcHandler {
        target: "windows"
        function showDesktop(): void { root.showDesktop(); }
        // For testing: which windows are open, by app id
        function list(): string { return ToplevelManager.toplevels.values.map(t => t.appId + " | " + t.title).join("\n"); }
    }
}
