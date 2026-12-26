import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// What raspi-config offers under Performance Options for this Pi. On the page Startup and speed.
Column {
    id: page
    width: parent ? parent.width : 400
    readonly property var s: performance.state
    readonly property bool working: performance.busy === "install" || performance.busy === "overlay"
    property bool asking: false        // turning "forget changes" on waits for your yes
    property bool sure: false          // Restart now: the second click does it
    Timer { id: unsure; interval: 4000; onTriggered: page.sure = false }
    Component.onCompleted: performance.refresh()

    Setting {
        title: qsTr("Temperature")
        hint: qsTr("Pi Lab shows more: speed, fan, power and warnings.")
        Text { text: s.temp + " °C"; font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.DemiBold; color: theme.ink }
    }
    Setting {
        visible: computer.has.pi5
        title: qsTr("More current for USB devices")
        hint: qsTr("Only with the official 27 W power supply, or one that gives 5 A. Then USB drives and other devices may use up to 1.6 A together.")
        Switch {
            on: s.usbUnlimited === true
            opacity: performance.busy === "usb" ? 0.5 : 1
            onClicked: performance.setUsbUnlimited(!on)
        }
    }
    Setting {
        visible: computer.has.gpio && !computer.has.pi5
        title: qsTr("Case fan on a GPIO pin")
        hint: qsTr("For a simple fan that is switched by one GPIO pin. The fan of a Pi 5 needs no setting.")
        Switch {
            on: s.fan === true
            opacity: performance.busy === "fan" ? 0.5 : 1
            onClicked: performance.setFan(!on, fanGpio.value, fanTemp.value)
        }
    }
    Setting {
        visible: computer.has.gpio && !computer.has.pi5 && s.fan === true
        title: qsTr("Fan pin and temperature")
        hint: qsTr("The GPIO pin of the fan, and from how warm it turns on.")
        Row {
            spacing: 8
            SpinBox { id: fanGpio; from: 2; to: 27; value: s.fanGpio || 14; editable: true; width: 110 }
            SpinBox { id: fanTemp; from: 60; to: 120; stepSize: 5; value: s.fanTemp || 80; editable: true; width: 120
                      textFromValue: (v) => v + " °C"; valueFromText: (t) => parseInt(t) }
            Btn { height: theme.heightControl; primary: true; label: qsTr("Save")
                  visible: fanGpio.value !== s.fanGpio || fanTemp.value !== s.fanTemp
                  onClicked: performance.setFan(true, fanGpio.value, fanTemp.value) }
        }
    }

    // ---- the overlay file system ------------------------------------------------
    Setting {
        objectName: "part-forgets"
        title: qsTr("Forget changes at restart")
        hint: performance.busy === "install" ? qsTr("Installing what this needs… This can take a few minutes.")
            : s.forgets ? (s.forgetsNext
                ? qsTr("This is on. Everything you save on this computer, also in your home folder, is gone at the next restart. Files on a USB drive or another computer stay. Updates have to wait until this is off.")
                : qsTr("Off from the next restart. Until then it is still on: what you save on this computer before that is gone."))
            : s.forgetsFailed ? qsTr("This is chosen, but it did not work: the computer started as usual and keeps your changes. Turn it off here.")
            : s.forgetsNext ? qsTr("On from the next restart. What you save before that is kept.")
            : qsTr("Every restart brings the computer back to how it is when you turn this on, for example for a classroom or an exhibition. The SD card also wears less, and can take it when the power is cut.")
        Switch {
            on: s.forgetsNext === true || page.asking
            opacity: page.working ? 0.5 : 1
            onClicked: {
                if (page.working) return;
                if (page.asking) page.asking = false;
                else if (s.forgetsNext) performance.setForgets(false);
                else if (s.forgets) performance.setForgets(true);
                else page.asking = true;
            }
        }
    }
    Setting {
        visible: page.asking
        title: qsTr("Everything you save from then on is lost at each restart")
        hint: qsTr("Also documents, photos and settings in the home folder of everybody on this computer, new apps and updates. Save what you want to keep on a USB drive or another computer. You can turn this off again on this page; that also takes a restart.")
              + (s.forgetsReady ? "" : " " + qsTr("The first time, some extra software from Debian (overlayroot) is installed."))
        Row {
            spacing: 8
            Btn { label: qsTr("Cancel"); onClicked: page.asking = false }
            Btn {
                primary: true
                label: s.forgetsReady ? qsTr("Turn on") : qsTr("Install and turn on")
                onClicked: { page.asking = false; performance.setForgets(true); }
            }
        }
    }
    Setting {
        visible: !page.working && s.forgets !== undefined && s.forgets !== s.forgetsNext && !s.forgetsFailed
        title: qsTr("Waiting for the next restart")
        hint: s.forgets ? qsTr("Copy new files you want to keep to a USB drive first.") : qsTr("Save your work first.")
        Btn {
            primary: true
            label: page.sure ? qsTr("Click once more") : qsTr("Restart now")
            onClicked: {
                if (page.sure) performance.restart();
                else { page.sure = true; unsure.restart(); }
            }
        }
    }
    Setting {
        visible: s.bootLocked === true
        title: qsTr("The boot partition can only be read")
        hint: qsTr("Changes in Startup and some updates do not work because of that. It was left like this when forgetting changes was turned off, or set with raspi-config.")
        Btn {
            opacity: page.working ? 0.5 : 1
            label: qsTr("Make it writable")
            onClicked: if (!page.working) performance.setForgets(false)
        }
    }
}
