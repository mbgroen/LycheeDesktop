import QtQuick
import "../../common/qml"

// Firewall: one switch (firewall.py), and what stays reachable while it is on.
SettingsPage {
    id: page

    Component.onCompleted: firewall.refresh()

    Setting {
        id: wall
        readonly property var now: firewall.state
        readonly property bool blocked: now.other !== "" && !now.on && !now.failed   // somebody's own firewall
        title: qsTr("Firewall")
        hint: blocked ? qsTr("This computer already has a firewall that was set up outside Settings (%1). It stays as it is. To use this switch, turn that firewall off first.").arg(now.other)
              : now.failed ? qsTr("The firewall is turned on, but it did not start. Turn it off and on again.")
              : now.on && now.other !== "" ? qsTr("On. There is also a firewall that was set up outside Settings (%1): other computers only get in when both allow it.").arg(now.other)
              : now.on && now.open.length ? qsTr("On. Other computers can only reach what you turned on in Remote access: %1.").arg(now.open.map(o => o === "share" ? qsTr("shared folders") : o.toUpperCase()).join(", "))
              : now.on ? qsTr("On. Other computers cannot connect to this one. What you turn on in Remote access stays reachable.")
              : qsTr("Stops other computers from connecting to this one, except for what you turn on in Remote access.")
        Switch {
            objectName: "firewall"
            on: wall.now.on || wall.now.failed
            enabled: wall.now.known && !wall.blocked
            opacity: firewall.busy || !enabled ? 0.5 : 1
            onClicked: firewall.turn(!on)
        }
    }
    Setting {
        title: qsTr("What stays reachable")
        hint: qsTr("What you turn on in Remote access, printers and speakers. A server that you installed yourself cannot be reached while the firewall is on.")
        Btn {
            objectName: "toAccess"
            label: qsTr("Remote access")
            onClicked: win.openByKey("access", activeFocus)   // reached with the Tab key: the keyboard goes along
        }
    }
}
