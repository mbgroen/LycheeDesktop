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
                           ink: "#221C2B", muted: "#5C5668", faint: "#6B6577", card: "#FFFFFF", field: "#F5ECF1", subtle: "#F8EFF4", still: false,
                           textSmall: 13, textBody: 15, textLarge: 17, textTitle: 22, textDisplay: 30, radiusControl: 14, radiusCard: 18, radiusPanel: 24 };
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
                root.problem = "";
                sessionLock.locked = false;
                done.start();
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

                // The time and the date
                Column {
                    visible: !root.keysShown || y + height < card.y    // no room on a low screen
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: screen.height * 0.1
                    spacing: 2
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Formats.time(clock.date)
                        font { family: root.font; pixelSize: 76; weight: Font.Bold }       // own: the clock
                        color: root.ink
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: { const d = Qt.locale().toString(clock.date, "dddd d MMMM"); return d.charAt(0).toUpperCase() + d.slice(1); }
                        font { family: root.font; pixelSize: root.colors.textTitle; weight: Font.Medium }
                        color: root.ink
                    }
                }

                // Who is logged in, and the password
                Rectangle {
                    id: card
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: root.keysShown ? Math.min(40, screen.height / 2 - 80 - keys.height - 20 - height / 2) : 40   // above the keys
                    width: 380
                    height: cardCol.implicitHeight + 56
                    radius: root.colors.radiusPanel
                    color: Qt.rgba(root.card.r, root.card.g, root.card.b, 0.92)

                    Column {
                        id: cardCol
                        anchors.centerIn: parent
                        width: parent.width - 56
                        spacing: 14

                        Rectangle {   // the first letter of the name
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
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.shownName
                            font { family: root.font; pixelSize: root.colors.textLarge; weight: Font.DemiBold }
                            color: root.ink
                        }
                        Row {
                            width: parent.width
                            spacing: 8
                            Rectangle {
                                width: parent.width - 52
                                height: 44
                                radius: root.colors.radiusControl
                                color: root.colors.field
                                border.width: 2
                                border.color: input.activeFocus ? root.colors.accent : "transparent"
                                opacity: root.checking ? 0.6 : 1
                                TextInput {
                                    id: input
                                    anchors { fill: parent; leftMargin: 16; rightMargin: 12 }
                                    verticalAlignment: TextInput.AlignVCenter
                                    echoMode: TextInput.Password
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
                                    Text {
                                        visible: input.text === ""
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: I18n.tr("Password")
                                        color: root.colors.faint
                                        font: input.font
                                    }
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: mouse => { input.forceActiveFocus(); mouse.accepted = false; } }
                            }
                            Rectangle {
                                width: 44; height: 44; radius: root.colors.radiusPanel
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
                            text: root.checking ? I18n.tr("One moment…") : root.problem
                            font { family: root.font; pixelSize: root.colors.textBody }
                            color: root.checking ? root.muted : root.colors.dark
                        }
                    }

                    Connections {
                        target: root
                        function onFailed() { if (!root.colors.still) shake.restart(); input.forceActiveFocus(); }
                    }
                    SequentialAnimation {
                        id: shake
                        NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: -10; duration: 50 }   // own: a shake of the head
                        NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 10; duration: 80 }   // own
                        NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 0; duration: 50 }   // own: a shake of the head
                    }
                }

                // New notifications, under the password
                Column {
                    anchors { horizontalCenter: parent.horizontalCenter; top: card.bottom; topMargin: 14 }
                    width: card.width
                    spacing: 8
                    Repeater {
                        model: root.notes
                        Rectangle {
                            required property var modelData
                            width: parent.width; height: 52; radius: root.colors.radiusCard
                            color: Qt.rgba(root.card.r, root.card.g, root.card.b, 0.85)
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
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 80 }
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
                    anchors { left: parent.left; bottom: parent.bottom; margins: 24 }
                    width: 48; height: 40; radius: root.colors.radiusPanel
                    color: root.keysShown ? root.colors.accent : Qt.rgba(root.card.r, root.card.g, root.card.b, 0.8)
                    Accessible.role: Accessible.Button
                    Accessible.name: I18n.tr("On-screen keyboard")
                    Accessible.onPressAction: root.keysShown = !root.keysShown
                    LineIcon { anchors.centerIn: parent; path: "M4 6h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1zM7 10h.01M11 10h.01M15 10h.01M8 14h8"; color: root.keysShown ? "white" : root.ink }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.keysShown = !root.keysShown }
                }

                // A small lock at the bottom, so it is clear what this screen is
                Rectangle {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 24 }
                    height: 40; radius: root.colors.radiusPanel
                    width: lockRow.implicitWidth + 32
                    color: Qt.rgba(1, 1, 1, 0.16)
                    border.color: Qt.rgba(1, 1, 1, 0.28)
                    Row {
                        id: lockRow
                        anchors.centerIn: parent
                        spacing: 9
                        LineIcon { anchors.verticalCenter: parent.verticalCenter; path: "M7 11V8a5 5 0 0 1 10 0v3M6 11h12v9H6z"; size: 16; stroke: 2; color: "white" }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: I18n.tr("Locked")
                            font { family: root.font; pixelSize: root.colors.textBody; weight: Font.DemiBold }
                            color: "white"
                        }
                    }
                }

                Component.onCompleted: input.forceActiveFocus()
            }
        }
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
