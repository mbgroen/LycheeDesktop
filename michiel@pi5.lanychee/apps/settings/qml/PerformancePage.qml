import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// What raspi-config offers under Performance Options for this Pi.
SettingsPage {
    readonly property var s: performance.state
    Component.onCompleted: performance.refresh()

    Setting {
        title: qsTr("Temperature")
        hint: qsTr("Pi Lab shows more: speed, fan, power and warnings.")
        Text { text: s.temp + " °C"; font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.DemiBold; color: theme.ink }
    }
    Setting {
        visible: s.pi5 === true
        title: qsTr("More current for USB devices")
        hint: qsTr("Only with the official 27 W power supply, or one that gives 5 A. Then USB drives and other devices may use up to 1.6 A together.")
        Switch {
            on: s.usbUnlimited === true
            opacity: performance.busy === "usb" ? 0.5 : 1
            onClicked: performance.setUsbUnlimited(!on)
        }
    }
    Setting {
        visible: s.pi5 === false
        title: qsTr("Case fan on a GPIO pin")
        hint: qsTr("For a simple fan that is switched by one GPIO pin. The fan of a Pi 5 needs no setting.")
        Switch {
            on: s.fan === true
            opacity: performance.busy === "fan" ? 0.5 : 1
            onClicked: performance.setFan(!on, fanGpio.value, fanTemp.value)
        }
    }
    Setting {
        visible: s.pi5 === false && s.fan === true
        title: qsTr("Fan pin and temperature")
        hint: qsTr("The GPIO pin of the fan, and from how warm it turns on.")
        Row {
            spacing: 8
            SpinBox { id: fanGpio; from: 2; to: 27; value: s.fanGpio || 14; editable: true; width: 110 }
            SpinBox { id: fanTemp; from: 60; to: 120; stepSize: 5; value: s.fanTemp || 80; editable: true; width: 120
                      textFromValue: (v) => v + " °C"; valueFromText: (t) => parseInt(t) }
            Btn { height: 36; primary: true; label: qsTr("Save")
                  visible: fanGpio.value !== s.fanGpio || fanTemp.value !== s.fanTemp
                  onClicked: performance.setFan(true, fanGpio.value, fanTemp.value) }
        }
    }
}
