import QtQuick

// Keys on the screen for a password, on the lock screen and the login screen:
// the on-screen keyboard of the desktop cannot come above those. Every ASCII
// character is on it. It knows nothing of the shell or the theme, because the
// login screen (apps/greeter) uses it too: colours and texts come from outside.
Rectangle {
    id: root

    property color ink: "#221C2B"
    property color keyColor: "#FFFFFF"
    property color accent: "#B8304F"
    property var names: ({ shift: "Shift", back: "Backspace", space: "Space", enter: "Enter" })
    signal typed(string text)
    signal erased()
    signal entered()

    property bool shift: false
    property bool symbols: false
    readonly property var rows: symbols
        ? [["1","2","3","4","5","6","7","8","9","0"], ["!","@","#","$","%","^","&","*","(",")"],
           ["-","_","=","+","[","]","{","}","\\","|"], [";",":","'","\"",",",".","<",">","/","?","`","~"]]
        : [["1","2","3","4","5","6","7","8","9","0"], ["q","w","e","r","t","y","u","i","o","p"],
           ["a","s","d","f","g","h","j","k","l"], ["z","x","c","v","b","n","m",",",".","-"]]

    width: 640
    height: 5 * 46 + 4 * 6 + 24
    radius: 24                    // own: it knows nothing of the theme

    MouseArea { anchors.fill: parent }   // a click between the keys does nothing

    component Key: Rectangle {
        id: key
        property string label: ""
        property string name: label
        property bool lit: false
        signal pressed()
        height: 46
        width: 54
        radius: 10                // own
        color: area.pressed || lit ? root.accent : root.keyColor
        Accessible.role: Accessible.Button
        Accessible.name: name
        Accessible.onPressAction: pressed()
        Text {
            anchors.centerIn: parent
            text: key.label
            font { family: "Inter"; pixelSize: 17; weight: Font.Medium }   // own
            color: area.pressed || key.lit ? "white" : root.ink
        }
        MouseArea { id: area; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: key.pressed() }
    }

    Column {
        anchors.centerIn: parent
        spacing: 6
        Repeater {
            model: root.rows
            Row {
                id: row
                required property var modelData
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6
                Repeater {
                    model: row.modelData
                    Key {
                        required property string modelData
                        width: row.modelData.length > 10 ? 45 : 54
                        label: root.shift ? modelData.toUpperCase() : modelData
                        onPressed: { root.typed(label); root.shift = false; }
                    }
                }
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6
            Key { width: 74; label: "⇧"; name: root.names.shift; lit: root.shift; visible: !root.symbols; onPressed: root.shift = !root.shift }
            Key { width: 74; label: root.symbols ? "abc" : "#+="; onPressed: { root.symbols = !root.symbols; root.shift = false; } }
            Key { width: 230; name: root.names.space; onPressed: root.typed(" ") }
            Key { width: 74; label: "⌫"; name: root.names.back; onPressed: root.erased() }
            Key { width: 74; label: "↵"; name: root.names.enter; onPressed: root.entered() }
        }
    }
}
