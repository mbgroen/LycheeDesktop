import QtQuick
import "../../common/qml"

// Startup: what the Pi starts to and from, and the bootloader.
SettingsPage {
    id: page
    readonly property var s: boot.state
    readonly property var fw: boot.firmware
    Component.onCompleted: boot.refresh()

    component Heading: Text {
        topPadding: 18
        bottomPadding: 2
        font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); font.weight: Font.Bold
        font.capitalization: Font.AllUppercase; font.letterSpacing: 0.6
        color: theme.muted
    }
    component Value: Text {
        font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink
        horizontalAlignment: Text.AlignRight
    }

    // ---- what it starts to ----------------------------------------------------
    Setting {
        title: qsTr("Start to the desktop")
        hint: qsTr("Off: the Pi starts to a text console, for example to use it as a server.")
        Switch {
            on: system.state.desktop
            opacity: system.busy === "desktop" ? 0.5 : 1
            onClicked: system.setDesktop(!system.state.desktop)
        }
    }
    Setting {
        title: qsTr("Picture while starting")
        hint: qsTr("Shows a picture instead of text while the Pi starts.")
        Switch {
            on: system.state.splash
            opacity: system.busy === "splash" ? 0.5 : 1
            onClicked: system.setSplash(!system.state.splash)
        }
    }

    // ---- what it starts from --------------------------------------------------
    Setting {
        title: qsTr("Starts from")
        hint: fw.loading ? qsTr("Checking…")
            : fw.orderList && fw.orderList.length ? qsTr("The order it tries: %1.").arg(fw.orderList.join(" → ")) : ""
        Value { text: s.runsFrom || s.startedFrom || "—" }
    }
    Setting {
        title: qsTr("Try first")
        hint: boot.busy === "order" ? qsTr("Writing the new order to the bootloader… This takes a few seconds.")
              : (fw.pendingList && fw.pendingList.length
               ? qsTr("From the next restart: %1.").arg(fw.pendingList.join(" → ")) + " " : "")
              + qsTr("Works from the next restart. When the first one has no system on it, the Pi starts from the next one, so the other drive stays a fallback.")
        Seg {
            width: 300
            opacity: boot.busy === "order" || fw.loading ? 0.5 : 1
            options: [{ value: "sd", label: qsTr("SD card") },
                      { value: "usb", label: s.pi5 ? qsTr("SSD or USB drive") : qsTr("USB drive") }]
            value: fw.pendingChoice || fw.choice || ""
            onPicked: (v) => { if (boot.busy === "" && !fw.loading) boot.setOrder(v) }
        }
    }

    // ---- the bootloader -------------------------------------------------------
    Heading { text: qsTr("Bootloader") }
    Setting {
        title: qsTr("Bootloader (EEPROM)")
        hint: fw.loading ? qsTr("Checking for updates…")
            : fw.written ? qsTr("A change is written to the bootloader and works when the Pi starts again.")
            : fw.pending ? qsTr("A change to the bootloader is installed when the Pi starts again. Do not switch it off while it starts.")
            : fw.available ? qsTr("A newer version is ready: %1.").arg(fw.latest)
            : qsTr("This is the newest version.")
        Value { text: fw.current || "—" }
    }
    Setting {
        // a Pi 5 writes the bootloader at once: then there is nothing left to cancel
        visible: !fw.loading && ((fw.pending && !fw.written) || (fw.available && !fw.pending))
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
}
