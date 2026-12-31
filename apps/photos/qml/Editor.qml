import QtQuick
import "../../common/qml"

// Editing: the photo on the left with a frame to crop it, the choices on the right. What you see is made by
// the same code that saves it (edit.py).
Item {
    id: root

    property string path: ""
    property string part: "shape"           // shape or light
    property string ratio: "free"
    readonly property bool open: path !== ""
    readonly property var v: editor.values
    signal closed(string path)

    function start(p) { path = p; part = "shape"; ratio = "free"; editor.open(p); parts.forceActiveFocus(); }
    function end(p) { path = ""; closed(p); }
    function leave() {
        if (editor.busy && editor.source === "") { end(path); return; }
        if (editor.busy) return;
        if (!editor.different) { end(path); return; }
        ask.ask({ title: qsTr("Leave without saving?"), text: qsTr("What you changed on this photo is lost then."), button: qsTr("Do not save"), done: () => root.end(root.path) });
    }

    Connections {
        target: editor
        function onOpened(ok) { if (!ok && root.open) root.end(root.path); }
        function onSaved(old, now) { if (root.open) root.end(now); }
        function onFailed(text) { toast.say(text, true); }
    }

    visible: open
    Keys.onEscapePressed: leave()

    // ---- the frame ----------------------------------------------------------------------
    // The largest frame of this shape in the middle; "free" leaves it
    function shape(value) {
        ratio = value;
        if (value === "free") return;
        const [a, b] = value.split(":").map(Number);
        const wide = editor.width >= editor.height;
        const want = (wide ? Math.max(a, b) / Math.min(a, b) : Math.min(a, b) / Math.max(a, b)) * editor.height / editor.width;   // of the fractions
        const w = want >= 1 ? 1 : want, h = want >= 1 ? 1 / want : 1;
        editor.crop((1 - w) / 2, (1 - h) / 2, w, h);
    }
    readonly property real fixed: {          // width : height of the frame, in fractions of the photo; 0: free
        if (ratio === "free") return 0;
        const [a, b] = ratio.split(":").map(Number);
        return (v.crop[2] * editor.width >= v.crop[3] * editor.height ? Math.max(a, b) / Math.min(a, b) : Math.min(a, b) / Math.max(a, b)) * editor.height / editor.width;
    }
    // Moves an edge (-1, 0 or 1 each way), or with 0, 0 the whole frame; `from` is the frame where it began
    function pull(ex, ey, dx, dy, from) {
        const least = 0.05, fit = (n, a, b) => Math.max(a, Math.min(b, n));
        let [x, y, w, h] = from;
        if (!ex && !ey) { editor.crop(fit(x + dx, 0, 1 - w), fit(y + dy, 0, 1 - h), w, h); return; }
        const right = x + w, bottom = y + h;
        if (ex < 0) { x = fit(x + dx, 0, right - least); w = right - x; }
        if (ex > 0) w = fit(w + dx, least, 1 - x);
        if (ey < 0) { y = fit(y + dy, 0, bottom - least); h = bottom - y; }
        if (ey > 0) h = fit(h + dy, least, 1 - y);
        if (fixed > 0) {                    // the corner across stays where it is
            const roomX = ex < 0 ? right : 1 - x, roomY = ey < 0 ? bottom : 1 - y;
            w = Math.min(Math.max(w, h * fixed), roomX, roomY * fixed);
            h = w / fixed;
            if (ex < 0) x = right - w;
            if (ey < 0) y = bottom - h;
        }
        editor.crop(x, y, w, h);
    }

    Rectangle {
        id: stage
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: side.left; rightMargin: 14 }
        radius: theme.radiusPanel
        color: theme.card
        border.color: theme.line

        Image {
            id: photo
            objectName: "editing"
            anchors { fill: parent; margins: 28 }
            source: editor.source
            cache: false
            smooth: true
            fillMode: Image.PreserveAspectFit
            readonly property real padX: (width - paintedWidth) / 2
            readonly property real padY: (height - paintedHeight) / 2
        }
        Text {
            visible: editor.busy
            anchors.centerIn: parent
            text: editor.source === "" ? qsTr("Opening…") : qsTr("Saving…")
            font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.DemiBold; color: editor.source === "" ? theme.muted : "white"
            Accessible.role: Accessible.StaticText; Accessible.name: text
            Rectangle { z: -1; visible: editor.source !== ""; anchors { fill: parent; margins: -14 } radius: height / 2; color: theme.toast }
        }

        Item {
            id: whole
            visible: root.part === "shape" && editor.source !== "" && !editor.busy
            x: photo.x + photo.padX; y: photo.y + photo.padY
            width: photo.paintedWidth; height: photo.paintedHeight
            component Shade: Rectangle { color: "#000000"; opacity: 0.5 }
            Shade { width: parent.width; height: frame.y }
            Shade { y: frame.y + frame.height; width: parent.width; height: parent.height - y }
            Shade { y: frame.y; width: frame.x; height: frame.height }
            Shade { x: frame.x + frame.width; y: frame.y; width: parent.width - x; height: frame.height }

            Rectangle {
                id: frame
                objectName: "frame"
                x: root.v.crop[0] * parent.width; y: root.v.crop[1] * parent.height
                width: root.v.crop[2] * parent.width; height: root.v.crop[3] * parent.height
                color: "transparent"
                border.color: "white"; border.width: activeFocus ? 3 : 1.5
                activeFocusOnTab: true
                Accessible.role: Accessible.Grip
                Accessible.name: qsTr("Frame: move with the arrow keys, with Shift larger or smaller")
                Keys.onPressed: e => {
                    const by = 0.01, dx = e.key === Qt.Key_Right ? by : e.key === Qt.Key_Left ? -by : 0, dy = e.key === Qt.Key_Down ? by : e.key === Qt.Key_Up ? -by : 0;
                    if (!dx && !dy) return;
                    e.accepted = true;
                    if (e.modifiers & Qt.ShiftModifier) root.pull(dx || root.fixed ? 1 : 0, dy || root.fixed ? 1 : 0, dx, dy, root.v.crop);
                    else root.pull(0, 0, dx, dy, root.v.crop);
                }
                Repeater {          // thirds
                    model: 2
                    Item {
                        required property int index
                        anchors.fill: parent
                        Rectangle { x: parent.width * (index + 1) / 3; width: 1; height: parent.height; color: "white"; opacity: 0.45 }
                        Rectangle { y: parent.height * (index + 1) / 3; height: 1; width: parent.width; color: "white"; opacity: 0.45 }
                    }
                }
                component Pull: MouseArea {
                    property int ex: 0
                    property int ey: 0
                    property point begin
                    property var from
                    onPressed: e => { begin = mapToItem(whole, e.x, e.y); from = root.v.crop.slice(); frame.forceActiveFocus(); }
                    onPositionChanged: e => {
                        const p = mapToItem(whole, e.x, e.y);
                        root.pull(ex, ey, (p.x - begin.x) / whole.width, (p.y - begin.y) / whole.height, from);
                    }
                }
                Pull { anchors.fill: parent; cursorShape: Qt.SizeAllCursor }
                Repeater {
                    // The edges first, the corners over them; with a fixed shape only the corners
                    model: [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, -1], [-1, 1], [1, 1]]
                    Pull {
                        id: grip
                        required property var modelData
                        readonly property bool corner: modelData[0] !== 0 && modelData[1] !== 0
                        objectName: "pull" + modelData[0] + modelData[1]
                        ex: modelData[0]; ey: modelData[1]
                        visible: corner || root.fixed === 0
                        width: ex ? 30 : frame.width - 30; height: ey ? 30 : frame.height - 30
                        x: ex < 0 ? -15 : ex > 0 ? frame.width - 15 : 15
                        y: ey < 0 ? -15 : ey > 0 ? frame.height - 15 : 15
                        cursorShape: !corner ? (ex ? Qt.SizeHorCursor : Qt.SizeVerCursor) : ex === ey ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                        Rectangle { visible: grip.corner; anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: "white"; border.color: theme.accent; border.width: 2 }
                    }
                }
            }
        }
    }

    // ---- the choices ----------------------------------------------------------------------
    Item {
        id: side
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: Math.min(340, Math.round(280 * Math.max(1, theme.textScale * 0.9)))
        enabled: !editor.busy

        component Label: Text { width: side.width; font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink; elide: Text.ElideRight }
        component Turning: Column {
            id: turning
            property string key
            property string label
            property real most: 1
            property string unit: ""
            readonly property real now: root.v[key]
            width: side.width
            spacing: 2
            Item {
                width: parent.width; height: name.height
                Label { id: name; width: parent.width - amount.width - 8; text: turning.label }
                Text {
                    id: amount
                    anchors.right: parent.right
                    text: turning.unit ? turning.now.toFixed(1).replace("-0.0", "0.0") + turning.unit : Math.round(turning.now * 100)
                    font.family: "Inter"; font.pixelSize: theme.textBody; font.features: ({ "tnum": 1 }); color: theme.muted
                }
            }
            Slider {
                objectName: "set-" + turning.key
                width: parent.width
                name: turning.label
                value: (turning.now / turning.most + 1) / 2
                onMoved: to => editor.set(turning.key, (to * 2 - 1) * turning.most)
            }
        }

        Item {
            id: head
            width: parent.width; height: theme.heightControl
            Seg {
                id: parts
                objectName: "parts"
                anchors { left: parent.left; right: help.left; rightMargin: 10 }
                name: qsTr("What to edit")
                options: [{ value: "shape", label: qsTr("Crop") }, { value: "light", label: qsTr("Light") }]
                value: root.part
                onPicked: p => { root.part = p; editor.frame(p === "shape"); }
            }
            HelpButton { id: help; anchors { right: parent.right; verticalCenter: parent.verticalCenter } page: "editor" }
        }

        Flickable {
            id: choices
            anchors { top: head.bottom; topMargin: 20; left: parent.left; right: parent.right; bottom: buttons.top; bottomMargin: 12 }
            contentHeight: root.part === "shape" ? shapeCol.height : lightCol.height
            clip: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: shapeCol
                visible: root.part === "shape"
                width: parent.width
                spacing: 18
                Row {
                    spacing: 8
                    Btn { objectName: "turn"; label: qsTr("Turn"); icon: win.icons.turn; width: Math.min(implicitWidth, (side.width - 8) / 2); onClicked: { root.ratio = "free"; editor.turn(); } }
                    Btn { objectName: "mirror"; label: qsTr("Mirror"); icon: win.icons.mirror; width: Math.min(implicitWidth, (side.width - 8) / 2); onClicked: editor.mirror() }
                }
                Turning { key: "angle"; label: qsTr("Straighten"); most: editor.steepest; unit: "°" }
                Column {
                    width: parent.width
                    spacing: 8
                    Label { text: qsTr("Shape of the frame") }
                    Choice {
                        objectName: "ratio"
                        width: parent.width
                        name: qsTr("Shape of the frame")
                        options: [{ value: "free", label: qsTr("Free") }, { value: "1:1", label: qsTr("Square") }, { value: "3:2", label: "3 : 2" }, { value: "4:3", label: "4 : 3" }, { value: "16:9", label: "16 : 9" }]
                        value: root.ratio
                        onPicked: r => root.shape(r)
                    }
                }
            }
            Column {
                id: lightCol
                visible: root.part === "light"
                width: parent.width
                spacing: 16
                Turning { key: "light"; label: qsTr("Brightness") }
                Turning { key: "contrast"; label: qsTr("Contrast") }
                Turning { key: "colour"; label: qsTr("Colour") }
                Turning { key: "warmth"; label: qsTr("Warmth") }
            }
        }

        Column {
            id: buttons
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
            spacing: 10
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: qsTr("The original is always kept.")
                font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
                Accessible.role: Accessible.StaticText; Accessible.name: text
            }
            Btn { objectName: "reset"; width: parent.width; label: qsTr("Undo everything"); onClicked: { root.ratio = "free"; editor.reset(); } }
            Btn {
                objectName: "restore"
                visible: editor.before
                width: parent.width; label: qsTr("Back to the original")
                onClicked: ask.ask({ title: qsTr("Back to the original?"), text: qsTr("The photo becomes as it came from the camera. What was edited is lost."), button: qsTr("Back to the original"), done: () => editor.restore() })
            }
            Row {
                spacing: 8
                Btn { objectName: "leave"; width: (side.width - 8) / 2; label: qsTr("Cancel"); onClicked: root.leave() }
                Btn { objectName: "save"; width: (side.width - 8) / 2; label: qsTr("Save"); primary: true; opacity: editor.different ? 1 : 0.5; onClicked: if (editor.different) editor.save() }
            }
        }
    }
}
