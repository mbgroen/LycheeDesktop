import QtQuick
import QtQuick.Shapes
import QtQuick.Window
import QtQuick.Controls.Basic
import "../../common/qml"
import "../../../shell" as Shell

// The login screen: the landscape of the last theme, the time, and a card to
// log in. Bottom left the language, bottom right restart and turn off.
Window {
    id: win
    visible: true
    visibility: demo ? Window.Windowed : Window.FullScreen
    width: 1280; height: 800
    title: qsTr("Log in")
    color: colors.sky3

    readonly property color ink: colors.ink
    readonly property color muted: colors.muted
    readonly property color card: colors.card
    readonly property var loc: Qt.locale(greeter.language.split(".")[0])
    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: win.now = new Date() }

    // ---- the landscape (as the desktop draws it) ---------------------------
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: colors.sky1 }
            GradientStop { position: 0.55; color: colors.sky2 }
            GradientStop { position: 1.0; color: colors.sky3 }
        }
    }
    Item {
        id: scene
        readonly property real fill: Math.max(win.width / 1440, win.height / 900)
        width: 1440; height: 900
        x: (win.width - 1440 * fill) / 2
        y: win.height - 900 * fill
        transform: Scale { xScale: scene.fill; yScale: scene.fill }
        Repeater {   // at night: stars (the same sky as the desktop)
            model: {
                if (!colors.night) return [];
                let seed = 7, out = [];
                const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
                while (out.length < 90) {
                    const x = rnd() * 1440, y = rnd() * 520, s = rnd();
                    if (Math.hypot(x - 1040, y - 330) < 170) continue;
                    out.push({ x: x, y: y, size: s < 0.85 ? 2 : 3, glow: 0.35 + rnd() * 0.65 });
                }
                return out;
            }
            Rectangle {
                required property var modelData
                x: modelData.x; y: modelData.y
                width: modelData.size; height: modelData.size; radius: modelData.size / 2
                color: "#FFFFFF"; opacity: modelData.glow
            }
        }
        Repeater {   // a soft glow around the moon
            model: colors.night ? [150, 128, 108, 94] : []
            Rectangle {
                required property int modelData
                x: 1040 - modelData; y: 330 - modelData; width: 2 * modelData; height: 2 * modelData; radius: modelData
                color: colors.sun; opacity: 0.035
            }
        }
        Rectangle {   // the sun, or a smaller moon at night
            readonly property real r: colors.night ? 80 : 120
            x: 1040 - r; y: 330 - r; width: 2 * r; height: 2 * r; radius: r; color: colors.sun
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeWidth: -1; fillColor: colors.hill1; PathSvg { path: "M0 560 C240 470 420 520 640 480 S1080 400 1440 470 V900 H0 Z" } }
            ShapePath { strokeWidth: -1; fillColor: colors.hill2; PathSvg { path: "M0 650 C300 580 520 640 760 600 S1200 540 1440 600 V900 H0 Z" } }
            ShapePath { strokeWidth: -1; fillColor: colors.hill3; PathSvg { path: "M0 760 C260 700 560 760 860 720 S1240 680 1440 720 V900 H0 Z" } }
        }
    }

    // ---- the time -----------------------------------------------------------
    Column {
        visible: !keys.visible || y + height < card.y    // no room on a low screen
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.height * 0.1
        spacing: 2
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: win.now.toLocaleTimeString(win.loc, "HH:mm")
            font.family: "Inter"; font.pixelSize: 76; font.weight: Font.Bold; color: win.ink
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: { const d = win.now.toLocaleDateString(win.loc, "dddd d MMMM"); return d.charAt(0).toUpperCase() + d.slice(1); }
            font.family: "Inter"; font.pixelSize: 20; font.weight: Font.Medium; color: win.ink
        }
    }

    // ---- logging in ---------------------------------------------------------
    Rectangle {
        id: card
        anchors.centerIn: parent
        anchors.verticalCenterOffset: keys.visible ? Math.min(40, win.height / 2 - 80 - keys.height - 20 - height / 2) : 40   // above the keys
        width: 380
        height: cardCol.implicitHeight + 56
        radius: 26
        color: Qt.rgba(win.card.r, win.card.g, win.card.b, 0.92)

        Column {
            id: cardCol
            anchors.centerIn: parent
            width: parent.width - 56
            spacing: 14

            Rectangle {   // the first letter of the name
                anchors.horizontalCenter: parent.horizontalCenter
                width: 76; height: 76; radius: 38
                color: colors.soft
                Text {
                    anchors.centerIn: parent
                    text: greeter.user.charAt(0).toUpperCase()
                    font.family: "Inter"; font.pixelSize: 32; font.weight: Font.Bold; color: colors.dark
                }
            }
            Row {   // the name, or a choice when there are more people
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                Repeater {
                    model: greeter.users
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool chosen: modelData.name === greeter.user
                        visible: chosen || greeter.users.length > 1
                        width: nameText.implicitWidth + (greeter.users.length > 1 ? 24 : 0)
                        height: 32; radius: 16
                        color: chosen && greeter.users.length > 1 ? colors.soft : "transparent"
                        Text {
                            id: nameText
                            anchors.centerIn: parent
                            text: modelData.label
                            font.family: "Inter"; font.pixelSize: 18; font.weight: Font.DemiBold
                            color: chosen ? win.ink : win.muted
                        }
                        MouseArea { anchors.fill: parent; enabled: greeter.users.length > 1; cursorShape: Qt.PointingHandCursor
                                    onClicked: { greeter.chooseUser(modelData.name); password.forceActiveFocus(); } }
                    }
                }
            }
            Row {
                width: parent.width
                spacing: 8
                TextField {
                    id: password
                    width: parent.width - 52
                    height: 44
                    focus: true
                    echoMode: TextInput.Password
                    enabled: !greeter.busy
                    placeholderText: qsTr("Password")
                    Accessible.name: placeholderText
                    color: win.ink
                    placeholderTextColor: win.muted
                    font.family: "Inter"; font.pixelSize: 15
                    leftPadding: 16
                    background: Rectangle { radius: 14; color: colors.field; border.width: 2; border.color: password.activeFocus ? colors.accent : "transparent" }
                    onAccepted: go()
                    onTextChanged: problem.text = ""
                    function go() { if (text !== "") greeter.logIn(text); }
                    Component.onCompleted: forceActiveFocus()
                }
                Rectangle {
                    width: 44; height: 44; radius: 22
                    color: goArea.containsMouse ? colors.deep : colors.accent
                    opacity: greeter.busy ? 0.6 : 1
                    Icon { anchors.centerIn: parent; path: "M5 12h14M13 6l6 6-6 6"; color: "white"; size: 20; stroke: 2.2 }
                    MouseArea { id: goArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: password.go() }
                }
            }
            Text {
                id: problem
                width: parent.width
                visible: text !== ""
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                font.family: "Inter"; font.pixelSize: 13; color: colors.dark
            }
            Text {
                visible: greeter.busy
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("One moment…")
                font.family: "Inter"; font.pixelSize: 13; color: win.muted
            }
        }
        Connections {
            target: greeter
            function onFailed(t) { problem.text = t; password.text = ""; password.forceActiveFocus(); shake.restart(); }
        }
        SequentialAnimation {
            id: shake
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: -10; duration: 50 }
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 10; duration: 80 }
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 0; duration: 50 }
        }
    }

    // ---- the bottom row: language, name of the Pi, power ---------------------
    component Pill: Rectangle {
        id: pill
        property string label: ""
        property string icon: ""
        property bool warn: false
        property string name: label
        Accessible.role: Accessible.Button
        Accessible.name: name
        Accessible.onPressAction: clicked()
        signal clicked()
        height: 40; radius: 20
        width: pillRow.implicitWidth + 28
        color: warn ? colors.accent : (pillArea.containsMouse ? win.card : Qt.rgba(win.card.r, win.card.g, win.card.b, 0.8))
        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 8
            Icon { visible: pill.icon !== ""; path: pill.icon; size: 17; color: pill.warn ? "white" : win.ink; anchors.verticalCenter: parent.verticalCenter }
            Text { visible: pill.label !== ""; text: pill.label; anchors.verticalCenter: parent.verticalCenter
                   font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold; color: pill.warn ? "white" : win.ink }
        }
        MouseArea { id: pillArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    Pill {
        id: langPill
        anchors { left: parent.left; bottom: parent.bottom; margins: 24 }
        icon: "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3.5 9h17M3.5 15h17M12 3c2.5 2.5 3.5 5.5 3.5 9s-1 6.5-3.5 9c-2.5-2.5-3.5-5.5-3.5-9s1-6.5 3.5-9z"
        label: (greeter.languages.find(l => l.value === greeter.language) || { label: greeter.language }).label
        visible: greeter.languages.length > 0
        onClicked: langMenu.visible = !langMenu.visible
    }
    // Keys on the screen, for who has no keyboard at hand
    Pill {
        anchors { left: langPill.visible ? langPill.right : parent.left; bottom: parent.bottom; bottomMargin: 24; leftMargin: langPill.visible ? 10 : 24 }
        icon: "M4 6h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1zM7 10h.01M11 10h.01M15 10h.01M8 14h8"
        name: qsTr("On-screen keyboard")
        warn: keys.visible
        onClicked: { keys.visible = !keys.visible; password.forceActiveFocus(); }
    }
    Shell.ScreenKeys {
        id: keys
        visible: Qt.application.arguments.includes("--keys")   // for the test pictures
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 80 }
        color: colors.field
        ink: win.ink
        keyColor: win.card
        accent: colors.accent
        names: ({ shift: qsTr("Shift"), back: qsTr("Erase"), space: qsTr("Space"), enter: qsTr("Log in") })
        onTyped: t => { if (!greeter.busy) password.insert(password.cursorPosition, t); }
        onErased: if (!greeter.busy) password.remove(password.cursorPosition - 1, password.cursorPosition)
        onEntered: password.go()
    }
    Rectangle {
        id: langMenu
        visible: false
        anchors { left: langPill.left; bottom: langPill.top; bottomMargin: 8 }
        width: 260
        height: langCol.implicitHeight + 12
        radius: 16
        color: win.card
        Column {
            id: langCol
            anchors.centerIn: parent
            width: parent.width - 12
            Repeater {
                model: greeter.languages
                delegate: Rectangle {
                    required property var modelData
                    width: langCol.width; height: 36; radius: 10
                    color: modelData.value === greeter.language ? colors.soft : (la.containsMouse ? colors.field : "transparent")
                    Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: modelData.label
                           font.family: "Inter"; font.pixelSize: 13; color: win.ink }
                    MouseArea { id: la; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { greeter.chooseLanguage(modelData.value); langMenu.visible = false; password.forceActiveFocus(); } }
                }
            }
        }
    }
    Rectangle {   // the name of this Pi on the network
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 24 }
        height: 40; radius: 20
        width: hostRow.implicitWidth + 32
        color: Qt.rgba(1, 1, 1, 0.16)
        border.color: Qt.rgba(1, 1, 1, 0.28)
        Row {
            id: hostRow
            anchors.centerIn: parent
            spacing: 9
            Rectangle {   // a small Pi board
                width: 22; height: 22; radius: 7
                anchors.verticalCenter: parent.verticalCenter
                color: Qt.rgba(1, 1, 1, 0.9)
                Icon { anchors.centerIn: parent; size: 14; stroke: 2; color: colors.deep
                       path: "M8 4h8a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4V8a4 4 0 0 1 4-4zM9 9h6v6H9z" }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: greeter.hostname
                font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold; color: "white"
            }
        }
    }
    Row {
        anchors { right: parent.right; bottom: parent.bottom; margins: 24 }
        spacing: 10
        property string asking: ""
        id: power
        Timer { id: forget; interval: 4000; onTriggered: power.asking = "" }
        Pill {
            icon: "M4 12a8 8 0 1 0 2.3-5.7M4 4v4h4"
            name: label || qsTr("Restart")
            label: power.asking === "restart" ? qsTr("Restart?") : ""
            warn: power.asking === "restart"
            onClicked: { if (power.asking === "restart") greeter.power("restart"); else { power.asking = "restart"; forget.restart(); } }
        }
        Pill {
            icon: "M12 3v8M7.5 6.5a7 7 0 1 0 9 0"
            name: label || qsTr("Turn off")
            label: power.asking === "shutdown" ? qsTr("Turn off?") : ""
            warn: power.asking === "shutdown"
            onClicked: { if (power.asking === "shutdown") greeter.power("shutdown"); else { power.asking = "shutdown"; forget.restart(); } }
        }
    }
}
