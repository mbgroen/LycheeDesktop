import QtQuick
import QtQuick.Window

// Pi Lab: the 40-pin header on the left, the chosen pin and example code on the right.
Window {
    id: win

    width: 960
    height: 560
    minimumWidth: 900
    minimumHeight: 540
    visible: true
    title: "Pi Lab"
    color: "#F4F5F8"

    readonly property color ink: "#1C2033"
    readonly property color muted: "#5B6072"
    readonly property color line: "#E4E6EC"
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
    onPageChanged: aansluitingen.setWatching(page === "aansluitingen")
    Component.onCompleted: aansluitingen.setWatching(page === "aansluitingen")
    readonly property var sel: gpio.pins.find(p => p.pin === selectedPin) ?? gpio.pins[0]

    // ---- how a pin looks and is called -------------------------------------
    function fill(p) {
        if (p.kind === "3v3") return "#7FCBEB";
        if (p.kind === "5v") return "#1C8FC6";
        if (p.kind === "gnd") return "#11131F";
        if (p.locked) return "#8A8FA3";
        if (p.mode === "alt") return violet;
        if (p.mode === "out") return p.level ? thema.accent : "transparent";
        if (p.mode === "in") return p.level ? green : "transparent";
        if (p.mode === "pwm") { const c = Qt.color(thema.accent); return Qt.rgba(c.r, c.g, c.b, 0.15 + 0.85 * p.duty / 100); }
        return "transparent";
    }
    function ring(p) {
        if (p.kind === "gnd") return "#5B6072";
        if (p.kind !== "gpio" || p.locked || p.mode === "alt") return fill(p);
        if (p.mode === "out" || p.mode === "pwm") return thema.accent;
        if (p.mode === "in") return green;
        return "#9DA2B6";
    }
    function name(p) {
        return p.kind === "3v3" ? "3,3 V" : p.kind === "5v" ? "5 V" : p.kind === "gnd" ? "GND" : "GPIO " + p.gpio;
    }

    // ---- example code -------------------------------------------------------
    function example(p) {
        const where = "# GPIO " + p.gpio + " (pin " + p.pin + ")";
        if (p.mode === "out")
            return "from gpiozero import LED\nfrom time import sleep\n\n"
                 + where + ", met een weerstand naar de led\n"
                 + "led = LED(" + p.gpio + ")\n\n"
                 + "while True:\n    led.on()\n    sleep(1)\n    led.off()\n    sleep(1)\n";
        if (p.mode === "pwm")
            return "from gpiozero import PWMOutputDevice\nfrom signal import pause\n\n"
                 + where + "\n"
                 + "pwm = PWMOutputDevice(" + p.gpio + ", frequency=" + p.freq + ")\n\n"
                 + "pwm.value = " + (p.duty / 100).toFixed(2) + "    # aan-tijd van 0 tot 1\n\npause()\n";
        if (p.mode === "in") {
            const arg = p.pull === "pd" ? ", pull_up=False" : p.pull === "pn" ? ", pull_up=None, active_state=True" : "";
            const to = p.pull === "pd" ? ", knop naar 3,3 V" : p.pull === "pn" ? ", zonder interne weerstand" : ", knop naar GND";
            return "from gpiozero import Button\nfrom signal import pause\n\n"
                 + where + to + "\n"
                 + "knop = Button(" + p.gpio + arg + ")\n\n"
                 + "knop.when_pressed = lambda: print(\"Ingedrukt\")\n"
                 + "knop.when_released = lambda: print(\"Losgelaten\")\n\npause()\n";
        }
        return "";
    }

    // ---- page ---------------------------------------------------------------
    Item {
        anchors.fill: parent
        anchors.margins: 18

        // ---- the header with 40 pins ---------------------------------------
        Rectangle {
            id: board
            visible: win.page === "pinnen"
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 470
            radius: 18
            color: "white"
            border.color: win.line

            Tabs {
                id: caption
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: 10
                value: win.page
                onPicked: v => win.page = v
            }

            Btn {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 10
                height: 30
                visible: gpio.changedPins > 0
                icon: win.undoIcon
                label: qsTr("Terug")   // puts back every pin Pi Lab changed
                onClicked: gpio.restore()
            }

            Item {
                id: pinmap
                anchors.top: caption.bottom
                anchors.topMargin: 14
                anchors.horizontalCenter: parent.horizontalCenter
                width: 432
                height: 20 * 20

                Rectangle {   // the black connector
                    x: (pinmap.width - width) / 2
                    y: -6
                    width: 54
                    height: parent.height + 12
                    radius: 10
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
                            height: 20

                            PinLabel { p: rowItem.pinA; mirrored: true; anchors.right: parent.horizontalCenter; anchors.rightMargin: 31 }
                            PinDot { p: rowItem.pinA; x: pinmap.width / 2 - 21 }
                            PinDot { p: rowItem.pinB; x: pinmap.width / 2 + 4 }
                            PinLabel { p: rowItem.pinB; anchors.left: parent.horizontalCenter; anchors.leftMargin: 31 }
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
                radius: 16
                color: thema.soft
                Row {
                    id: projectRow
                    anchors.centerIn: parent
                    spacing: 10
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Aansluiten voor: %1").arg(win.highlightTitle)
                        font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold; color: thema.dark
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Klaar")
                        font.family: "Inter"; font.pixelSize: 12; font.weight: Font.Bold; color: thema.accent
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { win.highlight = ({}); win.highlightTitle = ""; }
                        }
                    }
                }
            }

            // Legend (power and GND are named next to their pins)
            Row {
                visible: win.highlightTitle === ""
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 14
                spacing: 14
                Repeater {
                    model: [
                        { label: "Uitgang", fill: thema.accent, ring: thema.accent },
                        { label: "Ingang", fill: win.green, ring: win.green },
                        { label: "Andere functie", fill: win.violet, ring: win.violet },
                        { label: "Niet gebruikt", fill: "transparent", ring: "#9DA2B6" },
                        { label: "Voeding", fill: "#1C8FC6", ring: "#1C8FC6" }
                    ]
                    delegate: Row {
                        required property var modelData
                        spacing: 5
                        Rectangle {
                            width: 11; height: 11; radius: 5.5
                            anchors.verticalCenter: parent.verticalCenter
                            color: modelData.fill; border.color: modelData.ring; border.width: 2
                        }
                        Text { text: modelData.label; font.family: "Inter"; font.pixelSize: 11; color: win.muted }
                    }
                }
            }
        }

        // ---- the chosen pin -------------------------------------------------
        Rectangle {
            id: detail
            visible: win.page === "pinnen"
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: board.right
            anchors.leftMargin: 14
            anchors.right: parent.right
            radius: 18
            color: "white"
            border.color: win.line

            readonly property var p: win.sel
            readonly property bool free: p.kind === "gpio" && !p.locked && p.mode !== "alt"

            // Left: what the pin is and what it does
            Column {
                id: settings
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 18
                spacing: 12

                // Name, and what it measures right now
                Item {
                    width: parent.width
                    height: 40
                    Rectangle {
                        id: bigDot
                        width: 40; height: 40; radius: 20
                        color: win.fill(detail.p) === "transparent" ? "white" : win.fill(detail.p)
                        border.color: win.ring(detail.p); border.width: 3
                        Text {
                            anchors.centerIn: parent
                            text: detail.p.pin
                            font.family: "Inter"; font.pixelSize: 13; font.weight: Font.Bold
                            color: win.fill(detail.p) === "transparent" ? win.ink : "white"
                        }
                    }
                    Column {
                        anchors.left: bigDot.right
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Text { text: win.name(detail.p); font.family: "Inter"; font.pixelSize: 19; font.weight: Font.Bold; color: win.ink }
                        Text {
                            text: "Pin " + detail.p.pin + (detail.p.role ? " · " + detail.p.role : "")
                            font.family: "Inter"; font.pixelSize: 12; color: win.muted
                        }
                    }
                    Rectangle {   // live reading of an input
                        visible: detail.free && detail.p.mode === "in"
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: reading.implicitWidth + 30
                        height: 28
                        radius: 14
                        color: detail.p.level ? "#DDF2E6" : "#F1F2F6"
                        Row {
                            id: reading
                            anchors.centerIn: parent
                            spacing: 7
                            Rectangle {
                                width: 10; height: 10; radius: 5
                                anchors.verticalCenter: parent.verticalCenter
                                color: detail.p.level ? win.green : "white"
                                border.color: win.green; border.width: 2
                            }
                            Text {
                                text: detail.p.level ? "Hoog · 3,3 V" : "Laag · 0 V"
                                font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold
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
                    radius: 10
                    color: thema.soft
                    Text {
                        id: projectText
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        wrapMode: Text.WordWrap
                        text: win.highlightTitle + ": " + (win.highlight[detail.p.pin] ?? "")
                        font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold; color: thema.dark
                    }
                }

                // What a power pin, an ID pin or a busy pin is
                Text {
                    visible: !detail.free
                    width: parent.width
                    wrapMode: Text.WordWrap
                    lineHeight: 1.3
                    font.family: "Inter"; font.pixelSize: 13; color: win.ink
                    text: detail.p.kind === "3v3" ? "Levert 3,3 volt. Hier sluit je sensoren, knoppen en kleine schakelingen op aan."
                        : detail.p.kind === "5v" ? "Komt rechtstreeks van de voeding. Gebruik het voor bijvoorbeeld een ledstrip of motor via een driver, maar sluit het nooit aan op een GPIO-pin."
                        : detail.p.kind === "gnd" ? "Aarde, 0 volt. Elke schakeling heeft een verbinding met GND nodig. Alle GND-pinnen zijn met elkaar verbonden."
                        : detail.p.locked ? "Met deze pin maakt een HAT (een opsteekbord) zich bekend bij de Pi. Pi Lab laat hem daarom met rust."
                        : "Deze pin wordt nu gebruikt als " + detail.p.alt + ". Zet die functie uit bij Aansluitingen om hem als gewone pin te gebruiken."
                }

                // Use
                Column {
                    visible: detail.free
                    width: parent.width
                    spacing: 6
                    Text { text: "Gebruik"; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold; color: win.muted }
                    Seg {
                        width: parent.width
                        implicitHeight: 34
                        value: detail.p.mode
                        options: [{ value: "off", label: "Niet gebruikt" }, { value: "in", label: "Ingang" }, { value: "out", label: "Uitgang" }, { value: "pwm", label: "PWM" }]
                        onPicked: v => gpio.setMode(detail.p.gpio, v)
                    }
                }

                // Output: switch it
                Rectangle {
                    visible: detail.free && detail.p.mode === "out"
                    width: parent.width
                    height: 56
                    radius: 14
                    color: detail.p.level ? thema.soft : "#F6F7FA"
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text { text: detail.p.level ? "Aan" : "Uit"; font.family: "Inter"; font.pixelSize: 15; font.weight: Font.Bold; color: detail.p.level ? thema.dark : win.ink }
                        Text { text: detail.p.level ? "De pin geeft 3,3 volt" : "De pin geeft 0 volt"; font.family: "Inter"; font.pixelSize: 12; color: win.muted }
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
                    radius: 14
                    color: thema.soft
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
                            Text { text: qsTr("Aan-tijd"); font.family: "Inter"; font.pixelSize: 15; font.weight: Font.Bold; color: thema.dark }
                            Text {
                                anchors.right: parent.right
                                text: detail.p.duty + "%"
                                font.family: "Inter"; font.pixelSize: 15; font.weight: Font.Bold; color: thema.dark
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
                            text: qsTr("Meer aan-tijd: een led brandt feller, een motor draait sneller.")
                            font.family: "Inter"; font.pixelSize: 11; color: win.muted
                        }
                        Item {
                            width: parent.width
                            height: 30
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("Frequentie")
                                font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold; color: thema.dark
                            }
                            Seg {
                                anchors.right: parent.right
                                width: 240
                                implicitHeight: 30
                                value: String(detail.p.freq)
                                options: [{ value: "50", label: "50 Hz" }, { value: "200", label: "200 Hz" }, { value: "1000", label: "1000 Hz" }]
                                onPicked: v => gpio.setFrequency(detail.p.gpio, Number(v))
                            }
                        }
                        Text {
                            width: parent.width
                            wrapMode: Text.WordWrap
                            text: qsTr("Servo 50 Hz · led 200 Hz · motor of ventilator 1000 Hz")
                            font.family: "Inter"; font.pixelSize: 11; color: win.muted
                        }
                    }
                }

                // Input: the resistor inside the Pi
                Column {
                    visible: detail.free && detail.p.mode === "in"
                    width: parent.width
                    spacing: 6
                    Text { text: "Interne weerstand"; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold; color: win.muted }
                    Seg {
                        width: parent.width
                        implicitHeight: 34
                        value: detail.p.pull
                        options: [{ value: "pu", label: "Omhoog" }, { value: "pd", label: "Omlaag" }, { value: "pn", label: "Geen" }]
                        onPicked: v => gpio.setPull(detail.p.gpio, v)
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        font.family: "Inter"; font.pixelSize: 12; color: win.muted
                        text: detail.p.pull === "pu" ? "Met niets aangesloten meet de pin hoog. Sluit een knop aan tussen de pin en GND."
                            : detail.p.pull === "pd" ? "Met niets aangesloten meet de pin laag. Sluit een knop aan tussen de pin en 3,3 V."
                            : "De pin zweeft: met niets aangesloten springt hij willekeurig tussen hoog en laag."
                    }
                }

                // Not used
                Text {
                    visible: detail.free && detail.p.mode === "off"
                    width: parent.width
                    wrapMode: Text.WordWrap
                    lineHeight: 1.3
                    font.family: "Inter"; font.pixelSize: 13; color: win.ink
                    text: "Deze pin doet nu niets. Kies Ingang om iets te meten, zoals een knop, Uitgang om iets aan te sturen, zoals een led, of PWM om een led te dimmen."
                }
            }

            // Right: example code, or a word of advice
            Rectangle {
                id: codeCard
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: settings.bottom
                anchors.bottom: parent.bottom
                anchors.margins: 12
                anchors.topMargin: 16
                radius: 14
                color: showCode ? "#1C2033" : "#F6F7FA"

                readonly property bool showCode: detail.free && detail.p.mode !== "off"
                clip: true
                property bool copied: false
                Timer { id: copiedTimer; interval: 1800; onTriggered: codeCard.copied = false }

                Text {
                    visible: !codeCard.showCode
                    anchors.fill: parent
                    anchors.margins: 18
                    verticalAlignment: Text.AlignVCenter
                    wrapMode: Text.WordWrap
                    lineHeight: 1.3
                    font.family: "Inter"; font.pixelSize: 13; color: win.muted
                    text: detail.p.kind === "gpio" && !detail.p.locked && detail.p.mode !== "alt"
                        ? "Kies Ingang of Uitgang, dan zie je hier een voorbeeld in Python dat je meteen in " + gpio.editorName + " kunt openen.\n\nLet op: de pinnen werken op 3,3 volt. Sluit nooit 5 volt aan op een GPIO-pin, en zet altijd een weerstand voor een led."
                        : "Klik op een pin om te zien wat hij doet. Met de GPIO-pinnen kun je zelf aan de slag."
                }

                Text {
                    visible: codeCard.showCode
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.margins: 14
                    anchors.topMargin: 17
                    text: "Voorbeeld"
                    font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold
                    color: "#9DA2B6"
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
                    font.pixelSize: 12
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
                        label: codeCard.copied ? "Gekopieerd" : "Kopiëren"
                        onClicked: { gpio.copy(codeText.text); codeCard.copied = true; copiedTimer.restart(); }
                    }
                    Btn {
                        height: 30
                        primary: true
                        icon: win.codeIcon
                        label: qsTr("Openen in %1").arg(gpio.editorName)
                        onClicked: {
                            const file = ({ out: "led", in: "knop", pwm: "pwm" })[detail.p.mode] + "_gpio" + detail.p.gpio;
                            if (!gpio.openInEditor(file, codeText.text)) toast.show(qsTr("%1 kon niet worden gestart.").arg(gpio.editorName));
                        }
                    }
                }
            }
        }
    }

    // ---- page 2: what is switched on and what is connected ----------------
    Aansluitingen {
        anchors.fill: parent
        anchors.margins: 18
        visible: win.page === "aansluitingen"
        page: win.page
        onPagePicked: v => win.page = v
    }

    // ---- page 3: starter projects -------------------------------------------
    Projecten {
        anchors.fill: parent
        anchors.margins: 18
        visible: win.page === "projecten"
        page: win.page
        onPagePicked: v => win.page = v
        onShowPins: (wiring, title) => {
            const h = {};
            for (const w of wiring) h[w[0]] = w[1];
            win.highlight = h;
            win.highlightTitle = title;
            win.selectedPin = wiring[0][0];
            win.page = "pinnen";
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
        radius: 20
        color: win.ink
        opacity: 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Text { id: msg; anchors.centerIn: parent; color: "white"; font.family: "Inter"; font.pixelSize: 13 }
        Timer { id: hide; interval: 4000; onTriggered: toast.opacity = 0 }
    }
    Connections {
        target: gpio
        function onFailed(text) { toast.show(text) }
    }
    Connections {
        target: aansluitingen
        function onFailed(text) { toast.show(text) }
    }

    // ---- pieces of the pin map ---------------------------------------------
    function state(p) {
        if (p.kind !== "gpio") return "";
        if (p.locked) return "ID-chip";
        if (p.mode === "alt") return p.alt;
        if (p.mode === "out") return p.level ? "aan" : "uit";
        if (p.mode === "in") return p.level ? "hoog" : "laag";
        if (p.mode === "pwm") return p.duty + "%";
        return "";
    }

    component PinDot: Rectangle {
        required property var p
        readonly property bool chosen: p.pin === win.selectedPin
        y: 1.5
        width: 17; height: 17; radius: 8.5
        color: win.fill(p)
        border.color: win.ring(p)
        border.width: 2
        Behavior on color { ColorAnimation { duration: 120 } }

        Rectangle {   // the ring around the chosen pin
            visible: parent.chosen
            anchors.centerIn: parent
            width: 24; height: 24; radius: 12
            color: "transparent"
            border.color: "white"
            border.width: 2
        }
        Text {
            anchors.centerIn: parent
            text: p.pin
            font.family: "Inter"; font.pixelSize: 8; font.weight: Font.DemiBold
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
        height: 19
        radius: 6
        readonly property bool inProject: win.highlight[p.pin] !== undefined
        color: chosen ? thema.soft : (area.containsMouse ? "#F4F5F8" : "transparent")
        border.color: inProject ? thema.accent : "transparent"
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
                font.family: "Inter"; font.pixelSize: 12
                font.weight: lbl.p.kind === "gpio" ? Font.DemiBold : Font.Normal
                color: lbl.p.kind === "gpio" ? (lbl.chosen ? thema.dark : win.ink) : win.muted
            }
            Text {
                visible: text !== ""
                text: win.state(lbl.p)
                font.family: "Inter"; font.pixelSize: 10; font.weight: Font.DemiBold
                color: win.ring(lbl.p)
            }
            Rectangle {
                visible: lbl.p.role !== "" && lbl.p.mode !== "alt" && !lbl.p.locked
                width: tag.implicitWidth + 10
                height: 15
                radius: 5
                color: "#EEF0F4"
                anchors.verticalCenter: parent.verticalCenter
                Text { id: tag; anchors.centerIn: parent; text: lbl.p.role; font.family: "Inter"; font.pixelSize: 9; color: win.muted }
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
