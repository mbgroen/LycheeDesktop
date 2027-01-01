import QtQuick
import QtMultimedia
import "../../common/qml"

// A video in the window: it starts by itself, with a button and a line to go through it.
Item {
    id: root
    property url source
    signal menu(Item at, real x, real y)    // right-click or long press on the video
    readonly property bool playing: player.playbackState === MediaPlayer.PlayingState
    function toggle() { if (playing) player.pause(); else player.play(); }
    function clock(ms) {
        const s = Math.floor(ms / 1000), m = Math.floor(s / 60), two = n => String(n).padStart(2, "0");
        return m >= 60 ? Math.floor(m / 60) + ":" + two(m % 60) + ":" + two(s % 60) : m + ":" + two(s % 60);
    }

    MediaPlayer {
        id: player
        objectName: "player"
        source: root.source
        onSourceChanged: if (source.toString() !== "") play()
        videoOutput: out
        audioOutput: AudioOutput {}
        onErrorOccurred: (error, text) => { if (error !== MediaPlayer.NoError) problem.visible = true; }
    }
    Component.onDestruction: player.stop()

    VideoOutput { id: out; anchors { fill: parent; bottomMargin: controls.height + 8 } fillMode: VideoOutput.PreserveAspectFit }
    MouseArea {
        objectName: "filmArea"
        anchors.fill: out
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => { if (e.button === Qt.RightButton) root.menu(this, e.x, e.y); else root.toggle(); }
        onPressAndHold: e => root.menu(this, e.x, e.y)
        onDoubleClicked: e => { if (e.button === Qt.LeftButton) win.wholeScreen(); }
    }
    Text {
        id: problem
        visible: false
        anchors.centerIn: out
        width: Math.min(420, parent.width - 40)
        horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        text: qsTr("This video cannot be played here.")
        font.family: "Inter"; font.pixelSize: theme.textLarge; color: theme.muted
        Accessible.role: Accessible.StaticText; Accessible.name: text
    }
    Row {
        id: controls
        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
        spacing: 12
        RoundBtn {
            objectName: "play"
            label: root.playing ? qsTr("Pause") : qsTr("Play")
            icon: root.playing ? win.icons.paused : win.icons.playing
            onClicked: root.toggle()
        }
        Slider {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(120, Math.min(460, root.width - 240))
            name: qsTr("Place in the video")
            value: player.duration > 0 ? player.position / player.duration : 0
            onMoved: v => { if (player.seekable) player.position = v * player.duration; }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.clock(player.position) + " / " + root.clock(player.duration)
            font.family: "Inter"; font.pixelSize: theme.textHint; font.features: ({ "tnum": 1 }); color: theme.muted
        }
    }
}
