import QtQuick
import "../../common/qml"

// The Wi-Fi networks nearby (settings/wifi.py): click one to join it, with a field for the
// password of a new one. It looks for networks only while this page is open.
Column {
    id: root
    objectName: "wifiNearby"

    signal opened(Item entry)           // it got larger: the page brings it into view
    property string asking: ""          // the network with the password field open
    property string problem: ""         // why joining it did not work
    property bool all: false            // also the weaker ones
    property bool held: false           // the keyboard is in the list
    property var nets: []
    readonly property int few: 6
    readonly property var arcs: ["M8.5 16a5 5 0 0 1 7 0M12 19h.01", "M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0M12 19h.01",
                                 "M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0M2 9a15 15 0 0 1 20 0M12 19h.01"]

    width: parent ? parent.width : 400
    spacing: 2
    Accessible.role: Accessible.List
    Accessible.name: qsTr("Wi-Fi networks nearby")

    // While you are choosing or typing, no network changes its place and none is added: a list of
    // another length is made anew, without the password you were typing
    function take() {
        const now = Array.from(wifi.nearby);      // a copy: the list itself changes along
        if (!held && asking === "") { nets = now; return; }
        nets = nets.map(n => now.find(x => x.key === n.key) || Object.assign({}, n, { connected: false }));
    }
    function ask(key, why) { problem = why; asking = key; }
    function stop() { asking = ""; problem = ""; }
    onHeldChanged: if (!held) Qt.callLater(take)
    onAskingChanged: if (asking === "") Qt.callLater(take)

    Component.onCompleted: { wifi.watch(true); take(); }
    Component.onDestruction: wifi.watch(false)
    Connections {
        target: wifi
        function onChanged() { root.take(); }
        function onDone(t) { root.stop(); }
        function onRefused(key, why) { root.ask(key, why); root.Accessible.announce(why); }
    }

    Setting {
        visible: !wifi.on
        title: qsTr("Wi-Fi is off")
        Btn { objectName: "wifi-on"; label: qsTr("Turn on"); onClicked: wifi.turnOn() }
    }
    Text {
        visible: wifi.on
        width: parent.width; wrapMode: Text.WordWrap
        bottomPadding: 6
        text: root.nets.length === 0 ? qsTr("Looking for networks…") : qsTr("Choose a network to join it.")
        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
    }

    Repeater {
        model: !wifi.on ? 0 : root.all ? root.nets.length : Math.min(root.few, root.nets.length)
        Column {
            id: entry
            required property int index
            readonly property var net: root.nets[index] || ({ key: "", name: "", bars: 1, kind: "open", known: false, connected: false })
            readonly property bool joining: wifi.joining !== "" && wifi.joining === net.key
            readonly property bool open: root.asking !== "" && root.asking === net.key
            readonly property bool typing: open && (net.kind === "psk" || net.kind === "wep")
            readonly property string status: joining ? qsTr("Joining…") : net.connected ? qsTr("connected") : net.known ? qsTr("known") : ""
            width: root.width
            onHeightChanged: if (open) Qt.callLater(root.opened, entry)      // the field shows under it

            function pick() {
                if (net.connected || wifi.busy) return;
                if (open) { root.stop(); return; }
                if (net.known || net.kind === "open" || net.kind === "enterprise") { root.stop(); wifi.join(net.key, ""); }
                else root.ask(net.key, "");
            }

            Rectangle {
                id: row
                objectName: "wifi-row"
                width: parent.width
                height: Math.max(theme.heightField, name.implicitHeight + 20)
                radius: theme.radiusControl
                color: entry.net.connected || entry.open ? theme.soft : area.containsMouse ? theme.hover : "transparent"
                Behavior on color { ColorAnimation { duration: theme.fast } }

                activeFocusOnTab: true
                onActiveFocusChanged: root.held = activeFocus
                Accessible.role: Accessible.Button
                Accessible.name: [entry.net.name, entry.status, entry.net.kind === "open" ? qsTr("without a password") : qsTr("with a password"),
                                  [qsTr("weak signal"), qsTr("fair signal"), qsTr("strong signal")][entry.net.bars - 1]].filter(t => t).join(", ")
                Accessible.onPressAction: entry.pick()
                Keys.onSpacePressed: entry.pick()
                Keys.onReturnPressed: entry.pick()
                Keys.onEnterPressed: entry.pick()
                Keys.onEscapePressed: event => { if (entry.open) root.stop(); else event.accepted = false; }
                FocusRing { anchors.margins: 0 }

                Item {
                    id: strength
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20; height: 20
                    Icon { path: root.arcs[2]; size: 20; opacity: 0.25; visible: entry.net.bars < 3 }     // the unlit arcs
                    Icon { path: root.arcs[entry.net.bars - 1]; size: 20; color: entry.net.connected ? theme.dark : theme.ink }
                }
                Text {
                    id: name
                    anchors { left: strength.right; leftMargin: 12; right: side.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight; textFormat: Text.PlainText
                    text: entry.net.name
                    font.family: "Inter"; font.pixelSize: theme.textBody
                    font.weight: entry.net.connected ? Font.DemiBold : Font.Normal
                    color: entry.net.connected || entry.open ? theme.dark : theme.ink
                }
                Row {
                    id: side
                    anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    spacing: 10
                    Text {
                        visible: text !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        text: entry.status
                        font.family: "Inter"; font.pixelSize: theme.textHint
                        color: entry.net.connected || entry.open ? theme.dark : theme.muted
                    }
                    Icon {
                        opacity: entry.net.kind === "open" ? 0 : 1
                        anchors.verticalCenter: parent.verticalCenter
                        size: 17
                        color: entry.net.connected || entry.open ? theme.dark : theme.muted
                        path: "M7 11V8a5 5 0 0 1 10 0v3M6 11h12v9H6z"
                    }
                }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: entry.pick() }
            }

            // What went wrong, and the password of a new network
            Text {
                visible: entry.open && root.problem !== "" && !entry.joining
                x: 44; width: parent.width - 56
                wrapMode: Text.WordWrap
                topPadding: 8; bottomPadding: entry.typing ? 0 : 8
                text: root.problem
                font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.danger
            }
            Flow {
                visible: entry.typing
                x: 44; width: parent.width - 56
                spacing: 8
                topPadding: 8; bottomPadding: 10
                PageField {
                    id: pw
                    objectName: "wifi-password"
                    width: Math.min(300, parent.width)     // own
                    placeholderText: qsTr("Password")
                    echoMode: TextInput.Password
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                    readOnly: entry.joining
                    Accessible.name: qsTr("Password of %1").arg(entry.net.name)
                    Accessible.description: root.problem
                    onVisibleChanged: { text = ""; if (visible) forceActiveFocus(); }
                    onAccepted: joinBtn.clicked()
                    Keys.onEscapePressed: { root.stop(); row.forceActiveFocus(); }
                }
                Btn {
                    id: joinBtn
                    objectName: "wifi-join"
                    primary: true
                    opacity: wifi.busy || pw.text === "" ? 0.5 : 1
                    label: entry.joining ? qsTr("Joining…") : qsTr("Join")
                    onClicked: if (!wifi.busy && pw.text !== "") wifi.join(entry.net.key, pw.text)
                }
                Btn { label: qsTr("Cancel"); visible: !entry.joining; onClicked: { root.stop(); row.forceActiveFocus(); } }
            }
        }
    }
    Item {
        visible: wifi.on && !root.all && root.nets.length > root.few
        width: parent.width; height: more.height + 12
        SmallBtn { id: more; objectName: "wifi-more"; x: 8; y: 8; label: qsTr("More networks"); onClicked: root.all = true }
    }
}
