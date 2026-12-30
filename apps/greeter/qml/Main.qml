import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import "../../common/qml"
import "../../../shell" as Shell

// The login screen: the landscape of the last theme, the time, and a card to log in; the time goes next
// to the card where they do not fit under each other (shell/LoginLayout.qml). At the bottom the language,
// readability, keys on the screen, the name of the computer, restart and turn off.
Window {
    id: win
    visible: true
    visibility: demo ? Window.Windowed : Window.FullScreen
    width: 1280; height: 800
    title: qsTr("Log in")
    color: theme.scene.sky3

    readonly property var loc: Qt.locale(greeter.language.split(".")[0])
    property date now: new Date()
    // 12 or 24 hours: the last choice on the desktop, else as the language writes it
    readonly property bool hour12: clockChoice === "12" || (clockChoice !== "24"
        && /a/i.test(loc.timeFormat(Locale.ShortFormat).replace(/'[^']*'/g, "")))
    Timer { interval: 1000; running: true; repeat: true; onTriggered: win.now = new Date() }

    // With more people the card holds a list of them
    readonly property int count: greeter.users.length
    readonly property bool many: count > 1
    readonly property int chosenIndex: greeter.users.findIndex(u => u.name === greeter.user)
    readonly property real edge: height < 700 ? 16 : 24
    readonly property real rowHeight: Math.max(46, theme.textLarge + 24)
    readonly property real chrome: 56 + 14 + password.height        // the card without the people
    // As many rows as fit, five at most; half a row more shows that there is more below
    readonly property int rows: Math.max(1, Math.min(5, count, Math.floor((place.room - chrome - (count > 5 ? 24 : 0) + 4) / (rowHeight + 4))))
    function step(by) {
        const to = chosenIndex + by;
        if (to >= 0 && to < count) greeter.chooseUser(greeter.users[to].name);
    }
    Shell.LoginLayout {
        id: place
        width: win.width; height: win.height
        bottom: keys.visible ? keys.y - 8 : win.height - powerRow.height - 1.5 * win.edge
        clock: clock.natural
        need: win.many ? win.chrome + Math.min(3, win.count) * (win.rowHeight + 4) + (win.count > 5 ? 24 : 0) - 4
                       : win.chrome + 76 + 14 + theme.textLarge * 1.25
    }

    // ---- the landscape (as the desktop draws it) ---------------------------
    Shell.Landscape { anchors.fill: parent; colors: theme.scene; night: theme.isDark }

    // ---- the time -----------------------------------------------------------
    Column {
        id: clock
        readonly property real natural: 76 * 1.22 + 2 + theme.textTitle * 1.25      // its height above the card
        visible: place.clockShown
        width: place.side ? place.half : win.width
        x: place.side ? place.gap : 0
        y: place.side ? Math.max(4, (place.bottom - height) / 2) : place.top
        spacing: 2
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: Qt.formatTime(win.now, win.hour12 ? "h:mm AP" : "HH:mm")
            font.family: "Inter"; font.weight: Font.Bold; color: theme.ink
            font.pixelSize: place.side ? Math.round(Math.min(76, win.width * 0.095, place.bottom * 0.42)) : 76      // own: the clock
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            maximumLineCount: place.compact ? 1 : 2
            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 13
            text: { const d = win.now.toLocaleDateString(win.loc, "dddd d MMMM"); return d.charAt(0).toUpperCase() + d.slice(1); }
            font.family: "Inter"; font.pixelSize: theme.textTitle; font.weight: Font.Medium; color: theme.ink
        }
    }

    // ---- logging in ---------------------------------------------------------
    Rectangle {
        id: card
        property real nudge: 0
        x: place.cardX(width) + nudge
        y: place.cardY(height)
        width: Math.min(380 * theme.textScale, place.side ? place.half : win.width - 32)
        height: cardCol.implicitHeight + (place.compact ? 24 : 56)
        radius: theme.radiusPanel
        color: Qt.alpha(theme.card, theme.highContrast ? 1 : 0.94)
        border.width: theme.highContrast ? 1 : 0
        border.color: theme.border

        Column {
            id: cardCol
            anchors.centerIn: parent
            width: parent.width - (place.compact ? 32 : 56)
            spacing: place.compact ? 8 : 14

            Rectangle {   // the first letter of the name
                visible: !win.many && !place.compact
                anchors.horizontalCenter: parent.horizontalCenter
                width: 76; height: 76; radius: 38
                color: theme.soft
                Text {
                    anchors.centerIn: parent
                    text: greeter.user.charAt(0).toUpperCase()
                    font.family: "Inter"; font.pixelSize: theme.textDisplay; font.weight: Font.Bold; color: theme.dark
                }
            }
            Text {
                // With the keys on a low screen only who is chosen; what went wrong takes its place
                visible: place.compact ? problem.text === "" && !greeter.busy : !win.many
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: win.chosenIndex >= 0 ? greeter.users[win.chosenIndex].label : ""
                font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.DemiBold; color: theme.ink
            }
            // Everyone on the computer: click, or the arrow keys (also from the password)
            ListView {
                id: people
                visible: win.many && !place.compact
                width: parent.width
                height: win.rows * (win.rowHeight + 4) - 4 + (count > win.rows ? 24 : 0)
                spacing: 4
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: win.many ? greeter.users : []
                currentIndex: win.chosenIndex
                highlightMoveDuration: 0
                highlightFollowsCurrentItem: false
                keyNavigationEnabled: false
                Accessible.role: Accessible.List
                Accessible.name: qsTr("Who logs in")
                onHeightChanged: Qt.callLater(show)
                onCurrentIndexChanged: Qt.callLater(show)
                Component.onCompleted: Qt.callLater(show)
                function show() { if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain); }
                ScrollBar.vertical: ScrollBar {
                    id: bar
                    policy: people.contentHeight > people.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                    contentItem: Rectangle { implicitWidth: 4; radius: 2; color: theme.muted; opacity: bar.pressed ? 0.8 : 0.4 }
                }
                delegate: Rectangle {
                    id: person
                    required property var modelData
                    required property int index
                    readonly property bool chosen: modelData.name === greeter.user
                    width: people.width - (people.count > win.rows ? 10 : 0); height: win.rowHeight; radius: theme.radiusControl
                    color: chosen ? theme.soft : (over.containsMouse ? theme.field : "transparent")
                    border.width: 2
                    border.color: activeFocus ? theme.accent : "transparent"
                    // Tab comes to the chosen person; the arrows then move on
                    activeFocusOnTab: chosen
                    onChosenChanged: if (!chosen && activeFocus) Qt.callLater(() => { const to = people.itemAtIndex(win.chosenIndex); if (to) to.forceActiveFocus(Qt.TabFocusReason); })
                    Accessible.role: Accessible.ListItem
                    readonly property bool here: greeter.here.includes(modelData.name)      // a desktop of theirs is still open
                    Accessible.name: here ? modelData.label + ", " + hereText.text : modelData.label
                    Accessible.selectable: true
                    Accessible.selected: chosen
                    Accessible.focusable: true
                    Accessible.onPressAction: pick()
                    function pick() { greeter.chooseUser(modelData.name); password.forceActiveFocus(); }
                    Keys.onUpPressed: win.step(-1)
                    Keys.onDownPressed: win.step(1)
                    Keys.onReturnPressed: pick()
                    Keys.onEnterPressed: pick()
                    Keys.onSpacePressed: pick()
                    Rectangle {
                        x: 8; anchors.verticalCenter: parent.verticalCenter
                        width: 32; height: 32; radius: theme.radiusCard
                        color: person.chosen ? theme.card : theme.soft
                        Text {
                            anchors.centerIn: parent
                            text: person.modelData.label.charAt(0).toUpperCase()
                            font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.Bold; color: theme.dark
                        }
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: 50; right: parent.right; rightMargin: person.here ? hereText.width + 24 : 12; verticalCenter: parent.verticalCenter }
                        text: person.modelData.label
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: person.chosen ? Font.DemiBold : Font.Medium; color: theme.ink
                    }
                    Text {
                        id: hereText
                        visible: person.here
                        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        width: Math.min(implicitWidth, person.width * 0.4)
                        elide: Text.ElideRight
                        text: qsTr("Logged in")
                        font.family: "Inter"; font.pixelSize: theme.textSmall; font.weight: Font.Medium; color: person.chosen ? theme.dark : theme.muted
                    }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: person.pick() }
                }
            }
            Row {
                width: parent.width
                spacing: 8
                LoginField {
                    id: password
                    width: parent.width - goBtn.width - 8
                    focus: true
                    secret: true
                    enabled: !greeter.busy
                    activeFocusOnTab: true
                    Keys.onUpPressed: win.step(-1)
                    Keys.onDownPressed: win.step(1)
                    // What was typed belongs to the person chosen before
                    readonly property string who: greeter.user
                    onWhoChanged: { text = ""; problem.text = ""; }
                    placeholderText: qsTr("Password")
                    onAccepted: password.go()
                    onTextEdited: problem.text = ""
                    function go() { if (text !== "") greeter.logIn(text); }
                    Component.onCompleted: forceActiveFocus()
                }
                Rectangle {
                    id: goBtn
                    anchors.verticalCenter: parent.verticalCenter
                    width: theme.heightField; height: width; radius: width / 2
                    color: goArea.containsMouse ? theme.deep : theme.accent
                    opacity: greeter.busy ? 0.6 : 1
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Log in")
                    Accessible.onPressAction: password.go()
                    Keys.onSpacePressed: password.go()
                    Keys.onReturnPressed: password.go()
                    FocusRing {}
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
                font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.danger
            }
            Text {      // Raspberry Pi OS shows a desktop over VNC only to the one it belongs to
                id: vncText
                visible: !place.compact && !greeter.busy && problem.text === "" && greeter.viewers.some(n => n !== greeter.user)
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                text: qsTr("The VNC connection ends when %1 logs in. Then connect again with the user name “%2”.")
                      .arg(win.chosenIndex >= 0 ? greeter.users[win.chosenIndex].label : greeter.user).arg(greeter.user)
                font.family: "Inter"; font.pixelSize: theme.textSmall; color: theme.muted
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            Text {
                visible: greeter.busy
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("One moment…")
                font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
            }
        }
        Connections {
            target: greeter
            function onFailed(t) { problem.text = t; password.text = ""; password.forceActiveFocus(); problem.Accessible.announce(t); if (theme.fast > 0) shake.restart(); }
        }
        SequentialAnimation {
            id: shake
            NumberAnimation { target: card; property: "nudge"; to: -10; duration: 50 }   // own: a shake of the head
            NumberAnimation { target: card; property: "nudge"; to: 10; duration: 80 }   // own
            NumberAnimation { target: card; property: "nudge"; to: 0; duration: 50 }   // own: a shake of the head
        }
    }

    // ---- the bottom row: language, readability, keys, name of the computer, power ----
    Row {
        id: left
        anchors { left: parent.left; bottom: parent.bottom; margins: win.edge }
        spacing: 10
        // No room for words next to the name of the computer: only the icons
        readonly property bool narrow: win.width < 1000 * theme.textScale
        Pill {
            id: langPill
            icon: "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3.5 9h17M3.5 15h17M12 3c2.5 2.5 3.5 5.5 3.5 9s-1 6.5-3.5 9c-2.5-2.5-3.5-5.5-3.5-9s1-6.5 3.5-9z"
            readonly property string chosen: (greeter.languages.find(l => l.value === greeter.language) || { label: greeter.language }).label
            label: win.width < 700 * theme.textScale ? "" : chosen
            name: qsTr("Language") + ": " + chosen
            visible: greeter.languages.length > 0
            onClicked: langMenu.visible ? langMenu.close() : langMenu.open()
            Popup {
                id: langMenu
                y: -height - 8
                margins: 8
                width: 260 * theme.textScale
                height: Math.min(langs.contentHeight + 12, win.height - 100)
                padding: 6
                focus: true
                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
                onOpened: { langs.currentIndex = greeter.languages.findIndex(l => l.value === greeter.language); langs.forceActiveFocus(); }
                onClosed: password.forceActiveFocus()
                background: Rectangle { radius: theme.radiusCard; color: theme.card; border.color: theme.line }
                contentItem: ListView {
                    id: langs
                    clip: true
                    model: greeter.languages
                    boundsBehavior: Flickable.StopAtBounds
                    highlightMoveDuration: 0
                    Accessible.role: Accessible.List
                    Accessible.name: qsTr("Language")
                    ScrollBar.vertical: ScrollBar {}
                    function pick() { const l = model[currentIndex]; langMenu.close(); if (l) greeter.chooseLanguage(l.value); }
                    Keys.onReturnPressed: pick()
                    Keys.onEnterPressed: pick()
                    Keys.onSpacePressed: pick()
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool reached: ListView.isCurrentItem && langs.activeFocus
                        width: langs.width; height: Math.max(36, theme.textBody + 20); radius: theme.radiusSmall
                        color: modelData.value === greeter.language ? theme.soft : (la.containsMouse ? theme.field : "transparent")
                        border.width: reached ? 2 : 0
                        border.color: theme.dark
                        Accessible.role: Accessible.ListItem
                        Accessible.name: modelData.label
                        Accessible.focusable: true
                        Accessible.focused: reached
                        Accessible.selected: modelData.value === greeter.language
                        Text { anchors { left: parent.left; right: parent.right; margins: 12; verticalCenter: parent.verticalCenter } text: modelData.label; elide: Text.ElideRight
                               font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink }
                        MouseArea { id: la; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { langs.currentIndex = index; langs.pick(); } }
                    }
                }
            }
        }
        Readability { iconOnly: left.narrow; onClosed: password.forceActiveFocus() }
        // Keys on the screen, for who has no keyboard at hand
        Pill {
            icon: "M4 6h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1zM7 10h.01M11 10h.01M15 10h.01M8 14h8"
            name: qsTr("On-screen keyboard")
            warn: keys.visible
            onClicked: { keys.visible = !keys.visible; password.forceActiveFocus(); }
        }
    }
    Shell.ScreenKeys {
        id: keys
        visible: Qt.application.arguments.includes("--keys")   // for the test pictures
        x: (win.width - width) / 2
        y: win.height - powerRow.height - 1.5 * win.edge - height
        color: theme.field
        ink: theme.ink
        keyColor: theme.card
        accent: theme.accent
        names: ({ shift: qsTr("Shift"), back: qsTr("Erase"), space: qsTr("Space"), enter: qsTr("Log in") })
        onTyped: t => { if (!greeter.busy) { password.insert(password.cursorPosition, t); problem.text = ""; } }
        onErased: if (!greeter.busy) password.remove(password.cursorPosition - 1, password.cursorPosition)
        onEntered: password.go()
    }
    Rectangle {   // the name of this computer on the network
        id: host
        // In the middle, or in what is left between the buttons
        readonly property real from: left.x + left.width + 10
        readonly property real to: powerRow.x - 10
        width: Math.min(hostRow.implicitWidth + 32, to - from)
        x: Math.max(from, Math.min(to - width, (win.width - width) / 2))
        anchors { bottom: parent.bottom; bottomMargin: win.edge }
        height: powerRow.height; radius: height / 2
        color: theme.highContrast ? theme.card : Qt.rgba(1, 1, 1, 0.16)
        border.color: theme.highContrast ? theme.border : Qt.rgba(1, 1, 1, 0.28)
        Row {
            id: hostRow
            anchors.centerIn: parent
            spacing: 9
            Rectangle {   // a small board
                id: board
                width: 22; height: 22; radius: 7
                anchors.verticalCenter: parent.verticalCenter
                color: Qt.rgba(1, 1, 1, 0.9)
                Icon { anchors.centerIn: parent; size: 14; stroke: 2; color: theme.deep
                       path: "M8 4h8a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4V8a4 4 0 0 1 4-4zM9 9h6v6H9z" }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, host.to - host.from - 32 - 31)
                elide: Text.ElideRight
                text: greeter.hostname
                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.highContrast ? theme.ink : "white"
            }
        }
    }
    PowerPills {
        id: powerRow
        anchors { right: parent.right; bottom: parent.bottom; margins: win.edge }
        onChosen: what => greeter.power(what)
        onAskingChanged: if (asking !== "") greeter.lookWho()
        warning: greeter.here.length === 0 ? ""
            : qsTr("Still logged in: %1. Programs that are open there will be closed.").arg(
                  greeter.here.map(n => (greeter.users.find(u => u.name === n) || { label: n }).label).join(", "))
    }
    Rectangle {     // before restarting or turning off: who is still logged in
        visible: powerRow.asking !== "" && powerRow.warning !== ""
        anchors { right: parent.right; rightMargin: win.edge; bottom: powerRow.top; bottomMargin: 10 }
        width: Math.min(360 * theme.textScale, win.width - 2 * win.edge); height: stillHere.implicitHeight + 28
        radius: theme.radiusCard
        color: theme.card
        border.color: theme.highContrast ? theme.border : theme.line
        Text {
            id: stillHere
            anchors { left: parent.left; right: parent.right; margins: 16; verticalCenter: parent.verticalCenter }
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: powerRow.warning
            font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
        }
    }
    // The power button of the Pi, while someone is still logged in (greeter.py keeps the system from turning off at once)
    function powerKey() { powerRow.ask("shutdown"); }      // once more: turn off
    Shortcut { sequence: "Power Off"; context: Qt.ApplicationShortcut; autoRepeat: false; enabled: greeter.here.length > 0; onActivated: win.powerKey() }
}
