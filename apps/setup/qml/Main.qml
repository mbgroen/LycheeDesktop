import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import "../../common/qml"
import "../../../shell" as Shell

// Setup, the first start: on the landscape of the chosen theme what a step is about, and next to it a card
// with the choices: language, keyboard and time zone, Wi-Fi, theme, apps, you. On a small screen, with large
// letters or high contrast the words are on the card too, and the card scrolls. Then it makes your account
// and logs you in.
Window {
    id: win
    visible: true
    visibility: demo ? Window.Windowed : Window.FullScreen
    width: 1280; height: 800
    title: qsTr("Setup")
    color: theme.scene.sky3

    property int step: startStep
    readonly property int count: 6
    readonly property bool done: step >= count
    readonly property string heading: [qsTr("Welcome to Lychee Desktop"), qsTr("Keyboard and time zone"), qsTr("Wi-Fi and network"), qsTr("Choose a theme"),
                                       qsTr("Your apps"), qsTr("About you"), qsTr("Getting your Pi ready")][Math.min(step, count)]
    readonly property bool roomy: height >= 560 * theme.textScale      // on a low screen the language comes first
    readonly property string words: [
        qsTr("Let's get your Pi ready. It takes a minute. First choose your language.") + (roomy ? "\n\n" + qsTr("You can change everything later in Settings.") : ""),
        qsTr("We picked these from your language. Change them if they are not right."),
        setup.cable ? qsTr("Your Pi is connected by cable. You can also choose a Wi-Fi network, or skip this.")
                    : qsTr("Choose your network to get updates and apps. You can also skip this."),
        qsTr("The theme colours the desktop, window frames and apps, with a landscape to match."),
        qsTr("These apps are all ready to use. Turn off the ones you do not want on your Pi."),
        qsTr("You log in to your Pi with this name and password. Over VNC the connection closes once when you start: connect again and log in with this name and password."),
        ""][Math.min(step, count)]

    // ---- the places --------------------------------------------------------------
    readonly property bool side: !theme.highContrast && width >= 1000 * theme.textScale && height >= 560 * theme.textScale
    readonly property real edge: height < 700 ? 16 : 24
    readonly property real foot: readability.height + 2 * edge         // the bottom row
    readonly property real wordsWidth: Math.min(400 * theme.textScale, width * 0.34)
    readonly property real gap: 48

    // The icons of the apps, as in the Dock (shell/Apps.qml)
    readonly property var appLooks: ({
        "photos": { tint: "#D9822F", path: "M5 4h14a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2zM8.5 8a1.5 1.5 0 1 0 0 3a1.5 1.5 0 1 0 0-3M3.5 17.5l5-4.5 3.5 3 4.5-5 4.5 4.5" },
        "music": { tint: "#D9506A", path: "M9 18V6l11-2v12M9 18a3 3 0 1 1-6 0a3 3 0 0 1 6 0zM20 16a3 3 0 1 1-6 0a3 3 0 0 1 6 0z" },
        "camera": { tint: "#8A5BB8", path: "M4 8h3l2-3h6l2 3h3a1 1 0 0 1 1 1v9a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V9a1 1 0 0 1 1-1zM12 10a3.5 3.5 0 1 0 0 7a3.5 3.5 0 1 0 0-7" },
        "pilab": { tint: "#2F7D5B", path: "M8 4h8a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4V8a4 4 0 0 1 4-4zM9 9h6v6H9zM9 1v3M15 1v3M9 20v3M15 20v3M1 9h3M1 15h3M20 9h3M20 15h3" },
        "assistant": { tint: "#4A6FA5", path: "M14.7 6.3a4.5 4.5 0 0 0-5.9 5.7L3.6 17.2a2 2 0 0 0 3.2 3.2L12 15.2a4.5 4.5 0 0 0 5.7-5.9l-2.7 2.700-2.500-.5-.5-2.500zM19 3v4M17 5h4" },
        "web": { tint: theme.accent, path: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M3 12h18M12 3c3 3.5 3 14.5 0 18M12 3c-3 3.5-3 14.5 0 18" },
        "mail": { tint: "#2F8FB8", path: "M4 6h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1zM3.5 7l8.5 6.5L20.5 7" },
        "calendar": { tint: "#C9506E", path: "M5 6h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1zM4 10h16M8 4v4M16 4v4" },
        "media": { tint: "#E0784F", path: "M5 4h14a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2zM10 9v6l5-3z" },
        "text": { tint: "#D9A23A", path: "M7 3h7l5 5v11a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2zM14 3v5h5M9 13h6M9 17h4" },
        "code": { tint: "#2F7D5B", path: "M8 8l-4 4 4 4M16 8l4 4-4 4M14 5l-4 14" }
    })

    onStepChanged: {
        if (step === 2) setup.startWifi(); else setup.stopWifi();
        page.contentY = 0;
        begin.restart();
        page.Accessible.announce(heading + ". " + words);
    }
    Component.onCompleted: { if (step === 2) setup.startWifi(); begin.restart(); }
    // The keyboard starts at the first choice of a step
    Timer { id: begin; interval: 50; onTriggered: { const first = [language, keyboard, piName, themes, apps.itemAt(0), fullName][win.step]; if (first) (first.first ?? first).forceActiveFocus(); page.contentY = 0; } }

    Shell.Landscape { anchors.fill: parent; colors: theme.scene; fade: theme.slow }

    // ---- small parts ----------------------------------------------------------
    component Hint: Text {
        width: parent ? parent.width : 400
        wrapMode: Text.WordWrap
        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted; lineHeight: 1.15
    }
    component Problem: Hint { visible: text !== ""; color: theme.danger; onTextChanged: t => { if (t !== "") Accessible.announce(t); } }
    component FieldLabel: Text {
        topPadding: 8
        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
    }
    component Field: LoginField { width: parent ? parent.width : 300 }

    // What this step is about
    component Words: Column {
        id: about
        property bool centred: false
        spacing: 12
        Rectangle {
            visible: win.step === 0 && win.roomy
            width: 64; height: 64; radius: theme.radiusCard
            color: win.side ? theme.card : theme.soft
            Image { anchors.centerIn: parent; width: 40; height: 40; sourceSize.width: 80; source: Qt.resolvedUrl("../../../branding/lychee.svg") }
        }
        Row {
            visible: !win.done
            spacing: 12
            Text {
                text: qsTr("Step %1 of %2").arg(Math.min(win.step + 1, win.count)).arg(win.count)
                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
            }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Repeater {
                    model: win.count
                    delegate: Rectangle {
                        required property int index
                        width: index === win.step ? 22 : 8; height: 8; radius: height / 2
                        color: index <= win.step ? theme.accent : win.side ? Qt.alpha(theme.card, 0.9) : theme.track
                        Behavior on width { NumberAnimation { duration: theme.normal } }
                    }
                }
            }
        }
        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            text: win.heading
            Accessible.role: Accessible.Heading
            Accessible.name: text
            font.family: "Inter"; font.pixelSize: theme.textDisplay; font.weight: Font.Bold; color: theme.ink
        }
        Hint { visible: text !== ""; text: win.words; color: win.side ? theme.ink : theme.muted }
    }
    Words {
        visible: win.side
        x: card.x - win.gap - width
        y: card.y + 8
        width: win.wordsWidth
    }

    // ---- the card -------------------------------------------------------------
    Rectangle {
        id: card
        width: win.side ? Math.min(620 * theme.textScale, win.width - win.wordsWidth - win.gap - 2 * win.edge - 16)
                        : Math.min(640 * theme.textScale, win.width - 2 * win.edge)
        // As high as the step needs; the top stays where it is
        readonly property real most: Math.min(560 * theme.textScale, win.height - win.foot - win.edge)
        height: Math.min(most, Math.max(320, page.contentHeight + 24 + 14 + buttons.height + win.edge))
        x: win.side ? (win.width - width - win.gap - win.wordsWidth) / 2 + win.gap + win.wordsWidth : (win.width - width) / 2
        y: (win.height - win.foot + win.edge - most) / 2
        radius: theme.radiusPanel
        color: theme.card
        border.width: theme.highContrast ? 1 : 0
        border.color: theme.border

        SettingsPage {
            id: page
            anchors { left: parent.left; right: parent.right; top: parent.top; bottom: buttons.top; margins: 24; leftMargin: 32; rightMargin: 14; bottomMargin: 14 }
            ScrollBar.vertical: ScrollLine { flick: page; gap: 2 }

            Column {
                id: pages
                width: parent.width - 18             // room for the scroll bar and the line around a control
                x: 4
                topPadding: 4; bottomPadding: 4
                spacing: 18

                Words { visible: !win.side; width: parent.width }

                // 1. Language
                Column {
                    visible: win.step === 0
                    width: parent.width
                    spacing: 8
                    FieldLabel { text: qsTr("Language"); topPadding: 0 }
                    Choice {
                        id: language
                        width: parent.width; height: theme.heightField
                        name: qsTr("Language")
                        options: setup.choices("languages")
                        value: setup.language
                        onPicked: v => setup.choose("language", v)
                    }
                }

                // 2. Keyboard and time zone
                Column {
                    visible: win.step === 1
                    width: parent.width
                    spacing: 8
                    FieldLabel { text: qsTr("Keyboard"); topPadding: 0 }
                    Choice { id: keyboard; width: parent.width; height: theme.heightField; name: qsTr("Keyboard")
                             options: setup.choices("keyboards"); value: setup.keyboard; onPicked: v => setup.choose("keyboard", v) }
                    FieldLabel { text: qsTr("Try your keyboard") }
                    Field { placeholderText: qsTr("Type something here"); Accessible.name: qsTr("Try your keyboard") }
                    FieldLabel { text: qsTr("Time zone") }
                    Choice { width: parent.width; height: theme.heightField; name: qsTr("Time zone")
                             options: setup.choices("zones"); value: setup.timezone; onPicked: v => setup.choose("timezone", v) }
                }

                // 3. Wi-Fi
                Column {
                    id: wifiPage
                    visible: win.step === 2
                    width: parent.width
                    spacing: 10
                    property string open: ""         // the network whose password is asked
                    property string typed: ""        // that password: the list can be drawn again meanwhile
                    property string tried: ""        // the network joined last
                    property string at: ""           // the network that has the keyboard
                    onOpenChanged: setup.holdWifi(open !== "")
                    // What went wrong appears above the password, and a new list draws it again: keep it in sight
                    readonly property string error: setup.wifiError
                    onErrorChanged: if (error !== "") inSight.restart()
                    Timer { id: inSight; interval: 50; onTriggered: page.reveal(win.activeFocusItem) }
                    function join(name, password) { if (setup.wifiState === "joining") return; tried = name; setup.joinWifi(name, password); }
                    Connections {
                        target: setup
                        function onNetworksChanged() { if (wifiPage.open !== "") inSight.restart(); }
                        function onWifiChanged() { if (setup.joined !== "" && setup.joined === wifiPage.open) { wifiPage.open = ""; wifiPage.typed = ""; } }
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
                            text: qsTr("You are connected through the Pi's own network, %1. Once the Pi joins your network, that one closes and VNC disconnects: put your computer back on your own network and connect VNC to %2.local.")
                                  .arg(setup.hotspot).arg(setup.hostName)
                        }
                    }
                    Setting {
                        id: naming
                        title: qsTr("Name of this Pi")
                        hint: qsTr("Other computers find the Pi as %1.").arg(piName.address)
                              + (piName.wanted !== setup.hostName ? " " + qsTr("That works as soon as Setup is done; %1 then no longer does.").arg(setup.hostName + ".local") : "")
                        Field {
                            id: piName
                            readonly property string wanted: text.replace(/-+$/, "") || setup.hostName     // empty: the name it has
                            readonly property string address: setup.piAddresses[wanted.toLowerCase()] ?? wanted + ".local"
                            property bool edited: false
                            // Another network can have another name for the Pi, and another domain
                            readonly property string network: win.step === 2 ? setup.joined + " " + setup.cable : ""
                            onNetworkChanged: if (network !== "") setup.lookPi()
                            width: Math.min(260, wifiPage.width)
                            text: setup.piName
                            validator: RegularExpressionValidator { regularExpression: /([A-Za-z0-9][A-Za-z0-9-]{0,62})?/ }
                            Accessible.name: qsTr("Name of this Pi")
                            Accessible.description: naming.hint
                            onTextEdited: edited = text !== ""
                            onAccepted: country.forceActiveFocus()
                            Connections { target: setup; function onPiChanged() { if (!piName.edited) piName.text = setup.piName; } }
                        }
                    }
                    Setting {
                        title: qsTr("Country")
                        hint: qsTr("Wi-Fi follows the rules of this country.")
                        Choice { id: country; width: Math.min(260, wifiPage.width); options: setup.choices("countries"); value: setup.country
                                 onPicked: v => setup.choose("country", v) }
                    }
                    Problem { text: wifiPage.tried === "" || !setup.networks.some(n => n.ssid === wifiPage.tried) ? setup.wifiError : "" }
                    Column {
                        width: parent.width
                        spacing: 4
                        Accessible.role: Accessible.List
                        Accessible.name: qsTr("Wi-Fi")
                        Repeater {
                            model: setup.networks
                            delegate: Rectangle {
                                id: net
                                required property var modelData
                                readonly property string ssid: modelData.ssid
                                readonly property bool opened: wifiPage.open === ssid && !modelData.active
                                readonly property bool joining: setup.wifiState === "joining" && wifiPage.tried === ssid
                                width: parent.width
                                height: rest.y + (rest.visible ? rest.implicitHeight + 12 : 0)
                                radius: theme.radiusControl
                                color: modelData.active || opened ? theme.soft : area.containsMouse ? theme.hover : theme.subtle
                                function pick() {
                                    if (modelData.active) return;
                                    if (!modelData.secure) { wifiPage.open = ""; return wifiPage.join(ssid, ""); }
                                    if (wifiPage.open !== ssid) { wifiPage.typed = ""; wifiPage.tried = ""; }
                                    wifiPage.open = ssid;
                                    Qt.callLater(() => pw.forceActiveFocus());
                                }
                                Component.onCompleted: if (opened) pw.forceActiveFocus(); else if (wifiPage.at === ssid) row.forceActiveFocus()
                                Item {
                                    id: row
                                    readonly property real radius: theme.radiusControl
                                    width: parent.width
                                    height: Math.max(theme.heightField, name.implicitHeight + 20)
                                    activeFocusOnTab: true
                                    onActiveFocusChanged: if (activeFocus) wifiPage.at = net.ssid
                                    Keys.onSpacePressed: net.pick()
                                    Keys.onReturnPressed: net.pick()
                                    Accessible.role: Accessible.Button
                                    Accessible.name: net.ssid + (net.modelData.active ? ", " + qsTr("Connected") : net.modelData.secure ? ", " + qsTr("asks for a password") : "")
                                    Accessible.onPressAction: net.pick()
                                    FocusRing { anchors.margins: 0 }
                                    Row {   // signal bars
                                        id: bars
                                        x: 14
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 2
                                        Repeater {
                                            model: 4
                                            delegate: Rectangle {
                                                required property int index
                                                anchors.bottom: parent.bottom
                                                width: 4; height: 5 + index * 4; radius: 2
                                                color: index < net.modelData.bars ? theme.dark : theme.track
                                            }
                                        }
                                    }
                                    Text {
                                        id: name
                                        anchors { left: bars.right; leftMargin: 12; right: state.visible ? state.left : lock.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                        text: net.ssid
                                        font.family: "Inter"; font.pixelSize: theme.textBody
                                        font.weight: net.modelData.active ? Font.DemiBold : Font.Normal
                                        color: theme.ink
                                    }
                                    Text {
                                        id: state
                                        visible: text !== ""
                                        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                                        text: net.modelData.active ? qsTr("Connected") : net.joining ? qsTr("Joining…") : ""
                                        onTextChanged: t => { if (t !== "" && visible) Accessible.announce(t); }
                                        font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: theme.dark
                                    }
                                    Icon {   // a lock: this network needs a password
                                        id: lock
                                        visible: net.modelData.secure && !state.visible
                                        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                                        size: 17
                                        color: theme.muted
                                        path: "M7 11V8a5 5 0 0 1 10 0v3M6 11h12v9H6z"
                                    }
                                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: net.pick() }
                                }
                                Column {
                                    id: rest
                                    visible: net.opened || trouble.visible
                                    x: 14; y: row.height
                                    width: parent.width - 28
                                    spacing: 8
                                    Problem { id: trouble; text: !net.joining && wifiPage.tried === net.ssid && !net.modelData.active ? setup.wifiError : "" }
                                    Item {
                                        visible: net.opened
                                        width: parent.width
                                        height: pw.height
                                        Field {
                                            id: pw
                                            width: parent.width - joinBtn.width - 8
                                            secret: true
                                            placeholderText: qsTr("Wi-Fi password")
                                            readOnly: net.joining
                                            text: wifiPage.typed
                                            onTextEdited: wifiPage.typed = text
                                            onAccepted: joinBtn.clicked()
                                            Keys.onEscapePressed: { wifiPage.open = ""; row.forceActiveFocus(); }
                                        }
                                        Btn {
                                            id: joinBtn
                                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                            primary: true
                                            opacity: pw.text === "" || net.joining ? 0.5 : 1
                                            label: qsTr("Join")
                                            onClicked: if (pw.text !== "") wifiPage.join(net.ssid, pw.text)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Hint {
                        visible: setup.networks.length === 0
                        topPadding: 16
                        horizontalAlignment: Text.AlignHCenter
                        text: setup.wifiState === "scanning" ? qsTr("Looking for networks…") : qsTr("No networks found yet.")
                    }
                }

                // 4. Theme
                Column {
                    visible: win.step === 3
                    width: parent.width
                    spacing: 14
                    Grid {
                        id: themes
                        width: parent.width
                        columns: width >= 360 * theme.textScale ? 3 : 2
                        spacing: 12
                        // One stop for the Tab key; the arrow keys choose
                        activeFocusOnTab: true
                        function move(by) {
                            const names = setup.themes.map(t => t.name), to = names[names.indexOf(setup.themeName) + by];
                            if (to) { setup.choose("theme", to); Accessible.announce(to); }
                        }
                        Keys.onLeftPressed: move(-1)
                        Keys.onRightPressed: move(1)
                        Keys.onUpPressed: move(-columns)
                        Keys.onDownPressed: move(columns)
                        Accessible.role: Accessible.ComboBox
                        Accessible.name: qsTr("Theme") + ": " + setup.themeName
                        Repeater {
                            model: setup.themes
                            delegate: Rectangle {
                                id: one
                                required property var modelData
                                readonly property bool chosen: setup.themeName === modelData.name
                                width: (themes.width - (themes.columns - 1) * themes.spacing) / themes.columns
                                height: picture.height + themeName.implicitHeight + 28
                                radius: theme.radiusCard
                                color: theme.card
                                border.width: chosen ? 3 : 1
                                border.color: chosen ? modelData.accent : theme.line
                                Accessible.role: Accessible.RadioButton
                                Accessible.name: modelData.name
                                Accessible.checkable: true
                                Accessible.checked: chosen
                                Accessible.onPressAction: setup.choose("theme", modelData.name)
                                Rectangle { visible: one.chosen && themes.activeFocus; anchors.fill: parent; anchors.margins: -4; radius: parent.radius + 4
                                            color: "transparent"; border.width: 2; border.color: theme.dark }
                                Shell.Landscape {
                                    id: picture
                                    x: 8; y: 8
                                    width: parent.width - 16; height: Math.round(width * 0.45)
                                    colors: one.modelData.scene
                                    detailed: false
                                    Corners { radius: theme.radiusSmall; color: theme.card }
                                }
                                Row {
                                    anchors { left: parent.left; leftMargin: 12; bottom: parent.bottom; bottomMargin: 10 }
                                    spacing: 7
                                    Rectangle { width: 12; height: 12; radius: 6; color: one.modelData.accent; anchors.verticalCenter: parent.verticalCenter }
                                    Text { id: themeName; text: one.modelData.name; font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink }
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: setup.choose("theme", one.modelData.name) }
                            }
                        }
                    }
                    // No monitor: you see this over VNC, in a window of your own size
                    Column {
                        visible: setup.virtualScreen
                        width: parent.width
                        topPadding: 8
                        spacing: 8
                        Text { width: parent.width; wrapMode: Text.WordWrap; text: qsTr("How big is the window you use?")
                               font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.DemiBold; color: theme.ink }
                        Hint { text: qsTr("No monitor is connected, so you see Lychee over VNC. Choose a size that fits your VNC window; it changes at once. You can change it later in Settings → Screens.") }
                        Seg {
                            width: parent.width
                            name: qsTr("How big is the window you use?")
                            options: [{ value: "1280x720", label: "1280 × 720" }, { value: "1600x900", label: "1600 × 900" },
                                      { value: "1920x1080", label: "1920 × 1080" }, { value: "2560x1440", label: "2560 × 1440" }]
                            value: setup.screenSize
                            onPicked: (value) => setup.setScreenSize(value)
                        }
                    }
                }

                // 5. Apps
                Column {
                    visible: win.step === 4
                    width: parent.width
                    spacing: 0
                    Rectangle {                      // what turning one off means: before the list, so nobody misses it
                        width: parent.width
                        height: later.height + 24
                        radius: theme.radiusCard
                        color: theme.soft
                        Accessible.role: Accessible.StaticText
                        Accessible.name: laterTitle.text + " " + laterText.text
                        Icon { x: 14; y: 13; size: 22; stroke: 2; color: theme.dark; path: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M12 11v5.500M12 7.500h.01" }
                        Column {
                            id: later
                            x: 48; y: 12
                            width: parent.width - 62
                            spacing: 3
                            Text { id: laterTitle; width: parent.width; wrapMode: Text.WordWrap; text: qsTr("Do you want an app back later?")
                                   font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink }
                            Text { id: laterText; width: parent.width; wrapMode: Text.WordWrap; lineHeight: 1.15
                                   text: qsTr("An app you turn off is removed from the Pi. You can always install it again with Market, but then your Pi needs an internet connection.")
                                   font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink }
                        }
                    }
                    Item { width: 1; height: 8 }
                    Repeater {
                        id: apps
                        model: setup.apps.length
                        delegate: Item {
                            id: app
                            required property int index
                            readonly property var about: setup.apps[index] ?? ({ key: "", name: "", hint: "", on: true })
                            readonly property var look: win.appLooks[about.key] ?? ({ path: "", tint: theme.accent })
                            readonly property Item first: appSwitch
                            width: parent.width
                            height: appRow.implicitHeight
                            IconTile { size: 34; anchors.verticalCenter: parent.verticalCenter; path: app.look.path; tint: app.look.tint; opacity: app.about.on ? 1 : 0.45 }
                            Setting {
                                id: appRow
                                x: 48
                                width: parent.width - 48
                                title: app.about.name
                                hint: app.about.hint
                                Switch { id: appSwitch; on: app.about.on; onClicked: setup.toggleApp(app.about.key) }
                            }
                        }
                    }
                }

                // 6. You
                Column {
                    id: you
                    visible: win.step === 5
                    width: parent.width
                    spacing: 6
                    property bool nameEdited: false
                    FieldLabel { text: qsTr("Your name"); topPadding: 0 }
                    Field { id: fullName; placeholderText: qsTr("For example Anna de Vries"); Accessible.name: qsTr("Your name")
                            onTextChanged: if (!you.nameEdited) userName.text = setup.suggestUserName(text)
                            onAccepted: userName.forceActiveFocus() }
                    FieldLabel { text: qsTr("User name") }
                    Field { id: userName; placeholderText: qsTr("For example anna"); Accessible.name: qsTr("User name")
                            validator: RegularExpressionValidator { regularExpression: /[a-z0-9-]{0,32}/ }
                            onTextEdited: you.nameEdited = text !== ""
                            onAccepted: password.forceActiveFocus() }
                    FieldLabel { text: qsTr("Password") }
                    Field { id: password; secret: true; Accessible.name: qsTr("Password"); onAccepted: again.forceActiveFocus() }
                    FieldLabel { text: qsTr("Password again") }
                    Field { id: again; secret: true; Accessible.name: qsTr("Password again"); onAccepted: win.next() }
                    Hint { visible: piName.wanted !== setup.hostName; width: parent.width; topPadding: 8; color: theme.ink
                           text: qsTr("Do you use VNC? Then connect again to %1, the new name of the Pi.").arg(piName.address) }
                    Problem { id: problem; topPadding: 4 }
                }

                // Getting ready
                Column {
                    visible: win.done
                    width: parent.width
                    topPadding: 48
                    spacing: 18
                    Row {
                        visible: setup.busy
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
                    Hint { text: setup.progress; visible: text !== ""; horizontalAlignment: Text.AlignHCenter; color: theme.ink
                           onTextChanged: t => { if (t !== "") Accessible.announce(t); } }
                    Problem { id: finalProblem; horizontalAlignment: Text.AlignHCenter }
                }
            }
        }

        Row {
            id: buttons
            anchors { right: parent.right; bottom: parent.bottom; margins: win.edge; rightMargin: 32 }
            spacing: 10
            Btn {
                visible: win.step > 0 && !setup.busy
                label: qsTr("Back")
                onClicked: { finalProblem.text = ""; win.step = Math.min(win.step, win.count) - 1; }
            }
            Btn {
                visible: !win.done
                primary: true
                label: win.step === 5 ? qsTr("Start")
                     : (win.step === 2 && setup.joined === "" && piName.wanted === setup.hostName ? qsTr("Skip") : qsTr("Next"))
                onClicked: win.next()
            }
        }
    }

    function next() {
        if (step === 5) {
            problem.text = "";
            problem.text = setup.check(userName.text, password.text, again.text);
            if (problem.text !== "") { showProblem.restart(); return; }
            finalProblem.text = "";
            step = 6;
            setup.finish(fullName.text, userName.text, password.text, piName.wanted);
            return;
        }
        step += 1;
    }

    Timer { id: showProblem; interval: 50; onTriggered: page.contentY = Math.max(0, page.contentHeight - page.height) }    // once it has its place

    Connections {
        target: setup
        function onFailed(t) { finalProblem.text = t; }
    }

    // ---- the bottom row: readability, restart and turn off, as on the login screen ----
    Readability {
        id: readability
        anchors { left: parent.left; bottom: parent.bottom; margins: win.edge }
        visible: !setup.busy
        onClosed: begin.restart()
    }
    PowerPills {
        anchors { right: parent.right; bottom: parent.bottom; margins: win.edge }
        visible: !setup.busy
        onChosen: what => setup.power(what)
    }
}
