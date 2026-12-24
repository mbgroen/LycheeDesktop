import QtQuick
import "../../common/qml"

// The battery on the page Power and lock; nothing on a computer without one.
Column {
    visible: battery.info.percent !== undefined
    width: parent ? parent.width : 400

    Text {
        topPadding: 6
        bottomPadding: 2
        text: qsTr("Battery")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Setting {
        title: qsTr("Charge")
        hint: qsTr("You are warned when it is low. The top bar always shows it.")
        Text {
            text: visible ? battery.info.percent + "% · " + battery.info.status : ""
            visible: battery.info.percent !== undefined
            font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); color: theme.ink
        }
    }
    Setting {
        visible: battery.profiles.length > 1
        title: qsTr("Power mode")
        hint: qsTr("Saving makes the battery last longer, at the cost of speed.")
        Choice {
            width: 240
            value: battery.profile
            options: battery.profiles.map(p => ({ value: p, label: p === "power-saver" ? qsTr("Power saver")
                                                          : p === "performance" ? qsTr("Performance") : qsTr("Balanced") }))
            onPicked: v => battery.setProfile(v)
        }
    }
}
