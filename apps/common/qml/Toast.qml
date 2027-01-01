import QtQuick

// A message at the bottom of the window, gone after a few seconds: toast.say(text, bad, action). With an action
// ({ label, run }) it has a button for it, such as Undo, and it stays a little longer.
Rectangle {
    id: root
    property bool bad: false
    property var action: null
    function say(text, bad, action) {
        label.text = text; root.bad = bad === true; root.action = action ?? null; opacity = 1; timer.restart();
        Accessible.announce(text);
    }

    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 32 }
    width: Math.min(label.implicitWidth + 36 + extra, parent.width - 80)
    readonly property int extra: action ? button.width + 14 : 0
    height: Math.max(label.implicitHeight + 20, action ? button.height + 12 : 0)
    radius: theme.radiusCard
    color: bad ? theme.alarm : theme.toast
    opacity: 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: theme.normal } }
    Text {
        id: label
        x: 18
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, root.parent.width - 116 - root.extra)
        wrapMode: Text.WordWrap
        font.family: "Inter"; font.pixelSize: theme.textBody; color: "white"
    }
    SmallBtn {
        id: button
        objectName: "toastAction"
        visible: root.action !== null
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        label: root.action?.label ?? ""
        onClicked: { const a = root.action; root.action = null; root.opacity = 0; a.run(); }
    }
    // It waits while the pointer or the keyboard is on its button
    HoverHandler { id: over }
    Timer { id: timer; interval: root.action ? 15000 : 8000; onTriggered: if (over.hovered || button.activeFocus) restart(); else root.opacity = 0 }
}
