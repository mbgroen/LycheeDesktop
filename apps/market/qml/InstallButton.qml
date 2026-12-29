import QtQuick
import "../../common/qml"

// What you can do with an app straight from a card: install it, or open it.
Item {
    id: root

    property string pkg: ""
    property string name: ""
    property bool primary: false       // the large button of the app of the week

    readonly property string state_: { win.tick; return pkg === "" ? "" : market.state(pkg) }
    readonly property bool busy: market.busy === pkg && pkg !== ""
    readonly property bool offers: !busy && (state_ === "open" || state_ === "install")
    readonly property string label: state_ === "open" ? qsTr("Open") : qsTr("Install")
    readonly property string spoken: (state_ === "open" ? qsTr("Open %1") : qsTr("Install %1")).arg(name)

    implicitWidth: busy || state_ === "installed" ? note.implicitWidth : (primary ? big.implicitWidth : small.width)
    implicitHeight: primary ? theme.heightControl : small.height

    function act() { if (state_ === "open") market.open(pkg); else market.install(pkg); }

    Btn {
        id: big
        visible: root.primary && root.offers
        primary: true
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
        visible: root.busy || root.state_ === "installed"
        anchors.verticalCenter: parent.verticalCenter
        text: root.busy ? market.progress + "%" : qsTr("Installed")
        font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: theme.dark
    }
}
