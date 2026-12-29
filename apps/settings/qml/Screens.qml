import QtQuick
import QtQuick.Controls
import "../../common/qml"

// Resolution, scale and rotation of each screen.
SettingsPage {
    id: page
    Component.onCompleted: screens.refresh()
    // A screen that is plugged in or removed while this page is open (the shell arranges it)
    Connections {
        target: Qt.application
        function onScreensChanged() { later.restart(); }
    }
    Timer { id: later; interval: 1500; onTriggered: if (!screens.trial) screens.refresh() }

    // What was changed may be impossible to read: without an answer it goes back
    Popup {
        id: ask
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: 400
        padding: 24
        modal: true
        closePolicy: Popup.NoAutoClose
        visible: screens.trial > 0
        onOpened: back.forceActiveFocus()
        background: Rectangle { radius: theme.radiusPanel; color: theme.card; border.color: theme.line }
        contentItem: Column {
            spacing: 14
            Keys.onEscapePressed: screens.undoTrial()
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: qsTr("Is the picture good?")
                font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: qsTr("Without an answer it goes back to how it was in %1 seconds.").arg(screens.trial)
                font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
            }
            Row {
                anchors.right: parent.right
                spacing: 8
                Btn { id: back; label: qsTr("Go back"); onClicked: screens.undoTrial() }
                Btn { primary: true; label: qsTr("Keep"); onClicked: screens.keepTrial() }
            }
        }
    }

    // ---- several screens: arrange them, mirror them, choose the main one ----
    Column {
        visible: screens.outputs.length > 1
        width: parent.width
        spacing: 0

        Text {
            visible: arena.visible
            topPadding: 6; bottomPadding: 2
            text: qsTr("Arrange")
            font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
        }
        Text {
            visible: arena.visible
            width: parent.width
            wrapMode: Text.WordWrap
            bottomPadding: 12
            text: screens.mirrored
                  ? qsTr("The screens show the same thing.")
                  : qsTr("Drag the screens to where they stand on your desk. The mouse moves from one to the other where they touch.")
            font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
        }
        Rectangle {
            id: arena
            visible: outs.length > 1
            width: parent.width
            height: 220
            radius: theme.radiusCard
            color: theme.subtle
            border.color: theme.line
            clip: true

            readonly property var outs: screens.outputs.filter(o => o.on)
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
                    radius: theme.radiusSmall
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
                            font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: theme.ink
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            visible: box.isMain
                            text: qsTr("Main screen")
                            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9; elide: Text.ElideRight   // the box is as small as the screen is
                            font.family: "Inter"; font.pixelSize: theme.textSmall; color: theme.dark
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
            visible: arena.visible
            title: qsTr("Main screen")
            hint: qsTr("The top bar, the Dock and new panels go here.")
            Choice {
                width: 240
                options: arena.outs.map(o => ({ value: o.name, label: o.label }))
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
        Setting {
            title: qsTr("Arrange automatically")
            hint: qsTr("Side by side, each at its best resolution and a fitting size. Your arrangement is remembered for each set of screens. With %1 you switch between the ways to use them.").arg("Super + P")
            Btn { label: qsTr("Arrange"); onClicked: screens.automatic() }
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
                font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
            }
            Text {
                visible: out.modelData.virtual
                width: parent.width
                wrapMode: Text.WordWrap
                text: qsTr("The computer has no screen right now. This is the size of the desktop you see over VNC.")
                font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
            }
            Setting {
                visible: screens.outputs.length > 1 && !out.modelData.virtual
                title: qsTr("Use this screen")
                hint: only ? qsTr("The only screen that is on stays on.") : ""
                readonly property bool only: out.modelData.on && screens.outputs.filter(o => o.on).length < 2
                Switch {
                    on: out.modelData.on
                    enabled: !parent.only
                    opacity: enabled ? 1 : 0.5
                    onClicked: screens.setOn(out.modelData.name, !out.modelData.on)
                }
            }
            Setting {
                visible: out.modelData.on
                title: qsTr("Resolution")
                Choice {
                    options: out.modelData.modes
                    value: out.modelData.mode
                    onPicked: v => screens.setMode(out.modelData.name, v)
                }
            }
            Setting {
                visible: !out.modelData.virtual && out.modelData.on
                title: qsTr("Size of text and buttons")
                hint: qsTr("Bigger is easier to read on a small or far-away screen. ★ fits this screen.")
                Seg {
                    width: Math.max(280, implicitWidth)
                    value: String(out.modelData.scale)
                    options: out.modelData.scales
                    onPicked: v => screens.setScale(out.modelData.name, parseFloat(v))
                }
            }
            Setting {
                visible: !out.modelData.virtual && out.modelData.on
                title: qsTr("Rotation")
                Seg {
                    width: Math.max(280, implicitWidth)
                    value: out.modelData.transform
                    options: [{ value: "normal", label: "0°" }, { value: "90", label: "90°" },
                              { value: "180", label: "180°" }, { value: "270", label: "270°" }]
                    onPicked: v => screens.setTransform(out.modelData.name, v)
                }
            }
            Item { width: 1; height: 18 }
        }
    }
    // A Pi 4 needs a choice in config.txt for this (lychee-bootconfig)
    Setting {
        id: fourK
        readonly property var now: boot.config.overlays ? boot.config.overlays["hdmi-4k60"] : undefined
        visible: now !== undefined
        title: qsTr("4K at 60 pictures a second")
        hint: qsTr("For a 4K screen on the first HDMI connector, the one next to the power. Films and moving windows are smoother; the computer gets a little warmer.")
              + (now && now.byHand ? " " + qsTr("This is in config.txt itself, so it can only be changed there.") : "")
        Switch {
            on: fourK.now !== undefined && (fourK.now.on || fourK.now.byHand)
            opacity: boot.busy !== "" || (fourK.now && fourK.now.byHand) ? 0.5 : 1
            onClicked: if (boot.busy === "" && !fourK.now.byHand) boot.setExtra("hdmi-4k60", !fourK.now.on)
        }
    }
}
