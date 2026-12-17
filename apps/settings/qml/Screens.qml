import QtQuick
import "../../common/qml"

// Resolution, scale and rotation of each screen, and when the screen
// turns off and locks.
SettingsPage {
    Component.onCompleted: screens.refresh()

    // ---- several screens: arrange them, mirror them, choose the main one ----
    Column {
        visible: screens.outputs.length > 1
        width: parent.width
        spacing: 0

        Text {
            topPadding: 6; bottomPadding: 2
            text: qsTr("Arrange")
            font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
        }
        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            bottomPadding: 12
            text: screens.mirrored
                  ? qsTr("The screens show the same thing.")
                  : qsTr("Drag the screens to where they stand on your desk. The mouse moves from one to the other where they touch.")
            font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
        }
        Rectangle {
            id: arena
            width: parent.width
            height: 220
            radius: 14
            color: theme.subtle
            border.color: theme.line
            clip: true

            readonly property var outs: screens.outputs
            readonly property real minX: outs.length ? Math.min(...outs.map(o => o.x)) : 0
            readonly property real minY: outs.length ? Math.min(...outs.map(o => o.y)) : 0
            readonly property real maxX: outs.length ? Math.max(...outs.map(o => o.x + o.width)) : 1
            readonly property real maxY: outs.length ? Math.max(...outs.map(o => o.y + o.height)) : 1
            // Room around them, so a screen can be dragged to any side
            readonly property real k: Math.min((width - 40) / ((maxX - minX) * 1.6), (height - 40) / ((maxY - minY) * 1.6))
            readonly property real ox: (width - (maxX - minX) * k) / 2
            readonly property real oy: (height - (maxY - minY) * k) / 2

            function overlaps(a, b) {
                return a.x < b.x + b.width && b.x < a.x + a.width && a.y < b.y + b.height && b.y < a.y + a.height;
            }
            // Along an edge: line up with the start, the end or the middle when close, else stay touching
            function along(v, start, len, mine) {
                for (const s of [start, start + len - mine, start + (len - mine) / 2])
                    if (Math.abs(v - s) < len * 0.12) return Math.round(s);
                return Math.round(Math.max(start - mine + 1, Math.min(start + len - 1, v)));
            }
            // A screen let go at (x, y): put it against the nearest side of another screen
            function drop(name, x, y) {
                const me = outs.find(o => o.name === name);
                const others = outs.filter(o => o.name !== name);
                let best = null, bestD = Infinity;
                for (const o of others) {
                    const spots = [
                        { x: o.x + o.width, y: along(y, o.y, o.height, me.height) },
                        { x: o.x - me.width, y: along(y, o.y, o.height, me.height) },
                        { x: along(x, o.x, o.width, me.width), y: o.y + o.height },
                        { x: along(x, o.x, o.width, me.width), y: o.y - me.height }];
                    for (const c of spots) {
                        const placed = { x: c.x, y: c.y, width: me.width, height: me.height };
                        if (others.some(b => overlaps(placed, b))) continue;
                        const d = Math.hypot(c.x - x, c.y - y);
                        if (d < bestD) { bestD = d; best = c; }
                    }
                }
                if (!best) { screens.refresh(); return; }
                const places = outs.map(o => o.name === name ? { name: o.name, x: best.x, y: best.y } : { name: o.name, x: o.x, y: o.y });
                const left = Math.min(...places.map(p => p.x)), top = Math.min(...places.map(p => p.y));
                screens.setPositions(places.map(p => ({ name: p.name, x: p.x - left, y: p.y - top })));
            }

            Repeater {
                model: arena.outs
                delegate: Rectangle {
                    id: box
                    required property var modelData
                    required property int index
                    readonly property bool isMain: modelData.name === screens.main
                    // Mirrored screens lie on top of each other: show them a little apart
                    x: arena.ox + (modelData.x - arena.minX) * arena.k + (screens.mirrored ? index * 14 : 0)
                    y: arena.oy + (modelData.y - arena.minY) * arena.k + (screens.mirrored ? index * 14 : 0)
                    width: modelData.width * arena.k
                    height: modelData.height * arena.k
                    radius: 8
                    color: isMain ? theme.soft : theme.card
                    border.width: grab.drag.active ? 3 : 2
                    border.color: isMain ? theme.accent : theme.line
                    z: grab.drag.active ? 3 : (isMain ? 2 : 1)   // mirrored: the main screen on top
                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 12
                        spacing: 2
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: box.modelData.label
                            font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            visible: box.isMain
                            text: qsTr("Main screen")
                            font.family: "Inter"; font.pixelSize: Math.round(11 * theme.textScale); color: theme.dark
                        }
                    }
                    MouseArea {
                        id: grab
                        anchors.fill: parent
                        enabled: !screens.mirrored
                        cursorShape: enabled ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.ArrowCursor
                        drag.target: box
                        onReleased: {
                            if (!grab.drag.active && Math.abs(box.x - (arena.ox + (box.modelData.x - arena.minX) * arena.k)) < 2) return;
                            arena.drop(box.modelData.name, (box.x - arena.ox) / arena.k + arena.minX, (box.y - arena.oy) / arena.k + arena.minY);
                        }
                    }
                }
            }
        }
        Setting {
            title: qsTr("Main screen")
            hint: qsTr("The top bar, the shelf and new panels go here.")
            Choice {
                width: 240
                options: screens.outputs.map(o => ({ value: o.name, label: o.label }))
                value: screens.main
                onPicked: v => screens.setMain(v)
            }
        }
        Setting {
            title: qsTr("Mirror the screens")
            hint: qsTr("Every screen shows the same thing, for a projector or a second monitor that faces others.")
            Switch {
                on: screens.mirrored
                onClicked: screens.setMirror(!screens.mirrored)
            }
        }
        Item { width: 1; height: 18 }
    }

    Repeater {
        model: screens.outputs
        delegate: Column {
            id: out
            required property var modelData
            width: parent.width
            spacing: 0

            Text {
                topPadding: 6
                bottomPadding: 2
                text: out.modelData.title
                font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
            }
            Text {
                visible: out.modelData.virtual
                width: parent.width
                wrapMode: Text.WordWrap
                text: qsTr("The Pi has no screen right now. This is the size of the desktop you see over VNC.")
                font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
            }
            Setting {
                title: qsTr("Resolution")
                Choice {
                    options: out.modelData.modes
                    value: out.modelData.mode
                    onPicked: v => screens.setMode(out.modelData.name, v)
                }
            }
            Setting {
                visible: !out.modelData.virtual
                title: qsTr("Size of text and buttons")
                hint: qsTr("Bigger is easier to read on a small or far-away screen.")
                Seg {
                    width: 280
                    value: String(out.modelData.scale)
                    options: [{ value: "1", label: "100 %" }, { value: "1.25", label: "125 %" },
                              { value: "1.5", label: "150 %" }, { value: "2", label: "200 %" }]
                    onPicked: v => screens.setScale(out.modelData.name, parseFloat(v))
                }
            }
            Setting {
                visible: !out.modelData.virtual
                title: qsTr("Rotation")
                Seg {
                    width: 280
                    value: out.modelData.transform
                    options: [{ value: "normal", label: "0°" }, { value: "90", label: "90°" },
                              { value: "180", label: "180°" }, { value: "270", label: "270°" }]
                    onPicked: v => screens.setTransform(out.modelData.name, v)
                }
            }
            Item { width: 1; height: 18 }
        }
    }

    // ---- turning off and locking (the shell applies it: shell/LockScreen.qml) ----
    Text {
        topPadding: 6
        bottomPadding: 2
        text: qsTr("Turning off and locking")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Setting {
        title: qsTr("Turn the screen off after")
        hint: qsTr("When you have not used the mouse or keyboard for this long.")
        Choice {
            width: 240
            value: String(lock.values.blank)
            options: [{ value: "0", label: qsTr("Never") },
                      { value: "5", label: qsTr("%1 minutes").arg(5) }, { value: "10", label: qsTr("%1 minutes").arg(10) },
                      { value: "15", label: qsTr("%1 minutes").arg(15) }, { value: "30", label: qsTr("%1 minutes").arg(30) },
                      { value: "60", label: qsTr("1 hour") }]
            onPicked: v => lock.set("blank", parseInt(v))
        }
    }
    Setting {
        title: qsTr("Lock")
        hint: lock.values.lock === 0 && lock.values.blank === 0
              ? qsTr("The screen never turns off, so it does not lock by itself either.")
              : qsTr("After that, your password unlocks the screen. Lock at once with Super+L.")
        Choice {
            width: 240
            value: String(lock.values.lock)
            options: [{ value: "-1", label: qsTr("Never") },
                      { value: "0", label: qsTr("When the screen turns off") },
                      { value: "5", label: qsTr("After %1 minutes").arg(5) }, { value: "15", label: qsTr("After %1 minutes").arg(15) },
                      { value: "30", label: qsTr("After %1 minutes").arg(30) }, { value: "60", label: qsTr("After 1 hour") }]
            onPicked: v => lock.set("lock", parseInt(v))
        }
    }
}
