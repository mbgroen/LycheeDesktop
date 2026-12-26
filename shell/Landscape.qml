import QtQuick
import QtQuick.Shapes

// The landscape of a theme: a sky with a glowing sun, thin clouds and hills that fade into the mist;
// at night stars and a moon. Kept simple on purpose: three small trees in the colour
// of the hills, and nothing in front. One drawing for the background, the lock and login
// screens, Setup and the small pictures of the themes (the apps import it from this folder).
// Only plain gradients, no effects: the lock screen is drawn in software.
Item {
    id: root

    // sky1 sky2 sky3 sun hill1 hill2 hill3, as in Theme.qml
    property var colors: ({ sky1: "#FBEDE8", sky2: "#F2D4DA", sky3: "#DCC6D8", sun: "#FFF6F2",
                            hill1: "#E7A9B8", hill2: "#C86A85", hill3: "#7E2E4A" })
    property bool night: false
    property bool hills: true          // the quick panel shows only the sky
    property bool detailed: true       // small pictures leave the stars and clouds out
    property int fade: 0               // milliseconds to change to other colours
    clip: true

    // The colours by name, so each can fade to the next theme
    property color sky1: colors.sky1
    property color sky2: colors.sky2
    property color sky3: colors.sky3
    property color sun: colors.sun
    property color hill1: colors.hill1
    property color hill2: colors.hill2
    property color hill3: colors.hill3
    Behavior on sky1 { enabled: root.fade > 0; ColorAnimation { duration: root.fade } }
    Behavior on sky2 { enabled: root.fade > 0; ColorAnimation { duration: root.fade } }
    Behavior on sky3 { enabled: root.fade > 0; ColorAnimation { duration: root.fade } }
    Behavior on sun { enabled: root.fade > 0; ColorAnimation { duration: root.fade } }
    Behavior on hill1 { enabled: root.fade > 0; ColorAnimation { duration: root.fade } }
    Behavior on hill2 { enabled: root.fade > 0; ColorAnimation { duration: root.fade } }
    Behavior on hill3 { enabled: root.fade > 0; ColorAnimation { duration: root.fade } }

    function mix(a, b, p) { return Qt.rgba(a.r * (1 - p) + b.r * p, a.g * (1 - p) + b.g * p, a.b * (1 - p) + b.b * p, 1); }
    function clear(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }

    // A hill: lit along the ridge, and lighter again where the mist hangs in the valley
    component Hill: Shape {
        id: hill
        property string path
        property color tint
        property color light: root.sun
        property color mist: root.sky2
        property real ridge              // the height of the ridge
        property real depth: 220         // from the ridge to the mist
        property real haze: 0.35
        width: 1440; height: 900
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: 0; y1: hill.ridge; x2: 0; y2: hill.ridge + hill.depth
                GradientStop { position: 0.0; color: root.mix(hill.tint, hill.light, root.night ? 0.10 : 0.20) }
                GradientStop { position: 0.35; color: hill.tint }
                GradientStop { position: 1.0; color: root.mix(hill.tint, hill.mist, hill.haze) }
            }
            PathSvg { path: hill.path }
        }
    }

    // A small round tree, far away. x and y: where it stands
    component Tree: Item {
        id: tree
        property color tint
        transformOrigin: Item.TopLeft
        Rectangle { x: -3; y: -34; width: 6; height: 38; radius: 2; color: tree.tint }
        Repeater {
            model: [[-19, -46, 19], [17, -44, 18], [-2, -62, 25], [0, -42, 20]]
            Rectangle {
                required property var modelData
                x: modelData[0] - modelData[2]; y: modelData[1] - modelData[2]
                width: 2 * modelData[2]; height: width; radius: modelData[2]
                color: tree.tint
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.sky1 }
            GradientStop { position: 0.55; color: root.sky2 }
            GradientStop { position: 1.0; color: root.sky3 }
        }
    }

    // Drawn at 1440×900 and scaled evenly to cover the whole (like a photo set
    // to "fill"), so the sun stays round on every screen shape.
    Item {
        id: scene
        readonly property real fill: Math.max(root.width / 1440, root.height / 900)
        width: 1440; height: 900
        x: (root.width - 1440 * fill) / 2
        y: root.height - 900 * fill
        transform: Scale { xScale: scene.fill; yScale: scene.fill }

        Repeater {   // stars, always the same sky: places from a small fixed random series
            model: {
                if (!root.night || !root.detailed) return [];
                let seed = 7, out = [];
                const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
                while (out.length < 110) {
                    const x = rnd() * 1440, y = rnd() * 520, s = rnd(), glow = rnd();
                    if (Math.hypot(x - 1040, y - 330) < 150) continue;   // not on the moon
                    out.push({ x: x, y: y, size: s < 0.6 ? 1.5 : s < 0.92 ? 2.2 : 3.4, glow: (0.3 + glow * 0.7) * (1 - y / 900) });
                }
                return out;
            }
            Rectangle {
                required property var modelData
                x: modelData.x; y: modelData.y
                width: modelData.size; height: width; radius: width / 2
                color: "#FFFFFF"; opacity: modelData.glow
            }
        }

        Shape {   // the light around the sun or the moon
            width: 1440; height: 900
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: 1040; centerY: 330; focalX: 1040; focalY: 330; centerRadius: 420; focalRadius: 0
                    GradientStop { position: 0.0; color: root.clear(root.sun, root.night ? 0.30 : 0.75) }
                    GradientStop { position: 0.26; color: root.clear(root.sun, root.night ? 0.16 : 0.55) }
                    GradientStop { position: 0.55; color: root.clear(root.sun, root.night ? 0.06 : 0.26) }
                    GradientStop { position: 1.0; color: root.clear(root.sun, 0) }
                }
                PathAngleArc { centerX: 1040; centerY: 330; radiusX: 420; radiusY: 420; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {
                id: disc
                readonly property real r: root.night ? 66 : 104
                strokeWidth: -1
                fillGradient: LinearGradient {
                    x1: 1040; y1: 330 - disc.r; x2: 1040; y2: 330 + disc.r
                    GradientStop { position: 0; color: root.mix(root.sun, Qt.rgba(1, 1, 1, 1), 0.6) }
                    GradientStop { position: 1; color: root.night ? root.mix(root.sun, root.sky3, 0.22) : root.mix(root.sun, root.hill1, 0.16) }
                }
                PathAngleArc { centerX: 1040; centerY: 330; radiusX: disc.r; radiusY: disc.r; startAngle: 0; sweepAngle: 360 }
            }
        }

        Repeater {   // thin clouds
            model: root.detailed ? [[150, 250, 300, 16], [230, 272, 180, 12], [560, 190, 220, 12], [900, 372, 250, 14], [1010, 392, 260, 12], [1230, 226, 190, 12]] : []
            Rectangle {
                required property var modelData
                x: modelData[0]; y: modelData[1]; width: modelData[2]; height: modelData[3]; radius: height / 2
                color: root.night ? root.sky3 : root.sun
                opacity: root.night ? 0.28 : 0.5
            }
        }

        Hill {   // far away, almost the colour of the sky
            visible: root.hills
            ridge: 415; depth: 150; haze: 0.6
            tint: root.mix(root.hill1, root.sky2, root.night ? 0.55 : 0.58)
            path: "M0 470 C120 430 210 400 330 440 S520 520 660 470 S860 400 980 440 S1220 500 1440 410 V900 H0 Z"
        }
        Hill {
            visible: root.hills
            ridge: 445; depth: 210; haze: 0.45
            tint: root.hill1
            path: "M0 560 C240 470 420 520 640 480 S1080 400 1440 470 V900 H0 Z"
        }
        Hill {
            visible: root.hills
            ridge: 565; depth: 210; haze: 0.30
            tint: root.hill2; light: root.hill1; mist: root.hill1
            path: "M0 650 C300 580 520 640 760 600 S1200 540 1440 600 V900 H0 Z"
        }
        // Three small trees on the ridge of the middle hill, a little darker than the hill
        Tree { visible: root.hills; x: 196; y: 624; scale: 0.42; tint: root.mix(root.hill2, root.hill3, 0.38) }
        Tree { visible: root.hills; x: 226; y: 624; scale: 0.30; tint: root.mix(root.hill2, root.hill3, 0.30) }
        Tree { visible: root.hills; x: 884; y: 587; scale: 0.34; tint: root.mix(root.hill2, root.hill3, 0.32) }
        Hill {
            visible: root.hills
            ridge: 690; depth: 210; haze: 0.45
            tint: root.hill3; light: root.hill2; mist: root.mix(root.hill3, Qt.rgba(0, 0, 0, 1), 0.35)
            path: "M0 760 C260 700 560 760 860 720 S1240 680 1440 720 V900 H0 Z"
        }
    }
}
