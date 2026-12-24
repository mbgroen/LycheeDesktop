import QtQuick

// A message at the bottom of the window, gone after a few seconds: toast.say(text, bad)
Rectangle {
    id: root
    property bool bad: false
    function say(text, bad) { label.text = text; root.bad = bad === true; opacity = 1; timer.restart(); Accessible.announce(text); }

    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 32 }
    width: Math.min(label.implicitWidth + 36, parent.width - 80)
    height: label.implicitHeight + 20
    radius: 14
    color: bad ? "#8E1F3B" : theme.toast
    opacity: 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 200 } }
    Text {
        id: label
        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.parent.width - 116)
        wrapMode: Text.WordWrap
        font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: "white"
    }
    Timer { id: timer; interval: 8000; onTriggered: root.opacity = 0 }
}
