import QtQuick
import "../../common/qml"

// What you can do with an app straight from a card: install it, take it out of the queue again, or open it.
Item {
    id: root

    property string pkg: ""             // what the card is for
    readonly property string it: { win.tick; market.queue; return pkg === "" ? "" : market.face(pkg) }    // which of its two sources
    property string name: ""
    property bool primary: false       // the large button of the app of the week

    readonly property string state_: { win.tick; return it === "" ? "" : market.state(it) }
    readonly property string turn: { market.queue; return it === "" ? "" : market.turn(it) }
    readonly property bool busy: turn === "running" || (market.busy === it && it !== "")
    readonly property bool waits: turn === "waiting"
    readonly property bool offers: !busy && (waits || state_ === "open" || state_ === "install")
    readonly property bool again: turn === "failed" && state_ === "install"
    readonly property string label: waits ? qsTr("Waiting") : again ? qsTr("Try again") : state_ === "open" ? qsTr("Open") : qsTr("Install")
    readonly property string spoken: (waits ? qsTr("%1 is waiting. Take it out of the queue") : again ? qsTr("Try again: %1")
                                      : state_ === "open" ? qsTr("Open %1") : qsTr("Install %1")).arg(name)

    implicitWidth: !offers ? note.implicitWidth : (primary ? big.implicitWidth : small.width)
    implicitHeight: primary ? theme.heightControl : small.height

    function act() {
        if (waits) market.cancel(it);
        else if (state_ === "open") market.open(it);
        else if (market.tellsFirst(it)) win.open = it;      // it takes much more than it says here
        else market.install(it);
    }

    Btn {
        id: big
        visible: root.primary && root.offers
        primary: !root.waits
        icon: root.waits ? win.clock : ""
        label: root.label
        Accessible.name: root.spoken
        onClicked: root.act()
    }
    SmallBtn {
        id: small
        visible: !root.primary && root.offers
        label: root.label
        Accessible.name: root.spoken
        onClicked: root.act()
    }
    Text {
        id: note
        visible: root.busy || (root.state_ === "installed" && !root.waits)
        anchors.verticalCenter: parent.verticalCenter
        text: root.busy ? market.progress + "%" : qsTr("Installed")
        font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: theme.dark
    }
}
