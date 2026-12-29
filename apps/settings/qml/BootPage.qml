import QtQuick
import "../../common/qml"

// What the computer starts to and from, the bootloader, how fast it is and what it forgets, and extra
// hardware (config.txt).
SettingsPage {
    id: page
    readonly property var s: boot.state
    readonly property var fw: boot.firmware
    readonly property var cfg: boot.config
    property string wanted: ""         // a speed that waits for your yes
    readonly property bool changing: boot.busy !== ""

    // An extra in config.txt with a switch
    component Extra: Setting {
        id: extra
        property string key
        readonly property var now: page.cfg.overlays ? page.cfg.overlays[key] : undefined
        property string about
        visible: now !== undefined
        hint: about + (now && now.byHand ? " " + qsTr("This is in config.txt itself, so it can only be changed there.") : "")
        Switch {
            on: extra.now !== undefined && (extra.now.on || extra.now.byHand)
            opacity: page.changing || (extra.now && extra.now.byHand) ? 0.5 : 1
            onClicked: if (!page.changing && !extra.now.byHand) boot.setExtra(extra.key, !extra.now.on)
        }
    }
    Component.onCompleted: { boot.refresh(); tweaks.refresh(); }

    component Value: Text {
        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
        horizontalAlignment: Text.AlignRight
    }

    PartHeading { visible: computer.has.pi; text: qsTr("Startup"); topPadding: 6 }
    // ---- what it starts to ----------------------------------------------------
    Setting {
        title: qsTr("Start to the desktop")
        hint: qsTr("Off: the computer starts to a text console, for example to use it as a server.")
        Switch {
            on: system.state.desktop
            opacity: system.busy === "desktop" ? 0.5 : 1
            onClicked: system.setDesktop(!system.state.desktop)
        }
    }
    Setting {
        title: qsTr("Picture while starting")
        hint: qsTr("Shows a picture instead of text while the computer starts.")
        Switch {
            on: system.state.splash
            opacity: system.busy === "splash" ? 0.5 : 1
            onClicked: system.setSplash(!system.state.splash)
        }
    }

    Repeater {
        model: cfg.screens || []
        Setting {
            required property string modelData
            title: cfg.screens.length > 1 ? qsTr("Rotation while starting (%1)").arg(modelData) : qsTr("Rotation while starting")
            hint: qsTr("Turns the picture and the text while the computer starts, for a screen that hangs on its side or upside down. The desktop has its own rotation, in Screens.")
            Seg {
                width: Math.max(260, implicitWidth)
                opacity: page.changing ? 0.5 : 1
                options: [{ value: "0", label: "0°" }, { value: "90", label: "90°" }, { value: "180", label: "180°" }, { value: "270", label: "270°" }]
                value: (cfg.turns && cfg.turns[modelData]) || "0"
                onPicked: (v) => { if (!page.changing) boot.setTurn(modelData, v) }
            }
        }
    }

    Setting {
        visible: !!tweaks.state.led
        title: qsTr("Light on the computer")
        Seg {
            width: Math.max(260, implicitWidth)
            opacity: tweaks.busy === "led" ? 0.5 : 1
            options: [{ value: "on", label: qsTr("Always on") }, { value: "activity", label: qsTr("Flashes with the disk") }]
            value: tweaks.state.led || ""
            onPicked: v => tweaks.setLed(v)
        }
    }
    Setting {
        title: qsTr("Keep the logs after a restart")
        hint: qsTr("Helps to find out why the computer crashed or did not start well. Off spares the SD card: the logs are then only in memory.")
        Switch {
            on: tweaks.state.logs === true
            opacity: tweaks.busy === "logs" ? 0.5 : 1
            onClicked: tweaks.setLogs(!on)
        }
    }

    // ---- what it starts from --------------------------------------------------
    Setting {
        title: qsTr("Starts from")
        hint: !computer.has.bootloader ? "" : fw.loading ? qsTr("Checking…")
            : fw.orderList && fw.orderList.length ? qsTr("The order it tries: %1.").arg(fw.orderList.join(" → ")) : ""
        Value { text: s.runsFrom || s.startedFrom || "—" }
    }
    Setting {
        visible: computer.has.bootloader
        title: qsTr("Try first")
        hint: boot.busy === "order" ? qsTr("Writing the new order to the bootloader… This takes a few seconds.")
              : (fw.pendingList && fw.pendingList.length
               ? qsTr("From the next restart: %1.").arg(fw.pendingList.join(" → ")) + " " : "")
              + qsTr("Works from the next restart. When the first one has no system on it, the computer starts from the next one, so the other drive stays a fallback.")
        Seg {
            width: Math.max(300, implicitWidth)
            opacity: boot.busy === "order" || fw.loading ? 0.5 : 1
            options: [{ value: "sd", label: qsTr("SD card") },
                      { value: "usb", label: computer.has.nvmeBoot ? qsTr("SSD or USB drive") : qsTr("USB drive") }]
            value: fw.pendingChoice || fw.choice || ""
            onPicked: (v) => { if (boot.busy === "" && !fw.loading) boot.setOrder(v) }
        }
    }

    // ---- the bootloader -------------------------------------------------------
    PartHeading { visible: computer.has.bootloader; text: qsTr("Bootloader") }
    Setting {
        visible: computer.has.bootloader
        title: qsTr("Bootloader (EEPROM)")
        hint: fw.loading ? qsTr("Checking for updates…")
            : fw.written ? qsTr("A change is written to the bootloader and works when the computer starts again.")
            : fw.pending ? qsTr("A change to the bootloader is installed when the computer starts again. Do not switch it off while it starts.")
            : fw.available ? qsTr("A newer version is ready: %1.").arg(fw.latest)
            : qsTr("This is the newest version.")
        Value { text: fw.current || "—" }
    }
    Setting {
        // a Pi 5 writes the bootloader at once: then there is nothing left to cancel
        visible: computer.has.bootloader && !fw.loading && ((fw.pending && !fw.written) || (fw.available && !fw.pending))
        title: fw.pending ? qsTr("Waiting for the next restart") : qsTr("Update the bootloader")
        hint: fw.pending ? qsTr("Cancel also cancels a new boot order that is waiting.")
                         : qsTr("Your settings, like the boot order, are kept.")
        Btn {
            opacity: boot.busy === "firmware" ? 0.5 : 1
            primary: !fw.pending
            label: fw.pending ? qsTr("Cancel") : qsTr("Install at next restart")
            onClicked: if (boot.busy === "") { fw.pending ? boot.cancelFirmware() : boot.installFirmware() }
        }
    }

    // ---- speed ----------------------------------------------------------------
    PartHeading { visible: speed.visible || computer.has.pi; part: "performance"; text: qsTr("Performance") }
    Setting {
        id: speed
        readonly property var profiles: cfg.profiles || ({})
        visible: Object.keys(profiles).length > 0
        title: qsTr("Processor speed")
        hint: qsTr("Faster than normal makes the computer warmer and use more power. Not every computer can do it.")
              + (cfg.ownSpeed ? " " + qsTr("There are also speed settings in config.txt itself; a faster choice here goes first.") : "")
        Seg {
            width: Math.max(340, implicitWidth)
            opacity: page.changing ? 0.5 : 1
            options: [{ value: "none", label: qsTr("Normal") }].concat(
                Object.keys(speed.profiles).map(p => ({ value: p, label: qsTr("%1 GHz").arg((speed.profiles[p] / 1000).toLocaleString(Qt.locale(), "f", 1)) })))
            value: page.wanted || cfg.overclock || "none"
            onPicked: (v) => {
                if (page.changing) return;
                if (v === "none" || v === cfg.overclock) { page.wanted = ""; if (v !== cfg.overclock) boot.setOverclock(v); }
                else page.wanted = v;
            }
        }
    }
    Setting {
        visible: page.wanted !== ""
        title: qsTr("Does this computer have good cooling?")
        hint: (computer.has.pi5 && !cfg.fan ? qsTr("No fan was found on this computer.") + " " : "")
              + qsTr("Use this only with a fan or a large cooler and a good power supply. If the computer crashes, choose Normal again. If it no longer starts: put its SD card or SSD in another computer, open config.txt and remove the lines between the two Lychee Desktop marks.")
        Row {
            spacing: 8
            Btn { label: qsTr("Cancel"); onClicked: page.wanted = "" }
            Btn {
                primary: true
                opacity: page.changing ? 0.5 : 1
                label: qsTr("Use it")
                onClicked: if (!page.changing) { const v = page.wanted; page.wanted = ""; boot.setOverclock(v); }
            }
        }
    }

    PerformanceBlock { visible: computer.has.pi }

    // ---- extras: overlays with an explanation -----------------------------------
    PartHeading { visible: cfg.overlays !== undefined; text: qsTr("Extra hardware") }
    Extra {
        key: "pcie-gen3"
        title: qsTr("Faster SSD connection (PCIe Gen 3)")
        about: qsTr("For an NVMe SSD: about twice as fast. Raspberry Pi does not promise that it works with every SSD; turn it off when the SSD gives errors.")
    }
    Setting {
        id: sound
        readonly property var cards: ["sound-dac", "sound-dacplus", "sound-iqaudio"]
        readonly property var names: ({ "sound-dac": qsTr("HiFiBerry DAC, or another PCM5102 card"), "sound-dacplus": "HiFiBerry DAC+ / Amp2", "sound-iqaudio": "Raspberry Pi DAC+ (IQaudio)" })
        readonly property string chosen: cfg.overlays ? (cards.find(c => cfg.overlays[c].on || cfg.overlays[c].byHand) || "") : ""
        readonly property bool byHand: chosen !== "" && cfg.overlays[chosen].byHand
        visible: cfg.overlays !== undefined
        title: qsTr("Sound card on the GPIO pins")
        hint: qsTr("For a sound card that does not make itself known. Try it without first: many cards do.")
              + (byHand ? " " + qsTr("This is in config.txt itself, so it can only be changed there.") : "")
        Choice {
            width: 260
            options: [{ value: "none", label: qsTr("None") }].concat(sound.cards.map(c => ({ value: c, label: sound.names[c] })))
            value: sound.chosen || "none"
            busy: page.changing || sound.byHand
            onPicked: (v) => { if (v === "none") boot.setExtra(sound.chosen, false); else boot.setExtra(v, true); }
        }
    }
    Extra {
        key: "infrared"
        title: qsTr("Infrared receiver")
        about: qsTr("For a remote control, with a receiver like the TSOP38238 on GPIO 18 (pin 12).")
    }
    Extra {
        key: "power-button"
        title: qsTr("Power button on the GPIO pins")
        about: qsTr("A button between GPIO 3 (pin 5) and ground (pin 6) switches the computer off, and on again. It cannot be used together with I²C.")
    }
    Extra {
        key: "clock-ds3231"
        title: qsTr("Clock module (DS3231)")
        about: qsTr("Keeps the time while the computer is off and has no network. It is connected through I²C, which is turned on too.")
    }
    Extra {
        key: "wifi-off"
        title: qsTr("Turn off built-in Wi-Fi")
        about: qsTr("For a computer with a network cable or a Wi-Fi stick. Without one of those, the computer has no network after the restart.")
    }
    Extra {
        key: "bluetooth-off"
        title: qsTr("Turn off built-in Bluetooth")
        about: qsTr("Bluetooth keyboards, mice and speakers stop working, unless you use a Bluetooth stick.")
    }
}
