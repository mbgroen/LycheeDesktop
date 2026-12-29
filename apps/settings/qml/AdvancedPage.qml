import QtQuick
import "../../common/qml"

// The rest of raspi-config: first what is rarely needed, then what can do harm. The last ones say
// what can go wrong and ask once more.
SettingsPage {
    id: page
    readonly property var s: advanced.state
    readonly property var fw: boot.firmware
    readonly property bool changing: advanced.busy !== "" || boot.busy !== ""
    property string sure: ""           // the change that waits for your yes

    Component.onCompleted: { advanced.refresh(); boot.refresh(); }

    component OnOff: Setting {
        id: one
        property bool on
        property string key            // what advanced or boot is busy with
        signal picked(bool on)
        Switch {
            on: one.on
            opacity: advanced.busy === one.key || boot.busy === one.key ? 0.5 : 1
            onClicked: if (!page.changing) one.picked(!one.on)
        }
    }
    component Sure: Setting {          // asks once more
        id: ask
        property string key
        property string yes
        signal agreed()
        visible: page.sure === key
        onVisibleChanged: if (visible) Qt.callLater(page.reveal, ask)
        Row {
            spacing: 8
            Btn { label: qsTr("Cancel"); onClicked: page.sure = "" }
            Btn { primary: true; label: ask.yes; onClicked: if (!page.changing) { page.sure = ""; ask.agreed(); } }
        }
    }
    component Says: Text {
        width: parent.width
        topPadding: 4; bottomPadding: 8
        wrapMode: Text.WordWrap
        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
    }

    // ---- rarely needed --------------------------------------------------------
    Says { text: qsTr("You rarely need these settings. Change only what you know.") }
    OnOff {
        key: "serial"
        title: qsTr("Log in over the serial port")
        hint: qsTr("With a cable on the serial port you see the computer start and can log in, without a screen or network. So can anyone else with such a cable and a password.")
        on: s.serial === true
        onPicked: on => advanced.setSerial(on)
    }
    OnOff {
        key: "names"
        title: qsTr("Network adapters keep their own name")
        hint: qsTr("The name then holds the number of the adapter, like enx001122334455, so two adapters never swap. Off: eth0 and wlan0. What uses the old name, like a fixed address, may have to be set again.")
        on: s.ownNames === true
        onPicked: on => advanced.setOwnNames(on)
    }
    OnOff {
        visible: computer.has.bootloader
        key: "network"
        title: qsTr("Start from the network")
        hint: qsTr("When no drive has a system on it, the computer starts from a server on the network. The boot order stays as it is.")
        on: fw.network === true
        onPicked: on => { if (!fw.loading) boot.setNetwork(on); }
    }
    OnOff {
        visible: computer.has.bootloader
        key: "install"
        title: qsTr("Always show the network install screen")
        hint: qsTr("For a few seconds after switching on, the computer offers to install a system over the network. Off: only when you hold Shift, or when it finds no system.")
        on: fw.installScreen === true
        onPicked: on => { if (!fw.loading) boot.setInstallScreen(on); }
    }
    OnOff {
        visible: computer.has.pi5
        key: "two"
        title: qsTr("Two copies of the bootloader")
        hint: qsTr("An update is written beside the old bootloader, so the computer still starts when the update fails.")
        on: s.twoBootloaders === true
        onPicked: on => advanced.setTwoBootloaders(on)
    }
    OnOff {
        visible: computer.has.composite
        key: "composite"
        title: qsTr("Analogue video")
        hint: qsTr("For an old television with a composite connector.")
        on: s.composite === true
        // before generation 5 the HDMI connectors go off
        onPicked: on => { if (on && !computer.has.pi5) page.sure = "composite"; else advanced.setComposite(on); }
    }
    Sure {
        key: "composite"
        title: qsTr("Turn HDMI off?")
        hint: qsTr("On this computer HDMI does not work together with analogue video: after the restart an HDMI screen stays black. To go back without a television: put the SD card or SSD in another computer, open config.txt and remove “,composite”.")
        yes: qsTr("Turn on")
        onAgreed: advanced.setComposite(true)
    }

    // ---- can do harm ----------------------------------------------------------
    PartHeading { part: "risky"; text: qsTr("Can do harm") }
    Says {
        color: theme.danger
        text: qsTr("These settings can damage the system or make the computer unsafe. Make a backup first, and leave them alone when you are not sure.")
    }
    Setting {
        visible: computer.has.bootloader
        title: qsTr("Reset the bootloader")
        hint: qsTr("Puts back the standard settings of the bootloader, for when the computer starts badly because of a change to them.")
        Btn {
            opacity: boot.busy === "reset" ? 0.5 : 1
            label: qsTr("Reset…")
            onClicked: if (!page.changing) page.sure = "reset"
        }
    }
    Sure {
        key: "reset"
        title: qsTr("Put back the standard settings?")
        hint: qsTr("The boot order and everything else that was changed in the bootloader is lost. An SSD that needs a setting of its own may no longer start. Do not switch the computer off meanwhile, nor at the next start.")
        yes: qsTr("Reset")
        onAgreed: boot.resetFirmware()
    }
    OnOff {
        key: "beta"
        title: qsTr("Test versions (beta)")
        hint: qsTr("Updates of Raspberry Pi OS that are still being tested, also of the bootloader.")
        on: s.beta === true
        onPicked: on => { if (on) page.sure = "beta"; else advanced.setBeta(false); }
    }
    Sure {
        key: "beta"
        title: qsTr("Use test versions?")
        hint: qsTr("Programs can stop working, and the computer may no longer start after an update. Turning this off later does not bring the old versions back: that takes a backup or a new installation.")
        yes: qsTr("Turn on")
        onAgreed: advanced.setBeta(true)
    }
    OnOff {
        visible: users.admin
        key: "admin"
        title: qsTr("Administrator without a password")
        hint: qsTr("The system then never asks for your password when something is to be changed.")
        on: s.asksPassword === false
        onPicked: on => { if (on) page.sure = "admin"; else advanced.askPassword(); }
    }
    Setting {
        id: admin
        visible: page.sure === "admin"
        title: qsTr("Never ask for your password again?")
        onVisibleChanged: if (visible) { Qt.callLater(page.reveal, why); secret.forceActiveFocus(); } else secret.text = ""
        Row {
            spacing: 8
            PageField {
                id: secret
                width: 180
                echoMode: TextInput.Password
                placeholderText: qsTr("Your password")
                onAccepted: never.clicked()
            }
            Btn { label: qsTr("Cancel"); onClicked: page.sure = "" }
            Btn {
                id: never
                primary: true
                label: qsTr("Turn on")
                onClicked: if (!page.changing && secret.text) { const word = secret.text; page.sure = ""; advanced.neverAskPassword(word); }
            }
        }
    }
    Says {
        id: why
        visible: admin.visible
        text: qsTr("Every program you start, and everyone who uses this computer as you, also from outside, can then change or erase everything without you noticing. Type your password to turn it on.")
    }
}
