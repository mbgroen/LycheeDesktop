// The lock screen of Lychee Desktop, in the style of the login screen: the
// landscape of the theme, the time, the date, who is logged in and a password
// field. It uses the session lock of Wayland (ext-session-lock), so nothing
// else on the screens can be seen or used until the password is right.
//
// It runs as a small program of its own, started by the shell (LockScreen.qml):
//   QT_QUICK_BACKEND=software qs -p <shell folder>/lock.qml
// It locks at once, checks the password with PAM, and when it is right it
// unlocks, prints "lychee-lock: unlocked" and stops. If it stops in any other way, the
// screens stay locked (black) and the shell starts it again.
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
                           ink: "#1C2033", muted: "#5B6072", faint: "#A0A3B1", card: "#FFFFFF", field: "#EEF0F4", subtle: "#F3F4F8" };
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

        WlSessionLockSurface {
            color: root.colors.sky3

            Item {
                id: screen
                anchors.fill: parent

                SystemClock { id: clock; precision: SystemClock.Minutes }

                // The landscape, as the desktop and the login screen draw it
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: root.colors.sky1 }
                        GradientStop { position: 0.55; color: root.colors.sky2 }
                        GradientStop { position: 1.0; color: root.colors.sky3 }
                    }
                }
                Item {
                    id: scene
                    readonly property real fill: Math.max(screen.width / 1440, screen.height / 900)
                    width: 1440; height: 900
                    x: (screen.width - 1440 * fill) / 2
                    y: screen.height - 900 * fill
                    transform: Scale { xScale: scene.fill; yScale: scene.fill }
                    Repeater {   // at night: stars (the same sky as the desktop)
                        model: {
                            if (!root.colors.night) return [];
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
                        model: root.colors.night ? [150, 128, 108, 94] : []
                        Rectangle {
                            required property int modelData
                            x: 1040 - modelData; y: 330 - modelData; width: 2 * modelData; height: 2 * modelData; radius: modelData
                            color: root.colors.sun; opacity: 0.035
                        }
                    }
                    Rectangle {   // the sun, or a smaller moon at night
                        readonly property real r: root.colors.night ? 80 : 120
                        x: 1040 - r; y: 330 - r; width: 2 * r; height: 2 * r; radius: r; color: root.colors.sun
                    }
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath { strokeWidth: -1; fillColor: root.colors.hill1; PathSvg { path: "M0 560 C240 470 420 520 640 480 S1080 400 1440 470 V900 H0 Z" } }
                        ShapePath { strokeWidth: -1; fillColor: root.colors.hill2; PathSvg { path: "M0 650 C300 580 520 640 760 600 S1200 540 1440 600 V900 H0 Z" } }
                        ShapePath { strokeWidth: -1; fillColor: root.colors.hill3; PathSvg { path: "M0 760 C260 700 560 760 860 720 S1240 680 1440 720 V900 H0 Z" } }
                    }
                }

                // The time and the date
                Column {
                    visible: !root.keysShown || y + height < card.y    // no room on a low screen
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: screen.height * 0.1
                    spacing: 2
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Qt.formatTime(clock.date, "HH:mm")
                        font { family: root.font; pixelSize: 76; weight: Font.Bold }
                        color: root.ink
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: { const d = Qt.locale().toString(clock.date, "dddd d MMMM"); return d.charAt(0).toUpperCase() + d.slice(1); }
                        font { family: root.font; pixelSize: 20; weight: Font.Medium }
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
                    radius: 26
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
                                font { family: root.font; pixelSize: 32; weight: Font.Bold }
                                color: root.colors.dark
                            }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.shownName
                            font { family: root.font; pixelSize: 18; weight: Font.DemiBold }
                            color: root.ink
                        }
                        Row {
                            width: parent.width
                            spacing: 8
                            Rectangle {
                                width: parent.width - 52
                                height: 44
                                radius: 14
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
                                    font { family: root.font; pixelSize: 15 }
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
                                width: 44; height: 44; radius: 22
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
                            font { family: root.font; pixelSize: 13 }
                            color: root.checking ? root.muted : root.colors.dark
                        }
                    }

                    Connections {
                        target: root
                        function onFailed() { shake.restart(); input.forceActiveFocus(); }
                    }
                    SequentialAnimation {
                        id: shake
                        NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: -10; duration: 50 }
                        NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 10; duration: 80 }
                        NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 0; duration: 50 }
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
                            width: parent.width; height: 52; radius: 16
                            color: Qt.rgba(root.card.r, root.card.g, root.card.b, 0.85)
                            Column {
                                anchors { left: parent.left; right: parent.right; margins: 16; verticalCenter: parent.verticalCenter }
                                spacing: 1
                                Text {
                                    width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                                    text: modelData.app || I18n.tr("Notification")
                                    font { family: root.font; pixelSize: 11 }
                                    color: root.muted
                                }
                                Text {
                                    width: parent.width; elide: Text.ElideRight; maximumLineCount: 1; textFormat: Text.PlainText
                                    text: modelData.title
                                    font { family: root.font; pixelSize: 13; weight: Font.DemiBold }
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
                    width: 48; height: 40; radius: 20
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
                    height: 40; radius: 20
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
                            font { family: root.font; pixelSize: 13; weight: Font.DemiBold }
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
