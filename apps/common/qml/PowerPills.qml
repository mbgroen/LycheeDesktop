import QtQuick

// Restart and turn off, before anyone is logged in. Both ask once more.
Row {
    id: root
    signal chosen(string what)          // "restart" or "shutdown"
    property string asking: ""
    property string warning: ""         // what happens to who is still logged in; then there is more time to read
    spacing: 10
    function ask(what) {
        if (asking === what) { asking = ""; chosen(what); return; }
        asking = what;
        forget.restart();
        Accessible.announce((what === "restart" ? qsTr("Restart?") : qsTr("Turn off?")) + " " + warning);
    }
    Timer { id: forget; interval: root.warning ? 10000 : 4000; onTriggered: root.asking = "" }

    Pill {
        icon: "M4 12a8 8 0 1 0 2.3-5.7M4 4v4h4"
        warn: root.asking === "restart"
        label: warn ? qsTr("Restart?") : ""
        name: label || qsTr("Restart")
        onClicked: root.ask("restart")
    }
    Pill {
        icon: "M12 3v8M7.5 6.5a7 7 0 1 0 9 0"
        warn: root.asking === "shutdown"
        label: warn ? qsTr("Turn off?") : ""
        name: label || qsTr("Turn off")
        onClicked: root.ask("shutdown")
    }
}
