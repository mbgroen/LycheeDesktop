import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// The background: a sky and three soft hills in the colours of the theme,
// or a picture chosen in Settings (~/.config/lychee/wallpaper).
PanelWindow {
    id: root

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "lychee-wallpaper"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.current.sky3

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.current.sky1; Behavior on color { ColorAnimation { duration: 400 } } }
            GradientStop { position: 0.55; color: Theme.current.sky2; Behavior on color { ColorAnimation { duration: 400 } } }
            GradientStop { position: 1.0; color: Theme.current.sky3; Behavior on color { ColorAnimation { duration: 400 } } }
        }
    }

    // Drawn at 1440×900 and scaled evenly to cover the screen (like a photo
    // set to "fill"), so the sun stays round on every screen shape.
    readonly property real fill: Math.max(width / 1440, height / 900)

    Item {
        width: 1440
        height: 900
        x: (root.width - 1440 * root.fill) / 2
        y: root.height - 900 * root.fill
        transform: Scale { xScale: root.fill; yScale: root.fill }

        Rectangle {
            x: 1040 - 120; y: 330 - 120; width: 240; height: 240; radius: 120
            color: Theme.current.sun
            Behavior on color { ColorAnimation { duration: 400 } }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillColor: Theme.current.hill1
                PathSvg { path: "M0 560 C240 470 420 520 640 480 S1080 400 1440 470 V900 H0 Z" }
            }
            ShapePath {
                strokeWidth: -1
                fillColor: Theme.current.hill2
                PathSvg { path: "M0 650 C300 580 520 640 760 600 S1200 540 1440 600 V900 H0 Z" }
            }
            ShapePath {
                strokeWidth: -1
                fillColor: Theme.current.hill3
                PathSvg { path: "M0 760 C260 700 560 760 860 720 S1240 680 1440 720 V900 H0 Z" }
            }
        }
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
        anchors.fill: parent
        visible: root.picture !== "" && status === Image.Ready
        source: root.picture !== "" ? "file://" + root.picture : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: root.width
    }
}
