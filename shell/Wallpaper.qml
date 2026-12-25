import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// The background: the landscape in the colours of the theme (Landscape.qml;
// at night, in dark mode: a dark sky with stars and a moon), or a picture chosen in Settings (~/.config/lychee/wallpaper).
PanelWindow {
    id: root

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "lychee-wallpaper"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.landscape.sky3

    Landscape {
        anchors.fill: parent
        visible: photo.status !== Image.Ready || !photo.visible
        colors: Theme.landscape
        night: Theme.isDark
        fade: Theme.slow
    }

    // A picture chosen in Settings covers the landscape
    property string picture: ""
    FileView {
        id: choice
        path: Quickshell.env("HOME") + "/.config/lychee/wallpaper"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { root.picture = text().trim(); retry.stop(); }
        onLoadFailed: { root.picture = ""; retry.start(); }   // not there yet: look again soon
    }
    Timer { id: retry; interval: 2000; repeat: true; onTriggered: choice.reload() }
    Image {
        id: photo
        anchors.fill: parent
        visible: root.picture !== "" && status === Image.Ready
        source: root.picture !== "" ? "file://" + root.picture : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: root.width
    }
}
