import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// Page 3 of Pi Lab: small starter projects. Each one says what you need,
// how to connect it, and has code you can open in the code editor.
// Texts use qsTr(); the translations are in ../i18n.
Item {
    id: root

    signal showPins(var wiring, string title)   // show the wiring on the pin map

    readonly property color ink: theme.ink
    readonly property color muted: theme.muted
    readonly property color line: theme.line
    readonly property string mapIcon: "M8 4h8a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4V8a4 4 0 0 1 4-4zM9 9h6v6H9zM9 1v3M15 1v3M9 20v3M15 20v3M1 9h3M1 15h3M20 9h3M20 15h3"
    readonly property string codeIcon: "M8 8l-4 4 4 4M16 8l4 4-4 4M14 5l-4 14"
    readonly property string copyIcon: "M9 9h10a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H9a1 1 0 0 1-1-1V10a1 1 0 0 1 1-1zM5 15H4a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1h10a1 1 0 0 1 1 1v1"

    property int chosen: 0
    readonly property var p: projects[chosen]

    // wiring: [pin, what is connected there]
    readonly property var projects: [
        {
            file: "blink", title: qsTr("Blinking LED"),
            short: qsTr("Your first project: an LED on and off"),
            about: qsTr("An LED that goes on and off every second. This shows you how an output works."),
            parts: [qsTr("1 LED"), qsTr("1 resistor of 330 Ω"), qsTr("2 jumper wires")],
            wiring: [[11, qsTr("long leg of the LED, through the resistor")], [9, qsTr("short leg of the LED")]],
            code: "from gpiozero import LED\nfrom time import sleep\n\nled = LED(17)    # pin 11\n\nwhile True:\n    led.on()\n    sleep(1)\n    led.off()\n    sleep(1)\n"
        },
        {
            file: "button_and_led", title: qsTr("Button and LED"),
            short: qsTr("The LED shines as long as you press"),
            about: qsTr("A push button as input and an LED as output. The Pi's internal resistor keeps the button neatly high until you press."),
            parts: [qsTr("1 push button"), qsTr("1 LED"), qsTr("1 resistor of 330 Ω"), qsTr("4 jumper wires")],
            wiring: [[13, qsTr("one side of the button")], [14, qsTr("other side of the button")], [11, qsTr("long leg of the LED, through the resistor")], [9, qsTr("short leg of the LED")]],
            code: "from gpiozero import LED, Button\nfrom signal import pause\n\nled = LED(17)         # pin 11\nbutton = Button(27)   # pin 13\n\nbutton.when_pressed = led.on\nbutton.when_released = led.off\n\npause()\n"
        },
        {
            file: "breathing_led", title: qsTr("Breathing LED"),
            short: qsTr("An LED that slowly gets brighter and dimmer"),
            about: qsTr("With PWM the pin goes on and off very fast. The longer it is on, the brighter the LED. That is how you dim."),
            parts: [qsTr("1 LED"), qsTr("1 resistor of 330 Ω"), qsTr("2 jumper wires")],
            wiring: [[12, qsTr("long leg of the LED, through the resistor")], [14, qsTr("short leg of the LED")]],
            code: "from gpiozero import PWMLED\nfrom signal import pause\n\nled = PWMLED(18)    # pin 12\n\nled.pulse()         # " + qsTr("brighter and dimmer") + "\npause()\n"
        },
        {
            file: "traffic_light", title: qsTr("Traffic light"),
            short: qsTr("Red, amber and green in turn"),
            about: qsTr("Three LEDs that together make a traffic light. gpiozero has a ready-made part for that."),
            parts: [qsTr("3 LEDs: red, amber and green"), qsTr("3 resistors of 330 Ω"), qsTr("4 jumper wires")],
            wiring: [[15, qsTr("red LED, through a resistor")], [13, qsTr("amber LED, through a resistor")], [11, qsTr("green LED, through a resistor")], [9, qsTr("short legs of all three LEDs")]],
            code: "from gpiozero import TrafficLights\nfrom time import sleep\n\n# " + qsTr("red on pin 15, amber on pin 13, green on pin 11") + "\nlights = TrafficLights(red=22, amber=27, green=17)\n\nwhile True:\n    lights.green.on();  sleep(5); lights.green.off()\n    lights.amber.on();  sleep(2); lights.amber.off()\n    lights.red.on();    sleep(5); lights.red.off()\n"
        },
        {
            file: "buzzer", title: qsTr("Buzzer"),
            short: qsTr("Making beeps with an active buzzer"),
            about: qsTr("An active buzzer beeps as soon as it gets power. Mind the plus: it is usually printed on the buzzer."),
            parts: [qsTr("1 active buzzer"), qsTr("2 jumper wires")],
            wiring: [[18, qsTr("plus of the buzzer")], [20, qsTr("minus of the buzzer")]],
            code: "from gpiozero import Buzzer\nfrom signal import pause\n\nbuzzer = Buzzer(24)    # pin 18\n\nbuzzer.beep(on_time=0.2, off_time=0.8)\npause()\n"
        },
        {
            file: "motion_detector", title: qsTr("Motion detector"),
            short: qsTr("See when someone walks past"),
            about: qsTr("A PIR sensor notices movement. It gets 5 volts, but gives back 3.3 volts itself, so it may go straight onto a GPIO pin."),
            parts: [qsTr("1 PIR motion sensor (HC-SR501)"), qsTr("3 jumper wires")],
            wiring: [[2, qsTr("VCC of the sensor")], [16, qsTr("OUT of the sensor")], [6, qsTr("GND of the sensor")]],
            code: "from gpiozero import MotionSensor\nfrom signal import pause\n\npir = MotionSensor(23)    # pin 16\n\npir.when_motion = lambda: print(\"" + qsTr("Movement!") + "\")\npir.when_no_motion = lambda: print(\"" + qsTr("Quiet again") + "\")\npause()\n"
        },
        {
            file: "temperature", title: qsTr("Measuring temperature"),
            short: qsTr("With a DS18B20 and 1-Wire"),
            about: qsTr("The DS18B20 measures the temperature and talks over 1-Wire. Turn 1-Wire on under Interfaces first. A 4.7 kΩ resistor goes between DATA and 3.3 V."),
            parts: [qsTr("1 DS18B20 temperature sensor"), qsTr("1 resistor of 4.7 kΩ"), qsTr("3 jumper wires")],
            wiring: [[1, qsTr("VDD of the sensor, and the resistor")], [7, qsTr("DATA of the sensor, and the other side of the resistor")], [9, qsTr("GND of the sensor")]],
            code: "from pathlib import Path\nfrom time import sleep\n\n# " + qsTr("Turn 1-Wire on under Interfaces first") + "\nbus = Path(\"/sys/bus/w1/devices\")\nsensor = next(bus.glob(\"28-*\"))\n\nwhile True:\n    text = (sensor / \"temperature\").read_text()\n    degrees = int(text) / 1000\n    print(f\"{degrees:.1f} °C\")\n    sleep(2)\n"
        }
    ]

    function pinName(n) {
        const p = gpio.pins.find(x => x.pin === n);
        if (!p) return "";
        return p.kind === "3v3" ? qsTr("3.3 V") : p.kind === "5v" ? "5 V" : p.kind === "gnd" ? "GND" : "GPIO " + p.gpio;
    }

    // ---- left: the list ------------------------------------------------------
    Rectangle {
        id: left
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 470
        radius: theme.radiusPanel
        color: theme.card
        border.color: root.line

        // One stop for the Tab key: the arrows choose a project
        Flickable {
            id: listFlick
            anchors.fill: parent
            anchors.margins: 12
            clip: true
            contentHeight: listCol.height
            boundsBehavior: Flickable.StopAtBounds

        Basic.ScrollBar.vertical: ScrollLine { flick: listFlick; gap: 1 }
        Column {
            id: listCol
            width: parent.width
            spacing: 4
            function go(i) {
                const item = entries.itemAt(Math.max(0, Math.min(entries.count - 1, i)));
                if (!item) return;
                root.chosen = item.index;
                item.forceActiveFocus(Qt.TabFocusReason);
                if (item.y < listFlick.contentY) listFlick.contentY = item.y;
                else if (item.y + item.height > listFlick.contentY + listFlick.height) listFlick.contentY = item.y + item.height - listFlick.height;
            }

            Repeater {
                id: entries
                model: root.projects
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool active: index === root.chosen
                    width: parent.width
                    height: Math.max(54, names.implicitHeight + 14)
                    radius: theme.radiusControl
                    color: active ? theme.soft : (area.containsMouse ? theme.subtle : "transparent")
                    activeFocusOnTab: active
                    Accessible.role: Accessible.ListItem
                    Accessible.name: modelData.title
                    Accessible.description: modelData.short
                    Accessible.selected: active
                    Accessible.onPressAction: root.chosen = index
                    Keys.onUpPressed: listCol.go(index - 1)
                    Keys.onDownPressed: listCol.go(index + 1)
                    FocusRing { anchors.margins: 0 }

                    Rectangle {
                        id: number
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 30; height: 30; radius: theme.radiusCard
                        color: row.active ? theme.accent : theme.field
                        Text {
                            anchors.centerIn: parent
                            text: row.index + 1
                            font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.Bold
                            color: row.active ? "white" : root.muted
                        }
                    }
                    Column {
                        id: names
                        anchors.left: number.right
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Text {
                            text: row.modelData.title
                            font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold
                            color: row.active ? theme.dark : root.ink
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: row.modelData.short
                            font.family: "Inter"; font.pixelSize: theme.textHint; color: root.muted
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
    }

    // ---- right: the chosen project -------------------------------------------
    Rectangle {
        anchors.left: left.right
        anchors.leftMargin: 14
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        radius: theme.radiusPanel
        color: theme.card
        border.color: root.line

        Flickable {
            id: flick
            anchors.fill: parent
            anchors.margins: 18
            clip: true
            contentHeight: body.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            Basic.ScrollBar.vertical: ScrollLine { flick: flick; gap: 4 }
            Connections { target: root; function onChosenChanged() { flick.contentY = 0 } }

            Column {
                id: body
                width: flick.width
                spacing: 12

                Text { text: root.p.title; font.family: "Inter"; font.pixelSize: theme.textTitle; font.weight: Font.Bold; color: root.ink }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    lineHeight: 1.25
                    text: root.p.about
                    font.family: "Inter"; font.pixelSize: theme.textBody; color: root.ink
                }

                Text { text: qsTr("What you need"); font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: root.muted }
                Flow {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: root.p.parts
                        delegate: Rectangle {
                            required property string modelData
                            width: partText.implicitWidth + 18
                            height: 26
                            radius: theme.radiusCard
                            color: theme.subtle
                            Text { id: partText; anchors.centerIn: parent; text: modelData; font.family: "Inter"; font.pixelSize: theme.textHint; color: root.ink }
                        }
                    }
                }

                Text { text: qsTr("How to connect it"); font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: root.muted }
                Column {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: root.p.wiring
                        delegate: Row {
                            required property var modelData
                            width: parent.width
                            spacing: 10
                            Rectangle {
                                width: 26; height: 26; radius: theme.radiusCard
                                color: "#232740"
                                Text { anchors.centerIn: parent; text: modelData[0]; font.family: "Inter"; font.pixelSize: theme.textSmall; font.weight: Font.Bold; color: "white" }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 36
                                wrapMode: Text.WordWrap     // large letters or a long language
                                text: "<b>" + root.pinName(modelData[0]) + "</b>  ·  " + modelData[1]
                                textFormat: Text.StyledText
                                font.family: "Inter"; font.pixelSize: theme.textBody; color: root.ink
                            }
                        }
                    }
                }

                Flow {        // under each other in a long language
                    width: parent.width
                    spacing: 8
                    Btn {
                        icon: root.mapIcon
                        label: qsTr("Show on the pin map")
                        onClicked: root.showPins(root.p.wiring, root.p.title)
                    }
                    Btn {
                        primary: true
                        icon: root.codeIcon
                        label: qsTr("Open in %1").arg(gpio.editorName)
                        onClicked: gpio.openInEditor(root.p.file, root.p.code)
                    }
                }

                Rectangle {
                    width: parent.width
                    height: code.implicitHeight + 28
                    radius: theme.radiusCard
                    color: "#1C2033"
                    Text {
                        id: code
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 14
                        text: root.p.code
                        font.family: "DejaVu Sans Mono"; font.pixelSize: theme.textHint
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
                        label: copied ? qsTr("Copied") : qsTr("Copy")
                        onClicked: { gpio.copy(root.p.code); copied = true; copiedTimer.restart(); }
                        Timer { id: copiedTimer; interval: 1800; onTriggered: copyBtn.copied = false }
                    }
                }

                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    font.family: "Inter"; font.pixelSize: theme.textHint; color: root.muted
                    text: qsTr("Tip: connect everything before you start the code, and always put a resistor in front of an LED.")
                }
            }
        }
    }
}
