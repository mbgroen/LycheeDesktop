import QtQuick
import "../../common/qml"

// Keyboard shortcuts: Lychee's own (session/labwc/shortcuts.json) and your own
// for starting apps. Changes work at once (labwc reads them again). On the page Mouse and keyboard.
Column {
    width: parent ? parent.width : 400

    PartHeading { part: "shortcuts"; text: qsTr("Keyboard shortcuts") }
    Text {
        width: parent.width
        bottomPadding: 6
        wrapMode: Text.WordWrap
        topPadding: 4
        text: qsTr("Click a shortcut and press the new keys. Esc cancels, Backspace turns the shortcut off.")
        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
    }

    Heading { text: qsTr("Desktop") }
    Repeater {
        model: shortcuts.shortcuts.filter(s => s.group === "desktop")
        delegate: ShortcutRow {}
    }

    Item { width: 1; height: 18 }
    Heading { text: qsTr("Windows") }
    Repeater {
        model: shortcuts.shortcuts.filter(s => s.group === "windows")
        delegate: ShortcutRow {}
    }

    Item { width: 1; height: 18 }
    Heading { text: qsTr("Accessibility") }
    Repeater {
        model: shortcuts.shortcuts.filter(s => s.group === "accessibility")
        delegate: ShortcutRow {}
    }

    Item { width: 1; height: 18 }
    Heading { text: qsTr("Apps") }
    Repeater {
        model: shortcuts.appShortcuts
        delegate: Setting {
            required property var modelData
            title: modelData.name
            Row {
                spacing: 8
                Btn { label: qsTr("Remove"); onClicked: shortcuts.removeApp(modelData.index) }
                KeyChip { keys: modelData.keys; fixed: true }
            }
        }
    }
    Setting {
        title: qsTr("Start an app")
        hint: qsTr("Choose an app, then press the keys that start it.")
        Row {
            spacing: 8
            Choice {
                id: appChoice
                width: 220
                placeholder: qsTr("Choose an app")
                options: shortcuts.apps()
                onPicked: v => { value = v; newKeys.start(); }
            }
            KeyChip {
                id: newKeys
                keys: qsTr("Press keys")
                onRecorded: k => {
                    if (k === "") return;
                    const why = shortcuts.addApp(appChoice.value, k);
                    if (why !== "") win.say(why, true); else appChoice.value = "";
                }
            }
        }
    }

    component Heading: Text {      // smaller than the name of this whole piece
        topPadding: 14; bottomPadding: 2
        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.Bold; color: theme.dark
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }

    component ShortcutRow: Setting {
        required property var modelData
        title: modelData.label
        Row {
            spacing: 8
            Btn {
                visible: modelData.changed
                label: qsTr("Default")
                onClicked: shortcuts.reset(modelData.id)
            }
            KeyChip {
                keys: modelData.keys
                fixed: modelData.fixed
                onRecorded: k => {
                    if (k === "") { shortcuts.turnOff(modelData.id); return; }
                    const why = shortcuts.set(modelData.id, k);
                    if (why !== "") win.say(why, true);
                }
            }
        }
    }

    // The keys of a shortcut; click it and press new keys to change them.
    component KeyChip: Rectangle {
        id: chip
        property string keys: ""
        property bool fixed: false
        property bool recording: false
        signal recorded(string key)
        function start() { if (!fixed) { recording = true; forceActiveFocus(); } }

        implicitWidth: Math.max(150, label.implicitWidth + 26)
        implicitHeight: 34
        radius: theme.radiusControl
        color: recording ? theme.soft : fixed ? theme.subtle : (area.containsMouse ? theme.soft : theme.field)
        border.color: recording ? theme.accent : "transparent"
        border.width: 1.5
        Behavior on color { ColorAnimation { duration: theme.fast } }

        Text {
            id: label
            anchors.centerIn: parent
            text: chip.recording ? qsTr("Press the keys…") : chip.keys
            font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold
            color: chip.fixed ? theme.muted : theme.dark
        }
        MouseArea {
            id: area
            anchors.fill: parent
            enabled: !chip.fixed
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.start()
        }
        onActiveFocusChanged: if (!activeFocus) recording = false
        Keys.onPressed: e => {
            if (!chip.recording) return;
            e.accepted = true;
            if (e.modifiers === Qt.NoModifier && e.key === Qt.Key_Escape) { chip.recording = false; return; }
            if (e.modifiers === Qt.NoModifier && e.key === Qt.Key_Backspace) { chip.recording = false; chip.recorded(""); return; }
            const k = shortcuts.fromQt(e.key, e.modifiers);
            if (k === "") return;                       // only Super, Ctrl, Alt or Shift so far
            if (k === "?") { win.say(qsTr("Use Super, Ctrl or Alt together with this key."), true); return; }
            chip.recording = false;
            chip.recorded(k);
        }
    }
}
