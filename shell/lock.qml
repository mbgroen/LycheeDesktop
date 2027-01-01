// The lock screen of Lychee Desktop, in the style of the login screen: the
// landscape of the theme, the time, the date, who is logged in and a password
// field. It uses the session lock of Wayland (ext-session-lock), so nothing
// else on the screens can be seen or used until the password is right.
//
// It runs as a small program of its own, started by the shell (LockScreen.qml):
//   QT_QUICK_BACKEND=software qs -p <shell folder>/lock.qml
// It locks at once, checks the password with PAM, and when it is right it
// unlocks, prints "lychee-lock: unlocked" and stops. As soon as it covers every
// screen it prints "lychee-lock: shown": only then the computer may sleep. If it
// stops in any other way, the screens stay locked (black) and the shell starts it again.
//
// Switch person (Seat.qml): LightDM opens the login screen next to this desktop, which
// stays locked. When the same person logs in there, LightDM comes back to this desktop
// and logind says "unlock": the password was asked a moment ago, so it is not asked twice.
// That word only counts for a desktop that is not on the screen and comes back to it.
//
// Why a program of its own, drawn without the graphics chip: labwc on the Pi
// shows lock surfaces drawn by the graphics chip garbled (their tiled buffers
// are read as plain ones); ordinary windows are fine. Drawn in software it
// looks right, and a lock screen hardly changes, so that costs nothing.

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

