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

    // The colours of the theme, passed on by the shell (Theme.current)
    readonly property var colors: {
        const fallback = { accent: "#B8304F", dark: "#8E1F3B", soft: "#FBE4EA",
                           sky1: "#FBEDE8", sky2: "#F2D4DA", sky3: "#DCC6D8", sun: "#FFF6F2",
                           hill1: "#E7A9B8", hill2: "#C86A85", hill3: "#7E2E4A" };
        try { return Object.assign(fallback, JSON.parse(Quickshell.env("LYCHEE_LOCK_COLORS") || "{}")); }
        catch (e) { return fallback; }
    }
    readonly property color ink: "#1C2033"
    readonly property color muted: "#5B6072"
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
                    Rectangle { x: 920; y: 210; width: 240; height: 240; radius: 120; color: root.colors.sun }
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
                    anchors.verticalCenterOffset: 40
                    width: 380
                    height: cardCol.implicitHeight + 56
                    radius: 26
                    color: Qt.rgba(1, 1, 1, 0.92)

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
                                color: "#EEF0F4"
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
                                    Keys.onEscapePressed: root.password = ""
                                    Text {
                                        visible: input.text === ""
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: I18n.tr("Password")
                                        color: "#A0A3B1"
                                        font: input.font
                                    }
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: mouse => { input.forceActiveFocus(); mouse.accepted = false; } }
                            }
                            Rectangle {
                                width: 44; height: 44; radius: 22
                                color: goArea.containsMouse ? root.colors.dark : root.colors.accent
                                opacity: root.checking ? 0.6 : 1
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
