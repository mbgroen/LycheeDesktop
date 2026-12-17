import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// The background: a sky and three soft hills in the colours of the theme
// (at night, in dark mode: a dark sky with stars and a moon), or a picture chosen in Settings (~/.config/lychee/wallpaper).
PanelWindow {
    id: root

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "lychee-wallpaper"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.landscape.sky3

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.landscape.sky1; Behavior on color { ColorAnimation { duration: 400 } } }
            GradientStop { position: 0.55; color: Theme.landscape.sky2; Behavior on color { ColorAnimation { duration: 400 } } }
            GradientStop { position: 1.0; color: Theme.landscape.sky3; Behavior on color { ColorAnimation { duration: 400 } } }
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

        // Night: stars, and a soft glow around the moon
        Item {
            anchors.fill: parent
            opacity: Theme.isDark ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 400 } }
            Repeater {
                // Always the same sky: positions from a small fixed random series
                model: {
                    let seed = 7, out = [];
                    const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
                    while (out.length < 90) {
                        const x = rnd() * 1440, y = rnd() * 520, s = rnd();
                        if (Math.hypot(x - 1040, y - 330) < 170) continue;   // not on the moon
                        out.push({ x: x, y: y, size: s < 0.85 ? 2 : 3, glow: 0.35 + rnd() * 0.65 });
                    }
                    return out;
                }
                Rectangle {
                    required property var modelData
                    x: modelData.x; y: modelData.y
                    width: modelData.size; height: modelData.size; radius: modelData.size / 2
                    color: "#FFFFFF"
                    opacity: modelData.glow
                }
            }
            Repeater {   // a soft glow: a few faint rings
                model: [150, 128, 108, 94]
                Rectangle {
                    required property int modelData
                    x: 1040 - modelData; y: 330 - modelData; width: 2 * modelData; height: 2 * modelData; radius: modelData
                    color: Theme.landscape.sun
                    opacity: 0.035
                }
            }
        }

        Rectangle {   // the sun, or at night a smaller moon
            property real r: Theme.isDark ? 80 : 120
            x: 1040 - r; y: 330 - r; width: 2 * r; height: 2 * r; radius: r
            color: Theme.landscape.sun
            Behavior on color { ColorAnimation { duration: 400 } }
            Behavior on r { NumberAnimation { duration: 400 } }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillColor: Theme.landscape.hill1
                PathSvg { path: "M0 560 C240 470 420 520 640 480 S1080 400 1440 470 V900 H0 Z" }
            }
            ShapePath {
                strokeWidth: -1
                fillColor: Theme.landscape.hill2
                PathSvg { path: "M0 650 C300 580 520 640 760 600 S1200 540 1440 600 V900 H0 Z" }
            }
            ShapePath {
                strokeWidth: -1
                fillColor: Theme.landscape.hill3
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
