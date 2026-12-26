import QtQuick
import Quickshell

// The page Remote of the quick panel: SSH, VNC and Raspberry Pi Connect, and the
// name and address of this computer with a QR code for a phone or tablet.
Column {
    id: root
    spacing: 8

    property string confirm: ""      // "ssh" or "vnc", waiting for "yes, turn off"

    Repeater {
        model: [
            { key: "ssh", title: "SSH", text: I18n.tr("Log in from a terminal"), on: Remote.ssh, show: true },
            { key: "vnc", title: "VNC", text: I18n.tr("See the desktop from another computer"), on: Remote.vnc, show: true },
            { key: "connect", title: "Raspberry Pi Connect",
              text: !Remote.connect ? I18n.tr("Over the internet, also outside your home network")
                    : Remote.connectSignedIn ? I18n.tr("On and signed in") : I18n.tr("On, but not signed in yet"),
              on: Remote.connect, show: Remote.connectInstalled }
        ]
        Column {
            id: service
            required property var modelData
            visible: modelData.show
            width: root.width
            spacing: 6

            PanelSwitch {
                width: parent.width
                title: service.modelData.title
                detail: service.modelData.text
                on: service.modelData.on
                busy: !!Remote.busy[service.modelData.key]
                onClicked: {
                    const k = service.modelData.key;
                    // Turning SSH or VNC off may cut off someone who uses it right now: ask first.
                    if (on && k !== "connect") root.confirm = k;
                    else Remote.set(k, !on);
                }
            }
            PanelQuestion {
                visible: root.confirm === service.modelData.key
                width: parent.width
                text: I18n.tr("Turn %1 off? Whoever is connected over %1 now is disconnected.").arg(service.modelData.title)
                onRefused: root.confirm = ""
                onAccepted: { Remote.set(root.confirm, false); root.confirm = ""; }
            }
            Btn {      // Connect is on but not signed in yet
                visible: service.modelData.key === "connect" && Remote.connect && !Remote.connectSignedIn
                small: true
                label: I18n.tr("Sign in in the browser…")
                onClicked: Remote.signIn()
            }
        }
    }

    // Name and address; a click copies them
    Item {
        width: parent.width
        height: Math.max(addr.implicitHeight, qrBox.visible ? qrBox.height : 0) + 12
        Column {
            id: addr
            y: 6
            width: qrBox.visible ? qrBox.x - 8 : parent.width
            Repeater {
                model: [
                    [I18n.tr("Name"), Remote.hostname ? Remote.hostname + ".local" : "–"],
                    [I18n.tr("IP address"), Remote.ip || I18n.tr("no network")],
                    [I18n.tr("User"), Remote.user]
                ]
                Item {
                    id: fact
                    required property var modelData
                    function copy() { Quickshell.clipboardText = modelData[1]; }
                    width: addr.width; height: both.implicitHeight + 8
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.join(", ")
                    Accessible.onPressAction: copy()
                    Keys.onSpacePressed: copy()
                    Keys.onReturnPressed: copy()
                    FocusRing { radius: Theme.radiusSmall }
                    Column {
                        id: both
                        x: 8; y: 4
                        width: parent.width - 8
                        Text { text: fact.modelData[0]; color: Theme.inkMuted; font { family: Theme.font; pixelSize: Theme.textSmall } }
                        Text {
                            width: parent.width; elide: Text.ElideRight
                            text: fact.modelData[1]; color: Theme.ink
                            font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.DemiBold }
                        }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: fact.copy() }
                }
            }
        }
        Column {
            id: qrBox
            visible: Remote.qrText !== "" && Remote.qrVersion > 0
            anchors.right: parent.right
            y: 6
            spacing: 4
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 120; height: 120
                source: Remote.qrVersion > 0 ? "file://" + Remote.qrFile + "?v=" + Remote.qrVersion : ""
                sourceSize: Qt.size(240, 240)
                cache: false
                smooth: false
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Remote.qrLabel
                color: Theme.inkMuted
                font { family: Theme.font; pixelSize: Theme.textSmall }
            }
        }
    }
}
