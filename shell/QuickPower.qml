import QtQuick
import Quickshell

// The page behind "Turn off…" in the quick panel: sleep, log out, restart and turn off.
// What closes your apps asks once more, right under the row you clicked.
Column {
    id: root
    spacing: 8
    signal done()

    property string confirm: ""
    Component.onCompleted: Seat.look()
    function run(action) {
        root.done();
        Quickshell.execDetached(action.command);
    }

    Repeater {
        model: [
            { key: "logout", icon: Icons.logout, label: I18n.tr("Log out"),
              question: I18n.tr("Log out? Open apps will be closed."), command: ["labwc", "--exit"] },
            { key: "restart", icon: Icons.restart, label: I18n.tr("Restart"),
              question: I18n.tr("Restart the Pi?"), command: ["systemctl", "reboot"] },
            { key: "poweroff", icon: Icons.power, label: I18n.tr("Turn off"),
              question: I18n.tr("Turn the Pi off? Only unplug the power after that."),
              command: ["systemctl", "poweroff"] }
        ]
        Column {
            id: action
            required property var modelData
            width: root.width
            spacing: 6
            PanelRow {
                width: parent.width
                block: true
                icon: action.modelData.icon
                iconColor: Theme.accentDark
                title: action.modelData.label
                onClicked: {
                    if (action.modelData.sleep) root.run(action.modelData);
                    else root.confirm = root.confirm === action.modelData.key ? "" : action.modelData.key;
                }
            }
            PanelQuestion {
                visible: root.confirm === action.modelData.key
                width: parent.width
                warning: action.modelData.key === "logout" ? "" : Seat.stillHere
                warningText: Seat.whatCloses
                text: action.modelData.question
                yes: action.modelData.label
                onRefused: root.confirm = ""
                onAccepted: root.run(action.modelData)
            }
        }
    }
}
