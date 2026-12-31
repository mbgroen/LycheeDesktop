import QtQuick
import "../../common/qml"

// Where Settings starts: this Pi, what needs attention (only when there is something), and how the
// things you change most are set now. A click on one of those opens its page. No switches here:
// those are in the quick panel.
SettingsPage {
    id: page

    property bool ready: false     // the window shows first, then the rest is read
    readonly property var about: overview.state

    function refresh() {
        overview.refresh();
        lookAgain();
        sharing.refresh();
        ready = true;
    }
    // Something may have changed elsewhere, for example in the quick panel. This takes a fifth of a second,
    // so only then (the window has just read it when it opens), and after the window has come forward.
    function comeBack() { system.refresh(); network.refresh(); refresh(); }
    function lookAgain() { wifi.refresh(); bluetooth.refresh(); sound.refresh(); }
    Timer { interval: 50; running: true; onTriggered: page.refresh() }
    Timer { interval: 5000; repeat: true; running: page.ready && win.active; onTriggered: page.lookAgain() }
    Connections { target: win; function onActiveChanged() { if (win.active && page.ready) back.restart(); } }

    Timer { id: back; interval: 400; onTriggered: page.comeBack() }

    // ---- what needs attention: title, text, and what the button says and does ----------------
    readonly property var needs: {
        const s = about, list = [];
        if (s.power === "now")
            list.push({ key: "power", title: qsTr("Too little power"), text: qsTr("The power supply is not giving enough power now, so the Pi may stall or damage files. Use the official Raspberry Pi power supply (27 W for the Pi 5, 15 W for the Pi 4) and a short cable.") });
        else if (s.power === "earlier")
            list.push({ key: "power", title: qsTr("Briefly too little power"), text: qsTr("Since it started, the Pi had too little power for a moment. If that happens more often, use the official Raspberry Pi power supply or unplug heavy USB devices.") });
        if (s.hot)
            list.push({ key: "heat", title: qsTr("Too hot: the Pi slows down"), text: qsTr("The Pi is %1 °C and works more slowly to cool down. Give it some air, or use a cooler or a case with a fan.").arg(s.temp) });
        if (s.full)
            list.push({ key: "disk", title: qsTr("The disk is almost full"), text: s.space,
                        button: win.apps.find(a => a.app === "drives").label, act: () => defaults.openApp("drives") });
        if (s.updates > 0)
            list.push({ key: "updates", title: qsTr("Updates ready: %1").arg(s.updates), text: s.lychee ? qsTr("A new version of Lychee is among them.") : "",
                        button: qsTr("View"), act: () => defaults.openUpdates() });
        return list;
    }

    // ---- how things are set now ---------------------------------------------------------------
    readonly property string networkNow: {
        const near = wifi.nearby.find(n => n.connected);
        if (network.devices.some(d => !d.wifi)) return qsTr("Network cable");
        const known = network.devices.find(d => d.wifi);
        return near ? near.name : known ? known.connection : qsTr("Not connected");
    }
    readonly property string bluetoothNow: !bluetooth.state.on ? qsTr("Off")
        : bluetooth.state.paired.filter(d => d.connected).map(d => d.name).join(", ") || qsTr("Not connected")
    readonly property string soundNow: {
        const out = sound.state.output;
        if (!out.label) return qsTr("Not connected");
        return out.label + " · " + (out.muted ? qsTr("Muted") : Math.round(out.volume * 100) + "%");
    }
    readonly property string lookNow: look.name + " · " + ({ light: qsTr("Light"), dark: qsTr("Dark"), auto: qsTr("Automatic") }[look.mode] ?? "")
    readonly property string accessNow: [system.state.ssh ? "SSH" : "", system.state.vnc ? "VNC" : "",
        sharing.state.on ? qsTr("shared folders") : ""].filter(t => t).join(", ") || qsTr("Off")
    readonly property var now: [
        { key: "network", value: networkNow },
        { key: "bluetooth", value: bluetoothNow, hidden: !bluetooth.state.available },
        { key: "sound", value: soundNow },
        { key: "appearance", value: lookNow },
        { key: "access", value: accessNow }
    ]

    // ---- this Pi -------------------------------------------------------------------------------
    Item {
        width: parent.width
        height: Math.max(tile.height, facts.height)
        IconTile {
            id: tile
            anchors.verticalCenter: parent.verticalCenter
            size: 48
            path: win.categories[win.categories.length - 1].icon
            tint: win.categories[win.categories.length - 1].tint
        }
        Column {
            id: facts
            objectName: "facts"
            anchors { left: tile.right; leftMargin: 14; right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 2
            Accessible.role: Accessible.StaticText
            Accessible.name: [system.state.hostname, page.about.about, fresh.visible ? fresh.text : ""].filter(t => t).join(". ")
            Text {
                width: parent.width
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: system.state.hostname
                font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: page.about.about || " "
                font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
            }
            Text {
                id: fresh
                visible: page.about.updates === 0
                width: parent.width
                wrapMode: Text.WordWrap
                text: qsTr("Everything is up to date.")
                font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.ok
            }
        }
    }

    PartHeading { visible: page.needs.length > 0; text: qsTr("Needs attention"); bottomPadding: 8 }
    Column {
        visible: page.needs.length > 0
        width: parent.width
        spacing: 8
        Repeater {
            model: page.needs
            delegate: Rectangle {
                id: need
                required property var modelData
                objectName: "need-" + modelData.key
                width: parent.width
                height: Math.max(words.height, action.visible ? action.height : 0) + 22
                radius: theme.radiusCard
                color: theme.warnSoft
                border.width: theme.highContrast ? 1 : 0
                border.color: theme.warn
                Column {
                    id: words
                    anchors { left: parent.left; leftMargin: 14; right: action.visible ? action.left : parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    Accessible.role: Accessible.StaticText
                    Accessible.name: need.modelData.title + (need.modelData.text ? ". " + need.modelData.text : "")
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: need.modelData.title
                        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
                    }
                    Text {
                        visible: text !== ""
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: need.modelData.text
                        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
                    }
                }
                Btn {
                    id: action
                    objectName: "act-" + need.modelData.key
                    visible: !!need.modelData.button
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    primary: true
                    label: need.modelData.button ?? ""
                    onClicked: need.modelData.act()
                }
            }
        }
    }

    PartHeading { text: qsTr("Current settings"); bottomPadding: 4 }
    Repeater {
        model: page.now.length          // a number: a new value does not make the rows again, so the keyboard stays
        delegate: Rectangle {
            id: row
            required property int index
            readonly property var entry: page.now[index]
            readonly property var about: win.pageWith(entry.key)
            readonly property string value: page.ready ? entry.value : ""
            objectName: "now-" + entry.key
            visible: !entry.hidden
            width: parent.width
            height: Math.round(48 * Math.max(1, theme.textScale))
            color: "transparent"
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: about.label + ", " + value
            Accessible.onPressAction: win.openByKey(entry.key, true)
            Keys.onSpacePressed: win.openByKey(entry.key, true)
            Keys.onReturnPressed: win.openByKey(entry.key, true)
            Keys.onEnterPressed: win.openByKey(entry.key, true)

            Rectangle {
                anchors { fill: parent; topMargin: 3; bottomMargin: 4 }
                radius: theme.radiusControl
                color: area.containsMouse ? theme.field : "transparent"
                Behavior on color { ColorAnimation { duration: theme.fast } }
            }
            FocusRing { anchors.margins: 0 }
            IconTile {
                id: icon
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                path: row.about.icon
                tint: win.categories.find(c => c.pages.some(p => p.key === row.entry.key)).tint
            }
            Text {
                id: name
                anchors { left: icon.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                width: Math.min(implicitWidth, row.width * 0.55)
                elide: Text.ElideRight
                text: row.about.label
                font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
            }
            Text {
                anchors { left: name.right; leftMargin: 12; right: arrow.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
                textFormat: Text.PlainText        // the name of a network or a device
                text: row.value
                font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
            }
            Icon { id: arrow; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } size: 14; color: theme.faint; path: "M9 5l7 7-7 7" }
            Rectangle { visible: row.index < page.now.length - 1; anchors.bottom: parent.bottom; width: parent.width; height: 1; color: theme.line }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.openByKey(row.entry.key, false) }
        }
    }
}
