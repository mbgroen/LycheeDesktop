import QtQuick
import Quickshell

// The page behind "Turn off…" in the quick panel: sleep, log out, restart and turn off.
// What closes your apps asks once more, right under the row you clicked.
Column {
    id: root
    spacing: 8
    signal done()

    property string confirm: ""
    function run(action) {
        root.done();
        if (action.sleep) ShellState.sleepRequested();
        else Quickshell.execDetached(action.command);
    }

    Repeater {
        model: [
            { key: "sleep", icon: Icons.sleep, label: I18n.tr("Sleep"), sleep: true },       // at once: nothing closes
            { key: "logout", icon: Icons.logout, label: I18n.tr("Log out"), password: true,
              question: I18n.tr("Log out? Open apps will be closed."), command: ["labwc", "--exit"] },
            { key: "restart", icon: Icons.restart, label: I18n.tr("Restart"),
              question: I18n.tr("Restart the computer?"), command: ["systemctl", "reboot"] },
            { key: "poweroff", icon: Icons.power, label: I18n.tr("Turn off"),
              question: Computer.battery ? I18n.tr("Turn the computer off?") : I18n.tr("Turn the computer off? Only unplug the power after that."),
              command: ["systemctl", "poweroff"] }
        ].filter(a => (!a.password || !Computer.stick) && (!a.sleep || Computer.canSleep))   // nobody knows the password of the installer's stick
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
                text: action.modelData.question ?? ""
                yes: action.modelData.label
                onRefused: root.confirm = ""
                onAccepted: root.run(action.modelData)
            }
        }
    }
}
