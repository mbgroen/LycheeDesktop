import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import "../../common/qml"
import "../../../shell" as Shell

// Setup: the landscape of the chosen theme (as on the login screen), with a
// card that goes through the steps: language, keyboard and time zone, Wi-Fi,
// theme, you. Then it makes your account and logs you in.
Window {
    id: win
    visible: true
    visibility: demo ? Window.Windowed : Window.FullScreen
    width: 1280; height: 800
    title: qsTr("Setup")
    color: theme.sky3

    readonly property color ink: theme.ink
    readonly property color muted: theme.muted
    readonly property color field: theme.field

    property int step: startStep
    readonly property var steps: [qsTr("Language"), qsTr("Keyboard"), qsTr("Wi-Fi"), qsTr("Theme"), qsTr("You")]
    readonly property bool done: step >= steps.length

    onStepChanged: { if (step === 2) setup.startWifi(); else setup.stopWifi(); }
    Component.onCompleted: if (step === 2) setup.startWifi()

    // ---- the landscape ------------------------------------------------------
    Shell.Landscape { anchors.fill: parent; colors: theme }

    // ---- small parts ----------------------------------------------------------
    component Title: Text {
        width: parent ? parent.width : 400
        wrapMode: Text.WordWrap
        font.family: "Inter"; font.pixelSize: theme.textDisplay; font.weight: Font.Bold; color: win.ink
    }
    component Hint: Text {
        width: parent ? parent.width : 400
        wrapMode: Text.WordWrap
        font.family: "Inter"; font.pixelSize: theme.textBody; color: win.muted; lineHeight: 1.15
    }
    component Field: TextField {
        width: parent ? parent.width : 300
        height: 44
        font.family: "Inter"; font.pixelSize: theme.textLarge
        leftPadding: 16
        color: win.ink
        background: Rectangle { radius: theme.radiusCard; color: win.field; border.width: 2
                                border.color: parent.activeFocus ? theme.accent : "transparent" }
    }
    component FieldLabel: Text {
        topPadding: 6
        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: win.ink
    }

    // ---- the card -------------------------------------------------------------
    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(640, win.width - 48)
        height: Math.min(600, win.height - 140)
        radius: theme.radiusPanel
        color: Qt.rgba(1, 1, 1, 0.94)

        // The steps, as dots with their names
        Row {
            id: dots
            visible: !win.done
            anchors.horizontalCenter: parent.horizontalCenter
            y: 24
            spacing: 6
            Repeater {
                model: win.steps
                delegate: Row {
                    required property int index
                    required property string modelData
                    height: 24      // as high as the name, so the dots are on its middle line
                    spacing: 6
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: index === win.step ? stepName.implicitWidth + 20 : 10
                        height: index === win.step ? 24 : 10
                        radius: height / 2
                        color: index <= win.step ? theme.accent : theme.track
                        Behavior on width { NumberAnimation { duration: theme.normal } }
                        Text {
                            id: stepName
                            anchors.centerIn: parent
                            visible: index === win.step
                            text: modelData
                            font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: "white"
                        }
                    }
                }
            }
        }

        Item {
            id: pages
            anchors { left: parent.left; right: parent.right; top: dots.bottom; bottom: buttons.top
                      leftMargin: 40; rightMargin: 40; topMargin: 22; bottomMargin: 12 }

            // 1. Welcome and language
            Column {
                visible: win.step === 0
                width: parent.width
                spacing: 14
                Rectangle {
                    width: 64; height: 64; radius: theme.radiusPanel
                    color: theme.soft
                    Image { anchors.centerIn: parent; width: 40; height: 40; sourceSize.width: 80
                            source: Qt.resolvedUrl("../../../branding/lychee.svg") }
                }
                Title { text: qsTr("Welcome to Lychee Desktop") }
                Hint { text: qsTr("Let's get your computer ready. It takes a minute. First choose your language.") }
                Item { width: 1; height: 4 }
                Choice {
                    width: parent.width; height: 44
                    options: setup.choices("languages")
                    value: setup.language
                    onPicked: v => setup.choose("language", v)
                }
                Hint { text: qsTr("You can change everything later in Settings.") ; font.pixelSize: theme.textHint }
            }

            // 2. Keyboard and time zone
            Column {
                visible: win.step === 1
                width: parent.width
                spacing: 10
                Title { text: qsTr("Keyboard and time zone") }
                Hint { text: qsTr("We picked these from your language. Change them if they are not right.") }
                Setting {
                    title: qsTr("Keyboard")
                    Choice { width: 300; options: setup.choices("keyboards"); value: setup.keyboard
                             onPicked: v => setup.choose("keyboard", v) }
                }
                Setting {
                    title: qsTr("Time zone")
                    Choice { width: 300; options: setup.choices("zones"); value: setup.timezone
                             onPicked: v => setup.choose("timezone", v) }
                }
                FieldLabel { text: qsTr("Try your keyboard") }
                Field { placeholderText: qsTr("Type something here") }
            }

            // 3. Wi-Fi
            Column {
                visible: win.step === 2
                width: parent.width
                spacing: 10
                Title { text: qsTr("Wi-Fi") }
                Hint {
                    text: setup.cable ? qsTr("Your computer is connected by cable. You can also choose a Wi-Fi network, or skip this.")
                                      : qsTr("Choose your network to get updates and apps. You can also skip this.")
                }
                Rectangle {   // reached through the Pi's own Wi-Fi network (lychee-firstnet)
                    visible: setup.hotspot !== ""
                    width: parent.width
                    height: ownNet.implicitHeight + 24
                    radius: theme.radiusControl
                    color: theme.soft
                    Hint {
                        id: ownNet
                        x: 14; y: 12
                        width: parent.width - 28
                        color: theme.ink
                        text: qsTr("You are connected through the computer's own network, %1. Once the computer joins your network, that one closes and VNC disconnects: put your computer back on your own network and connect VNC to %2.local.")
                              .arg(setup.hotspot).arg(setup.hostName)
                    }
                }
                Setting {
                    title: qsTr("Country")
                    hint: qsTr("Wi-Fi follows the rules of this country.")
                    Choice { width: 260; options: setup.choices("countries"); value: setup.country
                             onPicked: v => setup.choose("country", v) }
                }
                Rectangle {
                    width: parent.width
                    height: Math.max(150, pages.height - y - 10)
                    radius: theme.radiusCard
                    color: theme.subtle
                    clip: true
                    ListView {
                        id: nets
                        anchors.fill: parent
                        anchors.margins: 6
                        model: setup.networks
                        spacing: 2
                        property string open: ""
                        ScrollBar.vertical: ScrollBar {}
                        delegate: Rectangle {
                            id: net
                            required property var modelData
                            readonly property bool opened: nets.open === modelData.ssid && !modelData.active
                            width: nets.width
                            height: opened ? 96 : 44
                            radius: theme.radiusControl
                            color: modelData.active || opened ? theme.soft : (netArea.containsMouse ? "white" : "transparent")
                            MouseArea {
                                id: netArea
                                width: parent.width; height: 44
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (net.modelData.active) return;
                                    if (net.modelData.secure) { nets.open = net.modelData.ssid; pw.text = ""; pw.forceActiveFocus(); }
                                    else setup.joinWifi(net.modelData.ssid, "");
                                }
                            }
                            Row {
                                x: 12; height: 44
                                spacing: 10
                                Row {   // signal bars
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 2
                                    Repeater {
                                        model: 4
                                        delegate: Rectangle {
                                            required property int index
                                            anchors.bottom: parent.bottom
                                            width: 4; height: 5 + index * 4; radius: 2
                                            color: net.modelData.signal > index * 25 ? theme.dark : theme.track
                                        }
                                    }
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: nets.width - 140
                                    elide: Text.ElideRight
                                    text: net.modelData.ssid
                                    font.family: "Inter"; font.pixelSize: theme.textBody
                                    font.weight: net.modelData.active ? Font.DemiBold : Font.Normal
                                    color: win.ink
                                }
                            }
                            Text {
                                anchors.right: parent.right; anchors.rightMargin: 14
                                y: 13
                                text: net.modelData.active ? qsTr("Connected")
                                    : (setup.wifiState === "joining" && nets.open === net.modelData.ssid ? qsTr("Joining…") : "")
                                font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: theme.dark
                            }
                            Icon {   // a lock: this network needs a password
                                visible: net.modelData.secure && !net.modelData.active
                                         && !(setup.wifiState === "joining" && nets.open === net.modelData.ssid)
                                anchors.right: parent.right; anchors.rightMargin: 14
                                y: 13
                                size: 17
                                color: win.muted
                                path: "M7 11V8a5 5 0 0 1 10 0v3M6 11h12v9H6z"
                            }
                            Row {
                                visible: net.opened
                                x: 12; y: 46
                                spacing: 8
                                Field {
                                    id: pw
                                    width: nets.width - 130
                                    echoMode: TextInput.Password
                                    placeholderText: qsTr("Wi-Fi password")
                                    enabled: setup.wifiState !== "joining"
                                    onAccepted: setup.joinWifi(net.modelData.ssid, text)
                                }
                                Btn {
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: 40
                                    primary: true
                                    label: qsTr("Join")
                                    onClicked: setup.joinWifi(net.modelData.ssid, pw.text)
                                }
                            }
                        }
                    }
                    Hint {
                        anchors.centerIn: parent
                        width: parent.width - 40
                        horizontalAlignment: Text.AlignHCenter
                        visible: setup.networks.length === 0
                        text: setup.wifiState === "scanning" ? qsTr("Looking for networks…") : qsTr("No networks found yet.")
                    }
                }
                Hint {
                    visible: setup.wifiError !== ""
                    text: setup.wifiError
                    color: theme.dark
                }
            }

            // 4. Theme
            Column {
                visible: win.step === 3
                width: parent.width
                spacing: 14
                Title { text: qsTr("Choose a theme") }
                Hint { text: qsTr("The theme colours the desktop, window frames and apps, with a landscape to match.") }
                Row {
                    spacing: 10
                    Repeater {
                        model: setup.themes
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool chosen: setup.themeName === modelData.name
                            width: (pages.width - 40) / 5
                            height: 118
                            radius: theme.radiusCard
                            color: "white"
                            border.width: chosen ? 3 : 1
                            border.color: chosen ? modelData.accent : theme.line
                            Shell.Landscape {
                                x: 8; y: 8
                                width: parent.width - 16; height: 66
                                colors: modelData.scene
                                detailed: false
                                Corners { radius: theme.radiusSmall; color: "white" }
                            }
                            Row {
                                x: 10
                                anchors.bottom: parent.bottom; anchors.bottomMargin: 12
                                spacing: 6
                                Rectangle { width: 12; height: 12; radius: 6; color: modelData.accent; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: modelData.name; font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold
                                       color: chosen ? modelData.accent : win.ink }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: setup.choose("theme", modelData.name) }
                        }
                    }
                }
                // No monitor: you see this over VNC, in a window of your own size
                Item { width: 1; height: 6; visible: setup.virtualScreen }
                Title { visible: setup.virtualScreen; text: qsTr("How big is the window you use?") }
                Hint {
                    visible: setup.virtualScreen
                    text: qsTr("No monitor is connected, so you see Lychee over VNC. Choose a size that fits your VNC window; it changes at once. You can change it later in Settings → Screens.")
                }
                Seg {
                    visible: setup.virtualScreen
                    width: Math.min(pages.width, Math.max(560, implicitWidth))
                    options: [{ value: "1280x720", label: "1280 × 720" }, { value: "1600x900", label: "1600 × 900" },
                              { value: "1920x1080", label: "1920 × 1080" }, { value: "2560x1440", label: "2560 × 1440" }]
                    value: setup.screenSize
                    onPicked: (value) => setup.setScreenSize(value)
                }
            }

            // 5. You
            Column {
                id: you
                visible: win.step === 4
                width: parent.width
                spacing: 6
                property bool nameEdited: false
                Title { text: qsTr("About you") }
                Hint { text: qsTr("You log in to your computer with this name and password. Over VNC the connection closes once when you start: connect again and log in with this name and password.") ; bottomPadding: 6 }
                FieldLabel { text: qsTr("Your name") }
                Field { id: fullName; placeholderText: qsTr("For example Anna de Vries")
                        onTextChanged: if (!you.nameEdited) userName.text = setup.suggestUserName(text)
                        onAccepted: userName.forceActiveFocus() }
                FieldLabel { text: qsTr("User name") }
                Field { id: userName; placeholderText: qsTr("For example anna")
                        validator: RegularExpressionValidator { regularExpression: /[a-z0-9-]{0,32}/ }
                        onTextEdited: you.nameEdited = text !== ""
                        onAccepted: password.forceActiveFocus() }
                FieldLabel { text: qsTr("Password") }
                Field { id: password; echoMode: TextInput.Password; onAccepted: again.forceActiveFocus() }
                FieldLabel { text: qsTr("Password again") }
                Field { id: again; echoMode: TextInput.Password; onAccepted: win.next() }
                Hint { id: problem; visible: text !== ""; color: theme.dark; topPadding: 4 }
            }

            // Getting ready
            Column {
                visible: win.done
                anchors.centerIn: parent
                width: parent.width
                spacing: 18
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10
                    Repeater {
                        model: 3
                        delegate: Rectangle {
                            required property int index
                            width: 14; height: 14; radius: 7
                            color: theme.accent
                            SequentialAnimation on opacity {
                                running: win.done && setup.busy
                                loops: Animation.Infinite
                                PauseAnimation { duration: index * 180 }
                                NumberAnimation { from: 1; to: 0.25; duration: 450 }   // own: busy
                                NumberAnimation { from: 0.25; to: 1; duration: 450 }   // own: busy
                                PauseAnimation { duration: (2 - index) * 180 }
                            }
                        }
                    }
                }
                Title { text: qsTr("Getting your computer ready"); horizontalAlignment: Text.AlignHCenter }
                Hint { text: setup.progress; horizontalAlignment: Text.AlignHCenter }
                Hint { id: finalProblem; visible: text !== ""; color: theme.dark; horizontalAlignment: Text.AlignHCenter }
            }
        }

        Row {
            id: buttons
            anchors { right: parent.right; bottom: parent.bottom; margins: 28 }
            spacing: 10
            Btn {
                visible: win.step > 0 && !setup.busy
                height: 42
                label: qsTr("Back")
                onClicked: { finalProblem.text = ""; win.step = Math.min(win.step, win.steps.length) - 1; }
            }
            Btn {
                visible: !win.done
                height: 42
                primary: true
                label: win.step === 4 ? qsTr("Start")
                     : (win.step === 2 && setup.joined === "" ? qsTr("Skip") : qsTr("Next"))
                onClicked: win.next()
            }
        }
    }

    function next() {
        if (step === 4) {
            problem.text = setup.check(userName.text, password.text, again.text);
            if (problem.text !== "") return;
            finalProblem.text = "";
            step = 5;
            setup.finish(fullName.text, userName.text, password.text);
            return;
        }
        step += 1;
        if (step === 4) fullName.forceActiveFocus();
    }

    Connections {
        target: setup
        function onFailed(t) { finalProblem.text = t; }
    }

    // ---- restart and turn off, as on the login screen ---------------------------
    component Pill: Rectangle {
        id: pill
        property string label: ""
        property string icon: ""
        property bool warn: false
        signal clicked()
        height: 40; radius: theme.radiusPanel
        width: pillRow.implicitWidth + 28
        color: warn ? theme.accent : (pillArea.containsMouse ? "white" : Qt.rgba(1, 1, 1, 0.8))
        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 8
            Icon { visible: pill.icon !== ""; path: pill.icon; size: 17; color: pill.warn ? "white" : win.ink; anchors.verticalCenter: parent.verticalCenter }
            Text { visible: pill.label !== ""; text: pill.label; anchors.verticalCenter: parent.verticalCenter
                   font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: pill.warn ? "white" : win.ink }
        }
        MouseArea { id: pillArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }
    Row {
        id: power
        anchors { right: parent.right; bottom: parent.bottom; margins: 24 }
        spacing: 10
        visible: !setup.busy
        property string asking: ""
        Timer { id: forget; interval: 4000; onTriggered: power.asking = "" }
        Pill {
            icon: "M4 12a8 8 0 1 0 2.3-5.7M4 4v4h4"
            label: power.asking === "restart" ? qsTr("Restart?") : ""
            warn: power.asking === "restart"
            onClicked: { if (power.asking === "restart") setup.power("restart"); else { power.asking = "restart"; forget.restart(); } }
        }
        Pill {
            icon: "M12 3v8M7.5 6.5a7 7 0 1 0 9 0"
            label: power.asking === "shutdown" ? qsTr("Turn off?") : ""
            warn: power.asking === "shutdown"
            onClicked: { if (power.asking === "shutdown") setup.power("shutdown"); else { power.asking = "shutdown"; forget.restart(); } }
        }
    }
}