ShellRoot {
    id: root

    // The colours of the theme, light or dark, passed on by the shell (LockScreen.qml)
    readonly property var colors: {
        const fallback = { accent: "#B8304F", dark: "#8E1F3B", soft: "#FBE4EA",
                           sky1: "#FBEDE8", sky2: "#F2D4DA", sky3: "#DCC6D8", sun: "#FFF6F2",
                           hill1: "#E7A9B8", hill2: "#C86A85", hill3: "#7E2E4A", night: false, deep: "#8E1F3B",
                           ink: "#221C2B", muted: "#5C5668", faint: "#6B6577", card: "#FFFFFF", field: "#F5ECF1", subtle: "#F8EFF4", danger: "#BF3333", border: "#E9E7EE", hover: "#ECE9F0", high: false, still: false, textScale: 1,
                           textSmall: 13, textBody: 15, textLarge: 17, textTitle: 22, textDisplay: 30, heightControl: 40, heightField: 44, radiusControl: 14, radiusCard: 18, radiusPanel: 24 };
        try { return Object.assign(fallback, JSON.parse(Quickshell.env("LYCHEE_LOCK_COLORS") || "{}")); }
        catch (e) { return fallback; }
    }
    readonly property color ink: colors.ink
    readonly property color muted: colors.muted
    readonly property color card: colors.card
    readonly property color subtle: colors.subtle
    readonly property string font: "Inter"

    // ---- who is logged in ----------------------------------------------------
    readonly property string user: Quickshell.env("USER") || ""
    property string realName: ""
    readonly property string shownName: realName || user
    Process {
        running: root.user !== ""
        command: ["getent", "passwd", root.user]
        stdout: StdioCollector { onStreamFinished: root.realName = (text.split(":")[4] || "").split(",")[0].trim() }
    }

    // ---- the password, shared by the lock screens of all screens ---------------
    property string password: ""
    property string problem: ""
    property bool seen: false       // the eye: show what was typed
    onPasswordChanged: if (password === "") seen = false
    readonly property bool checking: pam.active
    signal failed()
    readonly property bool reader: Quickshell.env("LYCHEE_LOCK_READER") === "1"
    onProblemChanged: if (reader && problem !== "") Speech.say(problem)
    Component.onCompleted: if (reader) Speech.say(I18n.tr("Locked") + ". " + I18n.tr("Password"))
    property bool keysShown: Quickshell.env("LYCHEE_LOCK_KEYS") === "1"    // keys on the screen

    // The PAM service of the package (/etc/pam.d/lychee-lock), or "login" when
    // that is not installed (while developing). For tests in the test window
    // LYCHEE_LOCK_PAM_DIR can point to another folder with a lychee-lock file.
    readonly property string testPamDir: Quickshell.env("LYCHEE_TEST") ? (Quickshell.env("LYCHEE_LOCK_PAM_DIR") || "") : ""
    property bool ownPam: false
    FileView {
        path: "/etc/pam.d/lychee-lock"
        onLoaded: root.ownPam = true
        onLoadFailed: root.ownPam = false
    }

    function tryUnlock() {
        if (root.password === "" || pam.active) return;
        root.problem = "";
        pam.start();
    }

    PamContext {
        id: pam
        user: root.user
        configDirectory: root.testPamDir || "/etc/pam.d"
        config: root.testPamDir || root.ownPam ? "lychee-lock" : "login"
        onPamMessage: {
            if (responseRequired) respond(root.password);
            else if (messageIsError) root.problem = message;
        }
        onCompleted: result => {
            root.password = "";
            if (result === PamResult.Success) {
                root.unlock();
            } else {
                root.problem = I18n.tr("That is not the right password. Try again.");
                root.failed();
            }
        }
        onError: error => {
            root.password = "";
            root.problem = I18n.tr("The password could not be checked.");
            console.warn("lock: PAM error", error);
            root.failed();
        }
    }

    function unlock() {
        root.password = "";
        root.problem = "";
        sessionLock.locked = false;
        done.start();
    }

    // ---- switch person ---------------------------------------------------------
    property bool switching: false      // the login screen is on its way
    function switchPerson() {
        if (switching || checking || !sessionLock.secure) return;       // never before everything is covered
        root.password = "";
        root.problem = "";
        switching = true;
        slow.restart();
        Seat.toLogin();
    }
    function noLogin() {
        switching = false;
        root.problem = I18n.tr("The login screen could not be opened.");
    }
    Timer { id: slow; interval: 20000; onTriggered: if (root.switching) root.noLogin() }
    property bool welcome: false        // the password was right on the login screen
    Timer { id: forget; interval: 5000; onTriggered: root.welcome = false }
    Connections {
        target: Seat
        function onSwitchFailed() { slow.stop(); root.noLogin(); }
        function onUnlockAsked() { if (!Seat.active) { root.welcome = true; forget.restart(); } }
        function onActiveChanged() {
            slow.stop();
            root.switching = false;
            if (Seat.active && root.welcome) root.unlock();
        }
    }

    // Let the compositor take the unlock first, then tell the shell and stop
    Timer {
        id: done
        interval: 150
        onTriggered: { console.info("lychee-lock: unlocked"); Qt.quit(); }
    }

    // The compositor covers every screen from "secure" on, first in one colour. Then wait
    // until the lock screen itself is drawn on each: that is what a screen keeps showing
    // while the computer sleeps and what comes back first. A screen that is off draws
    // nothing, so not longer than two seconds; it is covered anyway
    property int drawn: 0
    Timer {
        id: shown
        property int turns: 0
        interval: 200
        repeat: true
        onTriggered: {
            const ready = root.drawn >= Quickshell.screens.length;
            if (!ready && ++turns < 10) return;
            if (ready && turns < 100) { turns = 100; return; }     // one turn more, for the compositor
            stop();
            if (sessionLock.secure) console.info("lychee-lock: shown");
        }
    }

    // ---- new notifications, if Settings → Notifications allows it --------------
    property var notes: []
    FileView {
        path: Quickshell.env("LYCHEE_LOCK_NOTES") || ""
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { root.notes = JSON.parse(text()); } catch (e) { root.notes = []; }
        }
    }

    // ---- the lock itself -------------------------------------------------------
    WlSessionLock {
        id: sessionLock
        locked: true
        onSecureChanged: if (secure) shown.start()

        WlSessionLockSurface {
            color: root.colors.sky3

            Item {
                id: screen
                anchors.fill: parent
                property bool drawn: false
                Connections {
                    target: screen.Window.window
                    function onFrameSwapped() { if (!screen.drawn) { screen.drawn = true; root.drawn++; } }
                }

                SystemClock { id: clock; precision: SystemClock.Minutes }

                // The landscape, as the desktop and the login screen draw it
                Landscape { anchors.fill: parent; colors: root.colors; night: root.colors.night === true }

                // Where the time and the card go (as on the login screen)
                readonly property real edge: height < 700 ? 16 : 24
                readonly property real foot: Math.max(root.colors.heightControl, root.colors.textBody + 24)     // the bottom row
                readonly property real noteHeight: Math.max(52, root.colors.textSmall * 1.25 + root.colors.textBody * 1.25 + 16)
                LoginLayout {
                    id: place
                    width: screen.width; height: screen.height
                    bottom: root.keysShown ? keys.y - 8 : screen.height - screen.foot - 1.5 * screen.edge
                    clock: 76 * 1.22 + 2 + root.colors.textTitle * 1.25
                    need: 56 + 76 + 14 + root.colors.textLarge * 1.25 + 14 + field.height
                    extra: root.notes.length ? 6 + root.notes.length * (screen.noteHeight + 8) : 0
                }

                // The time and the date
                Column {
                    id: time
                    visible: place.clockShown
                    width: place.side ? place.half : screen.width
                    x: place.side ? place.gap : 0
                    y: place.side ? Math.max(4, (place.bottom - height - (notes.visible ? notes.height + 14 : 0)) / 2) : place.top
                    spacing: 2
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: Formats.time(clock.date)
                        font { family: root.font; weight: Font.Bold
                               pixelSize: place.side ? Math.round(Math.min(76, screen.width * 0.095, place.bottom * 0.42)) : 76 }       // own: the clock
                        color: root.ink
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        maximumLineCount: place.compact ? 1 : 2
                        fontSizeMode: Text.HorizontalFit; minimumPixelSize: 13
                        text: { const d = Qt.locale().toString(clock.date, "dddd d MMMM"); return d.charAt(0).toUpperCase() + d.slice(1); }
                        font { family: root.font; pixelSize: root.colors.textTitle; weight: Font.Medium }
                        color: root.ink
                    }
                }

                // Who is logged in, and the password
                Rectangle {
                    id: card
                    property real nudge: 0
                    x: place.cardX(width) + nudge
                    y: place.cardY(height)
                    width: Math.min(380 * root.colors.textScale, place.side ? place.half : screen.width - 32)
                    height: cardCol.implicitHeight + (place.compact ? 24 : 56)
                    radius: root.colors.radiusPanel
                    color: Qt.alpha(root.card, root.colors.high ? 1 : 0.94)
                    border.width: root.colors.high ? 1 : 0
                    border.color: root.colors.border

                    Column {
                        id: cardCol
                        anchors.centerIn: parent
                        width: parent.width - (place.compact ? 32 : 56)
                        spacing: place.compact ? 8 : 14

                        Rectangle {   // the first letter of the name
                            visible: !place.compact
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 76; height: 76; radius: 38
                            color: root.colors.soft
                            Text {
                                anchors.centerIn: parent
                                text: root.shownName.charAt(0).toUpperCase()
                                font { family: root.font; pixelSize: root.colors.textDisplay; weight: Font.Bold }
                                color: root.colors.dark
                            }
                        }
                        Text {
                            // With the keys on a low screen what went wrong takes its place
                            visible: !place.compact || (root.problem === "" && !root.checking)
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: root.shownName
                            font { family: root.font; pixelSize: root.colors.textLarge; weight: Font.DemiBold }
                            color: root.ink
                        }
                        Row {
                            width: parent.width
                            spacing: 8
                            Rectangle {
                                id: field
                                width: parent.width - goBtn.width - 8
                                height: Math.max(root.colors.heightField, root.colors.textLarge + 24)
                                radius: root.colors.radiusControl
                                color: root.colors.field
                                border.width: 2
                                border.color: input.activeFocus ? root.colors.accent : "transparent"
                                opacity: root.checking ? 0.6 : 1
                                TextInput {
                                    id: input
                                    anchors { fill: parent; leftMargin: 16; rightMargin: 46 }
                                    verticalAlignment: TextInput.AlignVCenter
                                    echoMode: root.seen ? TextInput.Normal : TextInput.Password
                                    passwordCharacter: "•"
                                    font { family: root.font; pixelSize: root.colors.textLarge }
                                    color: root.ink
                                    selectionColor: root.colors.accent
                                    clip: true
                                    focus: true
                                    readOnly: root.checking
                                    // One text for all screens: typing on one shows on every one
                                    text: root.password
                                    onTextChanged: { if (text !== root.password) { root.password = text; root.problem = ""; } }
                                    onAccepted: root.tryUnlock()
                                    Accessible.role: Accessible.EditableText
                                    Accessible.passwordEdit: true
                                    Accessible.name: I18n.tr("Password")
                                    Keys.onEscapePressed: root.password = ""
                                    // No pasting here, on purpose: with the eye, anyone could read what was copied. And a password is never copied
                                    Keys.onPressed: e => { if ([StandardKey.Paste, StandardKey.Copy, StandardKey.Cut].some(k => e.matches(k))) e.accepted = true; }
                                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.MiddleButton }
                                    Text {
                                        visible: input.text === ""
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: I18n.tr("Password")
                                        color: root.colors.faint
                                        font: input.font
                                    }
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: mouse => { input.forceActiveFocus(); mouse.accepted = false; } }
                                Rectangle {     // the eye
                                    anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                                    width: 34; height: 34; radius: height / 2
                                    color: eyeArea.containsMouse ? root.colors.hover : "transparent"
                                    activeFocusOnTab: true
                                    Accessible.role: Accessible.CheckBox
                                    Accessible.name: I18n.tr("Show the password")
                                    Accessible.checkable: true
                                    Accessible.checked: root.seen
                                    Accessible.onPressAction: root.seen = !root.seen
                                    Keys.onSpacePressed: root.seen = !root.seen
                                    Keys.onReturnPressed: root.seen = !root.seen
                                    Ring { name: I18n.tr("Show the password") }
                                    LineIcon { anchors.centerIn: parent; size: 20; color: root.seen ? root.colors.dark : root.muted
                                               path: "M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12zM12 9.2a2.8 2.8 0 1 0 0 5.6 2.8 2.8 0 0 0 0-5.6z" + (root.seen ? "" : "M4 20L20 4") }
                                    MouseArea { id: eyeArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.seen = !root.seen; input.forceActiveFocus(); } }
                                }
                            }
                            Rectangle {
                                id: goBtn
                                anchors.verticalCenter: parent.verticalCenter
                                width: root.colors.heightField; height: width; radius: width / 2
                                activeFocusOnTab: true
                                Keys.onSpacePressed: root.tryUnlock()
                                Keys.onReturnPressed: root.tryUnlock()
                                Ring { name: I18n.tr("Unlock") }
                                color: goArea.containsMouse ? root.colors.deep : root.colors.accent
                                opacity: root.checking ? 0.6 : 1
                                Accessible.role: Accessible.Button
                                Accessible.name: I18n.tr("Unlock")
                                Accessible.onPressAction: root.tryUnlock()
                                LineIcon { anchors.centerIn: parent; path: "M5 12h14M13 6l6 6-6 6"; color: "white"; size: 20; stroke: 2.2 }
                                MouseArea { id: goArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.tryUnlock() }
                            }
                        }
                        Text {
                            width: parent.width
                            visible: text !== ""
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            text: root.checking || root.switching ? I18n.tr("One moment…") : root.problem
                            font { family: root.font; pixelSize: root.colors.textBody }
                            color: root.checking || root.switching ? root.muted : root.colors.danger
                        }
                    }

                    Connections {
                        target: root
                        function onFailed() { if (!root.colors.still) shake.restart(); input.forceActiveFocus(); }
                    }
                    SequentialAnimation {
                        id: shake
                        NumberAnimation { target: card; property: "nudge"; to: -10; duration: 50 }   // own: a shake of the head
                        NumberAnimation { target: card; property: "nudge"; to: 10; duration: 80 }   // own
                        NumberAnimation { target: card; property: "nudge"; to: 0; duration: 50 }   // own: a shake of the head
                    }
                }

                // New notifications, under the password, or under the time when that is next to it
                Column {
                    id: notes
                    readonly property real room: place.side ? place.bottom - time.height - 30 : place.bottom - card.y - card.height - 14
                    readonly property int fit: Math.max(0, Math.floor((room + 8) / (screen.noteHeight + 8)))
                    visible: !place.compact && root.notes.length > 0
                    width: card.width
                    x: place.side ? time.x + (time.width - width) / 2 : card.x - card.nudge
                    y: place.side ? time.y + time.height + 14 : card.y + card.height + 14
                    spacing: 8
                    Repeater {
                        model: root.notes.slice(0, notes.fit)
                        Rectangle {
                            required property var modelData
                            width: parent.width; height: screen.noteHeight; radius: root.colors.radiusCard
                            color: Qt.alpha(root.card, root.colors.high ? 1 : 0.88)
                            Column {
                                anchors { left: parent.left; right: parent.right; margins: 16; verticalCenter: parent.verticalCenter }
                                spacing: 1
                                Text {
                                    width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                                    text: modelData.app || I18n.tr("Notification")
                                    font { family: root.font; pixelSize: root.colors.textSmall }
                                    color: root.muted
                                }
                                Text {
                                    width: parent.width; elide: Text.ElideRight; maximumLineCount: 1; textFormat: Text.PlainText
                                    text: modelData.title
                                    font { family: root.font; pixelSize: root.colors.textBody; weight: Font.DemiBold }
                                    color: root.ink
                                }
                            }
                        }
                    }
                }

                // Keys on the screen, for who has no keyboard at hand
                ScreenKeys {
                    id: keys
                    visible: root.keysShown
                    x: (screen.width - width) / 2
                    y: screen.height - screen.foot - 1.5 * screen.edge - height
                    color: Qt.rgba(root.subtle.r, root.subtle.g, root.subtle.b, 0.94)
                    ink: root.ink
                    keyColor: root.card
                    accent: root.colors.accent
                    names: ({ shift: I18n.tr("Shift"), back: I18n.tr("Erase"), space: I18n.tr("Space"), enter: I18n.tr("Unlock") })
                    onTyped: t => { if (!root.checking) { root.password += t; root.problem = ""; } }
                    onErased: if (!root.checking) root.password = root.password.slice(0, -1)
                    onEntered: root.tryUnlock()
                }
                Rectangle {
                    anchors { left: parent.left; bottom: parent.bottom; margins: screen.edge }
                    width: 48; height: screen.foot; radius: height / 2
                    activeFocusOnTab: true
                    Keys.onSpacePressed: root.keysShown = !root.keysShown
                    Keys.onReturnPressed: root.keysShown = !root.keysShown
                    Ring { name: I18n.tr("On-screen keyboard") }
                    color: root.keysShown ? root.colors.accent : Qt.alpha(root.card, root.colors.high ? 1 : 0.86)
                    Accessible.role: Accessible.Button
                    Accessible.name: I18n.tr("On-screen keyboard")
                    Accessible.onPressAction: root.keysShown = !root.keysShown
                    LineIcon { anchors.centerIn: parent; path: "M4 6h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1zM7 10h.01M11 10h.01M15 10h.01M8 14h8"; color: root.keysShown ? "white" : root.ink }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.keysShown = !root.keysShown }
                }

                // Someone else logs in; this desktop stays as it is, locked
                Rectangle {
                    id: switchBtn
                    visible: Seat.canSwitch
                    anchors { right: parent.right; bottom: parent.bottom; margins: screen.edge }
                    readonly property bool words: screen.width >= 760 * root.colors.textScale     // own: next to the lock in the middle
                    width: words ? switchRow.implicitWidth + 32 : 48; height: screen.foot; radius: height / 2
                    activeFocusOnTab: true
                    Keys.onSpacePressed: root.switchPerson()
                    Keys.onReturnPressed: root.switchPerson()
                    Keys.onEnterPressed: root.switchPerson()
                    Ring { name: I18n.tr("Switch person") }
                    color: switchArea.containsMouse ? root.card : Qt.alpha(root.card, root.colors.high ? 1 : 0.86)
                    border.width: root.colors.high ? 1 : 0
                    border.color: root.colors.border
                    opacity: root.switching ? 0.6 : 1
                    Accessible.role: Accessible.Button
                    Accessible.name: I18n.tr("Switch person")
                    Accessible.onPressAction: root.switchPerson()
                    Row {
                        id: switchRow
                        anchors.centerIn: parent
                        spacing: 9
                        LineIcon { anchors.verticalCenter: parent.verticalCenter; color: root.ink
                                   path: "M9 11a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zM2.5 20a6.5 6.5 0 0 1 13 0M16 4.3a3.5 3.5 0 0 1 0 6.4M18 14.2a6.5 6.5 0 0 1 3.5 5.8" }
                        Text {
                            visible: switchBtn.words
                            anchors.verticalCenter: parent.verticalCenter
                            text: I18n.tr("Switch person")
                            font { family: root.font; pixelSize: root.colors.textBody; weight: Font.DemiBold }
                            color: root.ink
                        }
                    }
                    MouseArea { id: switchArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.switchPerson() }
                }

                // A small lock at the bottom, so it is clear what this screen is
                Rectangle {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: screen.edge }
                    height: screen.foot; radius: height / 2
                    width: lockRow.implicitWidth + 32
                    color: root.colors.high ? root.card : Qt.rgba(1, 1, 1, 0.16)
                    border.color: root.colors.high ? root.colors.border : Qt.rgba(1, 1, 1, 0.28)
                    Row {
                        id: lockRow
                        anchors.centerIn: parent
                        spacing: 9
                        LineIcon { anchors.verticalCenter: parent.verticalCenter; path: "M7 11V8a5 5 0 0 1 10 0v3M6 11h12v9H6z"; size: 16; stroke: 2; color: locked.color }
                        Text {
                            id: locked
                            anchors.verticalCenter: parent.verticalCenter
                            text: I18n.tr("Locked")
                            font { family: root.font; pixelSize: root.colors.textBody; weight: Font.DemiBold }
                            color: root.colors.high ? root.ink : "white"
                        }
                    }
                }

                Component.onCompleted: input.forceActiveFocus()
            }
        }
    }

    // The line around what the Tab key reached (like FocusRing.qml, which uses the shell's theme)
    component Ring: Rectangle {
        property string name: ""
        anchors { fill: parent; margins: -3 }
        radius: height / 2
        visible: parent.activeFocus
        onVisibleChanged: if (visible && root.reader) Speech.say(name)
        color: "transparent"
        border { width: 2; color: root.ink }
    }

    // A line icon (like Icon.qml, which uses the shell's theme)
    component LineIcon: Item {
        id: icon
        property string path: ""
        property color color: "white"
        property real size: 18
        property real stroke: 1.8
        width: size; height: size
        Shape {
            width: 24; height: 24
            scale: icon.size / 24
            transformOrigin: Item.TopLeft
            ShapePath {
                strokeColor: icon.color
                strokeWidth: icon.stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: icon.path }
            }
        }
    }
}
