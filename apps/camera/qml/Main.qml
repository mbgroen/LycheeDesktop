import QtQuick
import QtQuick.Window
import QtMultimedia
import "../../common/qml"

// Camera Studio: what the camera sees, with the button under it, and the choices on the right.
// Texts use qsTr(); the translations are in ../i18n and ../../common/i18n.
AppWindow {
    id: win

    width: 1020
    height: 660
    minimumWidth: 840
    minimumHeight: 540
    visible: true
    title: "Camera Studio"

    readonly property string page: studio.mode     // the topic of the help
    readonly property bool there: studio.camera !== ""
    readonly property bool busy: studio.doing !== ""
    readonly property bool running: studio.doing === "video" || studio.doing === "timelapse"
    readonly property string pressName: studio.doing === "countdown" ? qsTr("Cancel")
        : running ? qsTr("Stop")
        : studio.mode === "photo" ? qsTr("Take a photo")
        : studio.mode === "video" ? qsTr("Record a video") : qsTr("Start the timelapse")

    function clock(seconds) {
        const two = n => String(n).padStart(2, "0");
        const h = Math.floor(seconds / 3600);
        return (h ? h + ":" : "") + two(Math.floor(seconds / 60) % 60) + ":" + two(seconds % 60);
    }

    onClosing: close => { close.accepted = studio.mayClose(); }
    Component.onCompleted: { studio.show(video); shutter.forceActiveFocus(); }

    Connections {
        target: studio
        function onSaved(text) { toast.say(text); }
        function onFailed(text) { toast.say(text, true); }
        function onSnapped() { if (theme.fast > 0) flash.restart(); }
        function onCloseNow() { win.close(); }
    }

    // ---- the picture -------------------------------------------------------------
    Rectangle {
        id: stage
        anchors { left: parent.left; right: options.left; top: parent.top; bottom: bar.top; leftMargin: 18; rightMargin: 14; topMargin: 8; bottomMargin: 14 }
        radius: theme.radiusPanel
        color: theme.card
        border.color: theme.line

        VideoOutput {
            id: video
            objectName: "video"
            anchors.fill: parent
            anchors.margins: 12
            visible: win.there && !studio.problem
            fillMode: VideoOutput.PreserveAspectFit
            // Only what you see is mirrored; what is saved is the right way round
            transform: Scale { origin.x: video.width / 2; xScale: studio.mirror ? -1 : 1 }
        }
        Rectangle {
            id: white
            x: video.x + video.contentRect.x; y: video.y + video.contentRect.y
            width: video.contentRect.width; height: video.contentRect.height
            color: "white"
            opacity: 0
            NumberAnimation { id: flash; target: white; property: "opacity"; from: 0.8; to: 0; duration: theme.slow }
        }

        // What is going on, at the top of the picture
        Rectangle {
            objectName: "status"
            visible: win.running || studio.doing === "saving"
            anchors { top: parent.top; topMargin: 24; horizontalCenter: parent.horizontalCenter }
            width: statusRow.implicitWidth + 28
            height: statusRow.implicitHeight + 14
            radius: height / 2
            color: theme.toast
            Row {
                id: statusRow
                anchors.centerIn: parent
                spacing: 9
                Rectangle {
                    visible: win.running
                    anchors.verticalCenter: parent.verticalCenter
                    width: 10; height: 10; radius: 5
                    color: theme.accent
                    border.color: "white"
                }
                Text {
                    text: studio.doing === "video" ? win.clock(studio.elapsed)
                        : studio.doing === "timelapse" ? win.clock(studio.elapsed) + "  ·  " + qsTr("Photos: %1").arg(studio.shots)
                        : studio.progress > 0 ? qsTr("Making the video: %1%").arg(Math.round(studio.progress * 100)) : qsTr("Saving…")
                    font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 })
                    color: "white"
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                }
            }
        }

        Rectangle {
            visible: studio.doing === "countdown"
            anchors.centerIn: parent
            width: 120; height: 120; radius: 60
            color: Qt.alpha(theme.toast, 0.8)
            Text {
                anchors.centerIn: parent
                text: studio.count
                font.family: "Inter"; font.pixelSize: theme.textDisplay * 2; font.weight: Font.Bold; color: "white"
                onTextChanged: if (studio.doing === "countdown") Accessible.announce(String(studio.count))
            }
        }

        // No camera, or one that another program uses
        Column {
            objectName: "nothing"
            visible: !win.there || studio.problem
            anchors.centerIn: parent
            width: Math.min(420, parent.width - 60)
            spacing: 14
            IconTile { anchors.horizontalCenter: parent.horizontalCenter; size: 64; tint: "#8A5BB8"; path: options.cameraIcon }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: win.there ? qsTr("The camera gives no picture") : qsTr("Connect a camera")
                font.family: "Inter"; font.pixelSize: theme.textTitle; font.weight: Font.Bold; color: theme.ink
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: win.there ? qsTr("Maybe another program is using it. Close that program and try again.")
                                : qsTr("A USB camera starts by itself. Connect a camera with a flat cable only while the Pi is off.")
                font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            Btn {
                objectName: "again"
                visible: win.there
                anchors.horizontalCenter: parent.horizontalCenter
                label: qsTr("Try again")
                primary: true
                onClicked: studio.again()
            }
            Btn {
                objectName: "search"
                visible: !win.there
                anchors.horizontalCenter: parent.horizontalCenter
                opacity: studio.searching ? 0.5 : 1
                label: studio.searching ? qsTr("Searching…") : qsTr("Search again")
                onClicked: studio.search()
            }
        }
    }

    // ---- the button, with what it does on the left and the last one on the right --------
    Item {
        id: bar
        anchors { left: stage.left; right: stage.right; bottom: parent.bottom; bottomMargin: 18 }
        height: 68

        Seg {
            id: modes
            objectName: "modes"
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            width: Math.min(implicitWidth, shutter.x - 16)
            enabled: !win.busy
            opacity: enabled ? 1 : 0.5
            name: qsTr("What to make")
            options: [{ value: "photo", label: qsTr("Photo") }, { value: "video", label: qsTr("Video") }, { value: "timelapse", label: qsTr("Timelapse") }]
            value: studio.mode
            onPicked: v => studio.chooseMode(v)
        }

        Rectangle {
            id: shutter
            objectName: "shutter"
            readonly property bool usable: win.there && !studio.problem && studio.doing !== "saving"
            anchors.verticalCenter: parent.verticalCenter
            // In the middle, or beside the modes when their texts are long
            x: Math.max((parent.width - width) / 2, Math.min(modes.implicitWidth + 16, parent.width - width - 116))
            width: 64; height: 64; radius: 32
            color: theme.card
            border.width: 3
            border.color: usable ? theme.accent : theme.track
            opacity: usable ? 1 : 0.5
            scale: press.pressed && theme.fast > 0 ? 0.95 : 1
            Behavior on scale { NumberAnimation { duration: theme.fast; easing.type: Easing.OutCubic } }
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: win.pressName
            Accessible.onPressAction: go()
            Keys.onSpacePressed: e => { if (!e.isAutoRepeat) go(); }
            Keys.onReturnPressed: e => { if (!e.isAutoRepeat) go(); }
            Keys.onEnterPressed: e => { if (!e.isAutoRepeat) go(); }
            function go() { if (usable) studio.press(); }
            FocusRing {}
            Rectangle {
                readonly property bool stops: win.running || studio.doing === "countdown"
                anchors.centerIn: parent
                width: stops ? 24 : 48
                height: width
                radius: stops ? 6 : width / 2    // own
                color: !shutter.usable ? theme.track : press.containsMouse ? theme.deep : theme.accent
                Behavior on width { NumberAnimation { duration: theme.fast; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: theme.fast } }
            }
            MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: shutter.go() }
        }

        Rectangle {
            id: last
            objectName: "last"
            visible: studio.lastPicture !== ""
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: 100; height: 64
            radius: theme.radiusSmall
            color: theme.card
            border.color: lastArea.containsMouse ? theme.accent : theme.line
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: qsTr("Open the last one")
            Accessible.onPressAction: studio.openLast()
            Keys.onSpacePressed: studio.openLast()
            Keys.onReturnPressed: studio.openLast()
            FocusRing {}
            Image { anchors.fill: parent; anchors.margins: 5; source: studio.lastPicture; fillMode: Image.PreserveAspectFit; asynchronous: true }
            MouseArea { id: lastArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: studio.openLast() }
        }
    }

    Options {
        id: options
        objectName: "options"
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom; rightMargin: 22; topMargin: 8; bottomMargin: 18 }
        width: Math.min(340, Math.round(290 * Math.max(1, theme.textScale * 0.9)))
        page: win.page
        locked: win.busy
    }

    Toast { id: toast; anchors.horizontalCenterOffset: (stage.x + stage.width / 2) - parent.width / 2; anchors.bottomMargin: 104 }
}
