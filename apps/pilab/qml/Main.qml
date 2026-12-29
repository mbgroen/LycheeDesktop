import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"
import QtQuick.Window

// Pi Lab: the 40-pin header on the left, the chosen pin and example code on the right.
AppWindow {
    id: win

    width: 960
    height: 560
    minimumWidth: 900
    minimumHeight: 540
    visible: true
    title: "Pi Lab"

    readonly property color ink: theme.ink
    readonly property color muted: theme.muted
    readonly property color line: theme.line
    readonly property color green: "#2E9A63"
    readonly property color violet: "#8A63D2"
    readonly property string copyIcon: "M9 9h10a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H9a1 1 0 0 1-1-1V10a1 1 0 0 1 1-1zM5 15H4a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1h10a1 1 0 0 1 1 1v1"
    readonly property string codeIcon: "M8 8l-4 4 4 4M16 8l4 4-4 4M14 5l-4 14"
    readonly property string undoIcon: "M9 14L4 9l5-5M4 9h11a5 5 0 0 1 0 10h-3"

    property int selectedPin: startPin
    property string page: startPage
    // Pins shown for a project: { pin: what is connected there }, and its name
    property var highlight: ({})
    property string highlightTitle: ""
    onPageChanged: interfaces.setWatching(page === "interfaces")
    Component.onCompleted: interfaces.setWatching(page === "interfaces")
    readonly property var sel: gpio.pins.find(p => p.pin === selectedPin) ?? gpio.pins[0]

    // ---- how a pin looks and is called -------------------------------------
    function fill(p) {
        if (p.kind === "3v3") return "#7FCBEB";
        if (p.kind === "5v") return "#1C8FC6";
        if (p.kind === "gnd") return "#11131F";
        if (p.locked) return "#8A8FA3";
        if (p.mode === "alt") return violet;
        if (p.mode === "out") return p.level ? theme.accent : "transparent";
        if (p.mode === "in") return p.level ? green : "transparent";
        if (p.mode === "pwm") { const c = Qt.color(theme.accent); return Qt.rgba(c.r, c.g, c.b, 0.15 + 0.85 * p.duty / 100); }
        return "transparent";
    }
    function ring(p) {
        if (p.kind === "gnd") return "#5B6072";
        if (p.kind !== "gpio" || p.locked || p.mode === "alt") return fill(p);
        if (p.mode === "out" || p.mode === "pwm") return theme.accent;
        if (p.mode === "in") return green;
        return "#9DA2B6";
    }
    function name(p) {
        return p.kind === "3v3" ? qsTr("3.3 V") : p.kind === "5v" ? "5 V" : p.kind === "gnd" ? "GND" : "GPIO " + p.gpio;
    }

    // ---- example code -------------------------------------------------------
    function example(p) {
        const where = "# " + qsTr("GPIO %1 (pin %2)").arg(p.gpio).arg(p.pin);
        if (p.mode === "out")
            return "from gpiozero import LED\nfrom time import sleep\n\n"
                 + where + ", " + qsTr("with a resistor to the LED") + "\n"
                 + "led = LED(" + p.gpio + ")\n\n"
                 + "while True:\n    led.on()\n    sleep(1)\n    led.off()\n    sleep(1)\n";
        if (p.mode === "pwm")
            return "from gpiozero import PWMOutputDevice\nfrom signal import pause\n\n"
                 + where + "\n"
                 + "pwm = PWMOutputDevice(" + p.gpio + ", frequency=" + p.freq + ")\n\n"
                 + "pwm.value = " + (p.duty / 100).toFixed(2) + "    # " + qsTr("on time from 0 to 1") + "\n\npause()\n";
        if (p.mode === "in") {
            const arg = p.pull === "pd" ? ", pull_up=False" : p.pull === "pn" ? ", pull_up=None, active_state=True" : "";
            const to = ", " + (p.pull === "pd" ? qsTr("button to 3.3 V") : p.pull === "pn" ? qsTr("without internal resistor") : qsTr("button to GND"));
            return "from gpiozero import Button\nfrom signal import pause\n\n"
                 + where + to + "\n"
                 + "button = Button(" + p.gpio + arg + ")\n\n"
                 + "button.when_pressed = lambda: print(\"" + qsTr("Pressed") + "\")\n"
                 + "button.when_released = lambda: print(\"" + qsTr("Released") + "\")\n\npause()\n";
        }
        return "";
    }

    // ---- page ---------------------------------------------------------------
    // Which page: on the window, above the cards
    Item {
        id: top
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 18; rightMargin: 18; topMargin: 4 }
        height: theme.heightControl
        Tabs {
            id: tabs
            anchors.verticalCenter: parent.verticalCenter
            value: win.page
            onPicked: v => win.page = v
        }
        HelpButton {
            id: help
            anchors { left: tabs.right; leftMargin: 8; verticalCenter: parent.verticalCenter }
            page: win.page
        }
        Btn {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            height: theme.heightCompact
            visible: win.page === "pins" && gpio.changedPins > 0
            icon: win.undoIcon
            label: qsTr("Undo")   // puts back every pin Pi Lab changed
            onClicked: gpio.restore()
        }
    }

    Item {
        anchors { left: parent.left; right: parent.right; top: top.bottom; bottom: parent.bottom; margins: 18; topMargin: 8 }

        // ---- the header with 40 pins ---------------------------------------
        Rectangle {
            id: board
            visible: win.page === "pins"
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 470
            radius: theme.radiusPanel
            color: theme.card
            border.color: win.line

            // The rows shrink with the window; a very small one scrolls
            readonly property real foot: (win.highlightTitle === "" ? legend.height : 32) + 20
            readonly property real avail: height - 20 - foot
            readonly property int rowHeight: Math.max(theme.textSmall + 2, Math.min(Math.round(20 * Math.max(1, theme.textScale)), Math.floor(avail / 20)))
            readonly property bool tight: rowHeight < theme.textHint + 4

            Flickable {
                id: pinflick
                anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 12; bottom: parent.bottom; bottomMargin: board.foot }
                contentHeight: pinmap.height + 8
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Basic.ScrollBar.vertical: ScrollLine { flick: pinflick; gap: -12 }
                function reveal() {
                    const y = Math.floor((win.selectedPin - 1) / 2) * board.rowHeight;
                    if (y < contentY) contentY = y;
                    else if (y + board.rowHeight > contentY + height) contentY = y + board.rowHeight - height + 8;
                }
                Connections { target: win; function onSelectedPinChanged() { pinflick.reveal() } }

            Item {
                id: pinmap
                y: 6
                anchors.horizontalCenter: parent.horizontalCenter
                width: 432
                height: 20 * board.rowHeight
                // One stop for the Tab key: the arrows go through the pins
                activeFocusOnTab: true
                Accessible.role: Accessible.List
                Accessible.name: win.say(win.sel)
                function move(by) {
                    const n = win.selectedPin + by;
                    if (n < 1 || n > 40) return;
                    win.selectedPin = n;
                    Accessible.announce(win.say(win.sel));
                }
                Keys.onUpPressed: move(-2)
                Keys.onDownPressed: move(2)
                Keys.onLeftPressed: if (win.selectedPin % 2 === 0) move(-1)
                Keys.onRightPressed: if (win.selectedPin % 2 === 1) move(1)
                FocusRing { radius: theme.radiusControl }

                Rectangle {   // the black connector
                    x: (pinmap.width - width) / 2
                    y: -6
                    width: 54
                    height: parent.height + 12
                    radius: theme.radiusControl
                    color: "#232740"
                }

                Column {
                    Repeater {
                        model: 20
                        delegate: Item {
                            id: rowItem
                            required property int index
                            readonly property var pinA: gpio.pins[index * 2]
                            readonly property var pinB: gpio.pins[index * 2 + 1]
                            width: pinmap.width
                            height: board.rowHeight

                            PinLabel { p: rowItem.pinA; mirrored: true; anchors.right: parent.horizontalCenter; anchors.rightMargin: 31 }
                            PinDot { p: rowItem.pinA; x: pinmap.width / 2 - 21 }
                            PinDot { p: rowItem.pinB; x: pinmap.width / 2 + 4 }
                            PinLabel { p: rowItem.pinB; anchors.left: parent.horizontalCenter; anchors.leftMargin: 31 }
                        }
                    }
                }
            }
            }

            // The project whose wiring is shown
            Rectangle {
                visible: win.highlightTitle !== ""
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 10
                width: projectRow.implicitWidth + 24
                height: 32
                radius: theme.radiusCard
                color: theme.soft
                Row {
                    id: projectRow
                    anchors.centerIn: parent
                    spacing: 10
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Connect for: %1").arg(win.highlightTitle)
                        font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: theme.dark
                    }
                    SmallBtn {
                        anchors.verticalCenter: parent.verticalCenter
                        label: qsTr("Done")
                        onClicked: { win.highlight = ({}); win.highlightTitle = ""; pinmap.forceActiveFocus(); }
                    }
                }
            }

            // Legend (power and GND are named next to their pins)
            Flow {
                id: legend
                visible: win.highlightTitle === ""
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                // One line, or two where the words are long
                readonly property real line: { let w = -spacing; for (const c of children) if (c.width > 0) w += c.width + spacing; return w; }
                width: Math.min(line, parent.width - 24)
                spacing: 14
                Repeater {
                    model: [
                        { label: qsTr("Output"), fill: theme.accent, ring: theme.accent },
                        { label: qsTr("Input"), fill: win.green, ring: win.green },
                        { label: qsTr("Other function"), fill: win.violet, ring: win.violet },
                        { label: qsTr("Not used"), fill: "transparent", ring: "#9DA2B6" },
                        { label: qsTr("Power"), fill: "#1C8FC6", ring: "#1C8FC6" }
                    ]
                    delegate: Row {
                        required property var modelData
                        spacing: 5
                        Rectangle {
                            width: 11; height: 11; radius: 5.5
                            anchors.verticalCenter: parent.verticalCenter
                            color: modelData.fill; border.color: modelData.ring; border.width: 2
                        }
                        Text { text: modelData.label; font.family: "Inter"; font.pixelSize: theme.textSmall; color: win.muted }
                    }
                }
            }
        }

        // ---- the chosen pin -------------------------------------------------
        Rectangle {
            id: detail
            visible: win.page === "pins"
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: board.right
            anchors.leftMargin: 14
            anchors.right: parent.right
            radius: theme.radiusPanel
            color: theme.card
            border.color: win.line

            readonly property var p: win.sel
            readonly property bool free: p.kind === "gpio" && !p.locked && p.mode !== "alt"

            // What the pin is and what it does, and the code; scrolls on a small screen
            Flickable {
                id: detailFlick
                anchors.fill: parent
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentHeight: Math.max(height, codeCard.y + codeCard.need + 12)
                Basic.ScrollBar.vertical: ScrollLine { flick: detailFlick; gap: -12 }
                Connections { target: win; function onSelectedPinChanged() { detailFlick.contentY = 0 } }

            Column {
                id: settings
                x: 18; y: 18
                width: parent.width - 36
                spacing: 12

                // Name, and what it measures right now
                Item {
                    width: parent.width
                    height: 40
                    Rectangle {
                        id: bigDot
                        width: 40; height: 40; radius: theme.radiusPanel
                        color: win.fill(detail.p) === "transparent" ? theme.card : win.fill(detail.p)
                        border.color: win.ring(detail.p); border.width: 3
                        Text {
                            anchors.centerIn: parent
                            text: detail.p.pin
                            font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.Bold
                            color: win.fill(detail.p) === "transparent" ? win.ink : "white"
                        }
                    }
                    Column {
                        anchors.left: bigDot.right
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Text { text: win.name(detail.p); font.family: "Inter"; font.pixelSize: theme.textTitle; font.weight: Font.Bold; color: win.ink }
                        Text {
                            text: qsTr("Pin %1").arg(detail.p.pin) + (detail.p.role ? " · " + detail.p.role : "")
                            font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted
                        }
                    }
                    Rectangle {   // live reading of an input
                        visible: detail.free && detail.p.mode === "in"
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: reading.implicitWidth + 30
                        height: 28
                        radius: theme.radiusCard
                        color: detail.p.level ? (theme.isDark ? "#1F4434" : "#DDF2E6") : theme.subtle
                        Row {
                            id: reading
                            anchors.centerIn: parent
                            spacing: 7
                            Rectangle {
                                width: 10; height: 10; radius: 5
                                anchors.verticalCenter: parent.verticalCenter
                                color: detail.p.level ? win.green : theme.card
                                border.color: win.green; border.width: 2
                            }
                            Text {
                                text: detail.p.level ? qsTr("High · 3.3 V") : qsTr("Low · 0 V")
                                font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold
                                color: detail.p.level ? win.green : win.muted
                            }
                        }
                    }
                }

                // What the shown project connects here
                Rectangle {
                    visible: win.highlight[detail.p.pin] !== undefined
                    width: parent.width
                    height: projectText.implicitHeight + 16
                    radius: theme.radiusControl
                    color: theme.soft
                    Text {
                        id: projectText
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        wrapMode: Text.WordWrap
                        text: win.highlightTitle + ": " + (win.highlight[detail.p.pin] ?? "")
                        font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: theme.dark
                    }
                }

                // What a power pin, an ID pin or a busy pin is
                Text {
                    visible: !detail.free
                    width: parent.width
                    wrapMode: Text.WordWrap
                    lineHeight: 1.3
                    font.family: "Inter"; font.pixelSize: theme.textBody; color: win.ink
                    text: detail.p.kind === "3v3" ? qsTr("Gives 3.3 volts. This is where you connect sensors, buttons and small circuits.")
                        : detail.p.kind === "5v" ? qsTr("Comes straight from the power supply. Use it for an LED strip or a motor through a driver, for example, but never connect it to a GPIO pin.")
                        : detail.p.kind === "gnd" ? qsTr("Ground, 0 volts. Every circuit needs a connection to GND. All GND pins are connected to each other.")
                        : detail.p.locked ? qsTr("With this pin a HAT (an add-on board) makes itself known to the Pi. That is why Pi Lab leaves it alone.")
                        : qsTr("This pin is now used as %1. Turn that function off under Interfaces to use it as a normal pin.").arg(detail.p.alt)
                }

                // Use
                Column {
                    visible: detail.free
                    width: parent.width
                    spacing: 6
                    Text { text: qsTr("Use"); font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: win.muted }
                    Seg {
                        width: parent.width
                        implicitHeight: 34
                        value: detail.p.mode
                        options: [{ value: "off", label: qsTr("Not used") }, { value: "in", label: qsTr("Input") }, { value: "out", label: qsTr("Output") }, { value: "pwm", label: "PWM" }]
                        onPicked: v => gpio.setMode(detail.p.gpio, v)
                    }
                }

                // Output: switch it
                Rectangle {
                    visible: detail.free && detail.p.mode === "out"
                    width: parent.width
                    height: 56
                    radius: theme.radiusCard
                    color: detail.p.level ? theme.soft : theme.subtle
                    Behavior on color { ColorAnimation { duration: theme.fast } }
                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text { text: detail.p.level ? qsTr("On") : qsTr("Off"); font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: detail.p.level ? theme.dark : win.ink }
                        Text { text: detail.p.level ? qsTr("The pin gives 3.3 volts") : qsTr("The pin gives 0 volts"); font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted }
                    }
                    Switch {
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        on: detail.p.level
                        onClicked: gpio.setLevel(detail.p.gpio, !detail.p.level)
                    }
                }

                // PWM: how much of the time the pin is on, and how often it switches.
                // Kept generic: a led gets brighter, a motor or fan turns faster.
                Rectangle {
                    visible: detail.free && detail.p.mode === "pwm"
                    width: parent.width
                    height: pwmBody.implicitHeight + 24
                    radius: theme.radiusCard
                    color: theme.soft
                    Column {
                        id: pwmBody
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 6
                        Item {
                            width: parent.width
                            height: 20
                            Text { text: qsTr("On time"); font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.dark }
                            Text {
                                anchors.right: parent.right
                                text: detail.p.duty + "%"
                                font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.dark
                            }
                        }
                        Slider {
                            width: parent.width
                            value: detail.p.duty / 100
                            onMoved: v => gpio.setPwm(detail.p.gpio, Math.round(v * 100))
                        }
                        Text {
                            width: parent.width
                            wrapMode: Text.WordWrap
                            text: qsTr("More on time: an LED shines brighter, a motor turns faster.")
                            font.family: "Inter"; font.pixelSize: theme.textSmall; color: win.muted
                        }
                        Item {
                            width: parent.width
                            height: 30
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("Frequency")
                                font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: theme.dark
                            }
                            Seg {
                                anchors.right: parent.right
                                width: Math.max(240, implicitWidth)
                                implicitHeight: 30
                                value: String(detail.p.freq)
                                options: [{ value: "50", label: "50 Hz" }, { value: "200", label: "200 Hz" }, { value: "1000", label: "1000 Hz" }]
                                onPicked: v => gpio.setFrequency(detail.p.gpio, Number(v))
                            }
                        }
                        Text {
                            width: parent.width
                            wrapMode: Text.WordWrap
                            text: qsTr("Servo 50 Hz · LED 200 Hz · motor or fan 1000 Hz")
                            font.family: "Inter"; font.pixelSize: theme.textSmall; color: win.muted
                        }
                    }
                }

                // Input: the resistor inside the Pi
                Column {
                    visible: detail.free && detail.p.mode === "in"
                    width: parent.width
                    spacing: 6
                    Text { text: qsTr("Internal resistor"); font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: win.muted }
                    Seg {
                        width: parent.width
                        implicitHeight: 34
                        value: detail.p.pull
                        options: [{ value: "pu", label: qsTr("Up") }, { value: "pd", label: qsTr("Down") }, { value: "pn", label: qsTr("None") }]
                        onPicked: v => gpio.setPull(detail.p.gpio, v)
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted
                        text: detail.p.pull === "pu" ? qsTr("With nothing connected the pin reads high. Connect a button between the pin and GND.")
                            : detail.p.pull === "pd" ? qsTr("With nothing connected the pin reads low. Connect a button between the pin and 3.3 V.")
                            : qsTr("The pin floats: with nothing connected it jumps randomly between high and low.")
                    }
                }

                // Not used
                Text {
                    visible: detail.free && detail.p.mode === "off"
                    width: parent.width
                    wrapMode: Text.WordWrap
                    lineHeight: 1.3
                    font.family: "Inter"; font.pixelSize: theme.textBody; color: win.ink
                    text: qsTr("This pin does nothing now. Choose Input to measure something, like a button, Output to control something, like an LED, or PWM to dim an LED.")
                }
            }

            // Right: example code, or a word of advice
            Rectangle {
                id: codeCard
                x: 12; y: settings.y + settings.height + 16
                width: parent.width - 24
                height: Math.max(need, detailFlick.contentHeight - y - 12)
                readonly property real need: showCode ? codeText.implicitHeight + 64 : advice.implicitHeight + 36
                radius: theme.radiusCard
                color: showCode ? "#1C2033" : theme.subtle

                readonly property bool showCode: detail.free && detail.p.mode !== "off"
                clip: true
                property bool copied: false
                Timer { id: copiedTimer; interval: 1800; onTriggered: codeCard.copied = false }

                Text {
                    id: advice
                    visible: !codeCard.showCode
                    anchors.fill: parent
                    anchors.margins: 18
                    verticalAlignment: Text.AlignVCenter
                    wrapMode: Text.WordWrap
                    lineHeight: 1.3
                    font.family: "Inter"; font.pixelSize: theme.textBody; color: win.muted
                    text: detail.p.kind === "gpio" && !detail.p.locked && detail.p.mode !== "alt"
                        ? qsTr("Choose Input or Output and you see an example in Python here, which you can open in %1 straight away.").arg(gpio.editorName) + "\n\n" + qsTr("Careful: the pins work at 3.3 volts. Never connect 5 volts to a GPIO pin, and always put a resistor in front of an LED.")
                        : qsTr("Click a pin to see what it does. With the GPIO pins you can build things yourself.")
                }

                Text {
                    visible: codeCard.showCode
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.margins: 14
                    anchors.topMargin: 17
                    text: qsTr("Example")
                    font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold
                    color: theme.faint
                }
                Text {
                    id: codeText
                    visible: codeCard.showCode
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.topMargin: 50
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    text: win.example(detail.p)
                    font.family: "DejaVu Sans Mono"
                    font.pixelSize: theme.textHint
                    color: "#E8EAF2"
                    wrapMode: Text.WrapAnywhere
                }
                Row {
                    visible: codeCard.showCode
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 8
                    Btn {
                        height: 30
                        dark: true
                        icon: win.copyIcon
                        label: codeCard.copied ? qsTr("Copied") : qsTr("Copy")
                        onClicked: { gpio.copy(codeText.text); codeCard.copied = true; copiedTimer.restart(); }
                    }
                    Btn {
                        height: 30
                        primary: true
                        icon: win.codeIcon
                        label: qsTr("Open in %1").arg(gpio.editorName)
                        onClicked: {
                            const file = ({ out: "led", in: "button", pwm: "pwm" })[detail.p.mode] + "_gpio" + detail.p.gpio;
                            if (!gpio.openInEditor(file, codeText.text)) toast.show(qsTr("%1 could not be started.").arg(gpio.editorName));
                        }
                    }
                }
            }
            }
        }
    }

    // ---- page 2: what is switched on and what is connected ----------------
    Interfaces {
        anchors { left: parent.left; right: parent.right; top: top.bottom; bottom: parent.bottom; margins: 18; topMargin: 8 }
        visible: win.page === "interfaces"
    }

    // ---- page 3: starter projects -------------------------------------------
    Projects {
        anchors { left: parent.left; right: parent.right; top: top.bottom; bottom: parent.bottom; margins: 18; topMargin: 8 }
        visible: win.page === "projects"
        onShowPins: (wiring, title) => {
            const h = {};
            for (const w of wiring) h[w[0]] = w[1];
            win.highlight = h;
            win.highlightTitle = title;
            win.selectedPin = wiring[0][0];
            win.page = "pins";
        }
    }

    // ---- a message at the bottom when something did not work --------------
    Rectangle {
        id: toast
        function show(t) { msg.text = t; opacity = 1; hide.restart(); }
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 30
        width: msg.implicitWidth + 36
        height: 40
        radius: theme.radiusPanel
        color: theme.toast
        opacity: 0
        Behavior on opacity { NumberAnimation { duration: theme.normal } }
        Text { id: msg; anchors.centerIn: parent; color: "white"; font.family: "Inter"; font.pixelSize: theme.textBody }
        Timer { id: hide; interval: 4000; onTriggered: toast.opacity = 0 }
    }
    Connections {
        target: gpio
        function onFailed(text) { toast.show(text) }
    }
    Connections {
        target: interfaces
        function onFailed(text) { toast.show(text) }
    }

    // ---- pieces of the pin map ---------------------------------------------
    function state(p) {
        if (p.kind !== "gpio") return "";
        if (p.locked) return qsTr("ID chip");
        if (p.mode === "alt") return p.alt;
        if (p.mode === "out") return p.level ? qsTr("on") : qsTr("off");
        if (p.mode === "in") return p.level ? qsTr("high") : qsTr("low");
        if (p.mode === "pwm") return p.duty + "%";
        return "";
    }

    // What a screen reader says of a pin
    function say(p) {
        return [qsTr("Pin %1").arg(p.pin), name(p), p.role || "", state(p)].filter(t => t).join(", ");
    }

    component PinDot: Rectangle {
        required property var p
        readonly property bool chosen: p.pin === win.selectedPin
        y: (board.rowHeight - height) / 2
        width: Math.min(17, board.rowHeight - 1); height: width; radius: height / 2
        color: win.fill(p)
        border.color: win.ring(p)
        border.width: 2
        Behavior on color { ColorAnimation { duration: theme.fast } }

        Rectangle {   // the ring around the chosen pin
            visible: parent.chosen
            anchors.centerIn: parent
            width: parent.width + 7; height: width; radius: theme.radiusControl
            color: "transparent"
            border.color: "white"
            border.width: 2
        }
        Text {
            anchors.centerIn: parent
            text: p.pin
            font.family: "Inter"; font.pixelSize: theme.textTiny; font.weight: Font.DemiBold
            color: win.fill(p) === "transparent" || p.kind === "gnd" ? "#9DA2B6" : "white"
        }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -2
            cursorShape: Qt.PointingHandCursor
            onClicked: win.selectedPin = p.pin
        }
    }

    // The name of a pin, left or right of the connector.
    component PinLabel: Rectangle {
        id: lbl
        required property var p
        property bool mirrored: false
        readonly property bool chosen: p.pin === win.selectedPin
        y: 0.5
        width: 170
        height: board.rowHeight - 1
        radius: 6
        readonly property bool inProject: win.highlight[p.pin] !== undefined
        color: chosen ? theme.soft : (area.containsMouse ? theme.subtle : "transparent")
        border.color: inProject ? theme.accent : "transparent"
        border.width: inProject ? 1.5 : 0

        Row {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: lbl.mirrored ? parent.right : undefined
            anchors.left: lbl.mirrored ? undefined : parent.left
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            layoutDirection: lbl.mirrored ? Qt.RightToLeft : Qt.LeftToRight
            spacing: 6

            Text {
                text: win.name(lbl.p)
                font.family: "Inter"; font.pixelSize: board.tight ? theme.textSmall : theme.textHint
                font.weight: lbl.p.kind === "gpio" ? Font.DemiBold : Font.Normal
                color: lbl.p.kind === "gpio" ? (lbl.chosen ? theme.dark : win.ink) : win.muted
            }
            Text {
                visible: text !== ""
                text: win.state(lbl.p)
                font.family: "Inter"; font.pixelSize: theme.textTiny; font.weight: Font.DemiBold
                color: win.ring(lbl.p)
            }
            Rectangle {
                visible: lbl.p.role !== "" && lbl.p.mode !== "alt" && !lbl.p.locked
                width: tag.implicitWidth + 10
                height: Math.min(15, board.rowHeight - 1)
                radius: 5
                color: theme.field
                anchors.verticalCenter: parent.verticalCenter
                Text { id: tag; anchors.centerIn: parent; text: lbl.p.role; font.family: "Inter"; font.pixelSize: theme.textTiny; color: win.muted }
            }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: win.selectedPin = lbl.p.pin
        }
    }
}
