import QtQuick
import "file:///usr/share/lychee/shell" as Lychee

// What you see while Lychee is copied to the disk: the landscape of the theme and, one
// after another, what comes next. Calamares calls onActivate and onLeave.
Item {
    id: root
    function onActivate() { change.running = true; }
    function onLeave() { change.running = false; }

    readonly property bool dutch: Qt.locale().name.startsWith("nl")
    readonly property var texts: dutch ? [
        ["Lychee komt op je computer", "Dit duurt een paar minuten. Je hebt er geen internet voor nodig."],
        ["Daarna start je opnieuw op", "Startte je van een USB-stick of dvd? Haal die eruit als het scherm zwart wordt."],
        ["Setup helpt je op weg", "Je kiest je taal, toetsenbord, wifi en thema, en maakt je eigen account."]
    ] : [
        ["Lychee is coming to your computer", "This takes a few minutes. It needs no internet."],
        ["Then you restart", "Did you start from a USB stick or DVD? Take it out when the screen goes black."],
        ["Setup helps you on your way", "You choose your language, keyboard, Wi-Fi and theme, and make your own account."]
    ]
    property int page: 0
    Timer { id: change; interval: 12000; repeat: true; onTriggered: root.page = (root.page + 1) % root.texts.length }

    Lychee.Landscape { anchors.fill: parent; colors: (@COLOURS@) }
    Column {
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 36 }
        spacing: 8
        Text {
            width: parent.width; wrapMode: Text.WordWrap
            text: root.texts[root.page][0]
            color: "@INK@"; font { family: "Inter"; pixelSize: 26; weight: Font.DemiBold }
        }
        Text {
            width: parent.width; wrapMode: Text.WordWrap
            text: root.texts[root.page][1]
            color: "@INK@"; font { family: "Inter"; pixelSize: 15 }
        }
    }
}
