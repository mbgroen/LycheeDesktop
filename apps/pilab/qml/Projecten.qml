import QtQuick

// Page 3 of Pi Lab: small starter projects. Each one says what you need,
// how to connect it, and has code you can open in the code editor.
// Texts use qsTr() so they can be translated later.
Item {
    id: root

    property string page: "projecten"
    signal pagePicked(string value)
    signal showPins(var wiring, string title)   // show the wiring on the pin map

    readonly property color ink: "#1C2033"
    readonly property color muted: "#5B6072"
    readonly property color line: "#E4E6EC"
    readonly property string mapIcon: "M8 4h8a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4V8a4 4 0 0 1 4-4zM9 9h6v6H9zM9 1v3M15 1v3M9 20v3M15 20v3M1 9h3M1 15h3M20 9h3M20 15h3"
    readonly property string codeIcon: "M8 8l-4 4 4 4M16 8l4 4-4 4M14 5l-4 14"
    readonly property string copyIcon: "M9 9h10a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H9a1 1 0 0 1-1-1V10a1 1 0 0 1 1-1zM5 15H4a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1h10a1 1 0 0 1 1 1v1"

    property int chosen: 0
    readonly property var p: projects[chosen]

    // wiring: [pin, what is connected there]
    readonly property var projects: [
        {
            file: "knipperlicht", title: qsTr("Knipperende led"),
            short: qsTr("Je eerste project: een led aan en uit"),
            about: qsTr("Een led die elke seconde aan en uit gaat. Zo zie je hoe een uitgang werkt."),
            parts: [qsTr("1 led"), qsTr("1 weerstand van 330 Ω"), qsTr("2 verbindingsdraadjes")],
            wiring: [[11, qsTr("lange poot van de led, via de weerstand")], [9, qsTr("korte poot van de led")]],
            code: "from gpiozero import LED\nfrom time import sleep\n\nled = LED(17)    # pin 11\n\nwhile True:\n    led.on()\n    sleep(1)\n    led.off()\n    sleep(1)\n"
        },
        {
            file: "knop_en_led", title: qsTr("Knop en led"),
            short: qsTr("Zolang je drukt, brandt de led"),
            about: qsTr("Een drukknop als ingang en een led als uitgang. De interne weerstand van de Pi houdt de knop netjes hoog tot je drukt."),
            parts: [qsTr("1 drukknop"), qsTr("1 led"), qsTr("1 weerstand van 330 Ω"), qsTr("4 verbindingsdraadjes")],
            wiring: [[13, qsTr("één kant van de knop")], [14, qsTr("andere kant van de knop")], [11, qsTr("lange poot van de led, via de weerstand")], [9, qsTr("korte poot van de led")]],
            code: "from gpiozero import LED, Button\nfrom signal import pause\n\nled = LED(17)       # pin 11\nknop = Button(27)   # pin 13\n\nknop.when_pressed = led.on\nknop.when_released = led.off\n\npause()\n"
        },
        {
            file: "ademende_led", title: qsTr("Ademende led"),
            short: qsTr("Een led die langzaam feller en zachter wordt"),
            about: qsTr("Met PWM gaat de pin heel snel aan en uit. Hoe langer aan, hoe feller de led. Zo kun je dimmen."),
            parts: [qsTr("1 led"), qsTr("1 weerstand van 330 Ω"), qsTr("2 verbindingsdraadjes")],
            wiring: [[12, qsTr("lange poot van de led, via de weerstand")], [14, qsTr("korte poot van de led")]],
            code: "from gpiozero import PWMLED\nfrom signal import pause\n\nled = PWMLED(18)    # pin 12\n\nled.pulse()         # feller en zachter\npause()\n"
        },
        {
            file: "verkeerslicht", title: qsTr("Verkeerslicht"),
            short: qsTr("Rood, oranje en groen om de beurt"),
            about: qsTr("Drie leds die samen een verkeerslicht vormen. gpiozero heeft daar een kant-en-klaar onderdeel voor."),
            parts: [qsTr("3 leds: rood, oranje en groen"), qsTr("3 weerstanden van 330 Ω"), qsTr("4 verbindingsdraadjes")],
            wiring: [[15, qsTr("rode led, via een weerstand")], [13, qsTr("oranje led, via een weerstand")], [11, qsTr("groene led, via een weerstand")], [9, qsTr("korte pootjes van alle drie de leds")]],
            code: "from gpiozero import TrafficLights\nfrom time import sleep\n\n# rood op pin 15, oranje op pin 13, groen op pin 11\nlicht = TrafficLights(red=22, amber=27, green=17)\n\nwhile True:\n    licht.green.on();  sleep(5); licht.green.off()\n    licht.amber.on();  sleep(2); licht.amber.off()\n    licht.red.on();    sleep(5); licht.red.off()\n"
        },
        {
            file: "zoemer", title: qsTr("Zoemer"),
            short: qsTr("Piepjes maken met een actieve zoemer"),
            about: qsTr("Een actieve zoemer piept zodra er spanning op staat. Let op de plus: die staat meestal op de zoemer gedrukt."),
            parts: [qsTr("1 actieve zoemer"), qsTr("2 verbindingsdraadjes")],
            wiring: [[18, qsTr("plus van de zoemer")], [20, qsTr("min van de zoemer")]],
            code: "from gpiozero import Buzzer\nfrom signal import pause\n\nzoemer = Buzzer(24)    # pin 18\n\nzoemer.beep(on_time=0.2, off_time=0.8)\npause()\n"
        },
        {
            file: "bewegingsmelder", title: qsTr("Bewegingsmelder"),
            short: qsTr("Zien wanneer er iemand langsloopt"),
            about: qsTr("Een PIR-sensor merkt beweging op. Hij krijgt 5 volt, maar geeft zelf 3,3 volt terug, dus hij mag rechtstreeks op een GPIO-pin."),
            parts: [qsTr("1 PIR-bewegingssensor (HC-SR501)"), qsTr("3 verbindingsdraadjes")],
            wiring: [[2, qsTr("VCC van de sensor")], [16, qsTr("OUT van de sensor")], [6, qsTr("GND van de sensor")]],
            code: "from gpiozero import MotionSensor\nfrom signal import pause\n\npir = MotionSensor(23)    # pin 16\n\npir.when_motion = lambda: print(\"Beweging!\")\npir.when_no_motion = lambda: print(\"Weer rustig\")\npause()\n"
        },
        {
            file: "temperatuur", title: qsTr("Temperatuur meten"),
            short: qsTr("Met een DS18B20 en 1-Wire"),
            about: qsTr("De DS18B20 meet de temperatuur en praat via 1-Wire. Zet eerst 1-Wire aan bij Aansluitingen. Tussen DATA en 3,3 V hoort een weerstand van 4,7 kΩ."),
            parts: [qsTr("1 temperatuursensor DS18B20"), qsTr("1 weerstand van 4,7 kΩ"), qsTr("3 verbindingsdraadjes")],
            wiring: [[1, qsTr("VDD van de sensor, en de weerstand")], [7, qsTr("DATA van de sensor, en de andere kant van de weerstand")], [9, qsTr("GND van de sensor")]],
            code: "from pathlib import Path\nfrom time import sleep\n\n# Zet eerst 1-Wire aan bij Aansluitingen\nbus = Path(\"/sys/bus/w1/devices\")\nsensor = next(bus.glob(\"28-*\"))\n\nwhile True:\n    tekst = (sensor / \"temperature\").read_text()\n    graden = int(tekst) / 1000\n    print(f\"{graden:.1f} °C\")\n    sleep(2)\n"
        }
    ]

    function pinName(n) {
        const p = gpio.pins.find(x => x.pin === n);
        if (!p) return "";
        return p.kind === "3v3" ? "3,3 V" : p.kind === "5v" ? "5 V" : p.kind === "gnd" ? "GND" : "GPIO " + p.gpio;
    }

    // ---- left: the list ------------------------------------------------------
    Rectangle {
        id: left
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 470
        radius: 18
        color: "white"
        border.color: root.line

        Tabs {
            id: tabs
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.margins: 10
            value: root.page
            onPicked: v => root.pagePicked(v)
        }

        Column {
            anchors.top: tabs.bottom
            anchors.topMargin: 12
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 4

            Repeater {
                model: root.projects
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool active: index === root.chosen
                    width: parent.width
                    height: 54
                    radius: 12
                    color: active ? thema.soft : (area.containsMouse ? "#F4F5F8" : "transparent")

                    Rectangle {
                        id: number
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 30; height: 30; radius: 15
                        color: row.active ? thema.accent : "#EEF0F4"
                        Text {
                            anchors.centerIn: parent
                            text: row.index + 1
                            font.family: "Inter"; font.pixelSize: 13; font.weight: Font.Bold
                            color: row.active ? "white" : root.muted
                        }
                    }
                    Column {
                        anchors.left: number.right
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Text {
                            text: row.modelData.title
                            font.family: "Inter"; font.pixelSize: 14; font.weight: Font.DemiBold
                            color: row.active ? thema.dark : root.ink
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: row.modelData.short
                            font.family: "Inter"; font.pixelSize: 12; color: root.muted
                        }
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.chosen = row.index
                    }
                }
            }
        }
    }

    // ---- right: the chosen project -------------------------------------------
    Rectangle {
        anchors.left: left.right
        anchors.leftMargin: 14
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        radius: 18
        color: "white"
        border.color: root.line

        Flickable {
            id: flick
            anchors.fill: parent
            anchors.margins: 18
            clip: true
            contentHeight: body.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            Connections { target: root; function onChosenChanged() { flick.contentY = 0 } }

            Column {
                id: body
                width: flick.width
                spacing: 12

                Text { text: root.p.title; font.family: "Inter"; font.pixelSize: 19; font.weight: Font.Bold; color: root.ink }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    lineHeight: 1.25
                    text: root.p.about
                    font.family: "Inter"; font.pixelSize: 13; color: root.ink
                }

                Text { text: qsTr("Wat heb je nodig"); font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold; color: root.muted }
                Flow {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: root.p.parts
                        delegate: Rectangle {
                            required property string modelData
                            width: partText.implicitWidth + 18
                            height: 26
                            radius: 13
                            color: "#F1F2F6"
                            Text { id: partText; anchors.centerIn: parent; text: modelData; font.family: "Inter"; font.pixelSize: 12; color: root.ink }
                        }
                    }
                }

                Text { text: qsTr("Zo sluit je het aan"); font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold; color: root.muted }
                Column {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: root.p.wiring
                        delegate: Row {
                            required property var modelData
                            spacing: 10
                            Rectangle {
                                width: 26; height: 26; radius: 13
                                color: "#232740"
                                Text { anchors.centerIn: parent; text: modelData[0]; font.family: "Inter"; font.pixelSize: 11; font.weight: Font.Bold; color: "white" }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "<b>" + root.pinName(modelData[0]) + "</b>  ·  " + modelData[1]
                                textFormat: Text.StyledText
                                font.family: "Inter"; font.pixelSize: 13; color: root.ink
                            }
                        }
                    }
                }

                Row {
                    spacing: 8
                    Btn {
                        icon: root.mapIcon
                        label: qsTr("Toon op de pinnenkaart")
                        onClicked: root.showPins(root.p.wiring, root.p.title)
                    }
                    Btn {
                        primary: true
                        icon: root.codeIcon
                        label: qsTr("Openen in %1").arg(gpio.editorName)
                        onClicked: gpio.openInEditor(root.p.file, root.p.code)
                    }
                }

                Rectangle {
                    width: parent.width
                    height: code.implicitHeight + 28
                    radius: 14
                    color: "#1C2033"
                    Text {
                        id: code
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 14
                        text: root.p.code
                        font.family: "DejaVu Sans Mono"; font.pixelSize: 12
                        color: "#E8EAF2"
                        wrapMode: Text.WrapAnywhere
                    }
                    Btn {
                        id: copyBtn
                        property bool copied: false
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 8
                        height: 28
                        dark: true
                        icon: root.copyIcon
                        label: copied ? qsTr("Gekopieerd") : qsTr("Kopiëren")
                        onClicked: { gpio.copy(root.p.code); copied = true; copiedTimer.restart(); }
                        Timer { id: copiedTimer; interval: 1800; onTriggered: copyBtn.copied = false }
                    }
                }

                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    font.family: "Inter"; font.pixelSize: 12; color: root.muted
                    text: qsTr("Tip: sluit alles aan voordat je de code start, en zet altijd een weerstand voor een led.")
                }
            }
        }
    }
}
