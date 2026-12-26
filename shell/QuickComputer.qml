import QtQuick

// The page "This computer" of the quick panel: what is wrong with advice, the battery and
// the power mode, the measurements, and the way to Remote access.
Column {
    id: root
    spacing: 10
    signal open(string page)

    // What is wrong, with advice
    Repeater {
        model: Health.problems
        Rectangle {
            id: problem
            required property var modelData
            readonly property color tint: modelData.level === 2 ? Theme.danger : Theme.warn
            width: root.width
            height: problemCol.implicitHeight + 20
            radius: Theme.radiusCard
            color: modelData.level === 2 ? Theme.dangerSoft : Theme.warnSoft
            Icon { anchors.verticalCenter: undefined; x: 16; y: 11; path: Icons.warning; size: 20; color: problem.tint }
            Column {
                id: problemCol
                x: 48; y: 10
                width: parent.width - 62
                spacing: 3
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: problem.modelData.title
                    color: problem.tint
                    font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.Bold }
                }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: problem.modelData.advice
                    color: Theme.ink
                    lineHeight: 1.15
                    font { family: Theme.font; pixelSize: Theme.textHint }
                }
            }
        }
    }

    BatteryCard { visible: Battery.available; width: parent.width }

    // The measurements: only what this computer can tell
    Rectangle {
        width: parent.width
        height: numbers.y + numbers.implicitHeight + 14
        radius: Theme.radiusCard
        color: Theme.subtle
        border.width: Theme.contrast ? 1 : 0
        border.color: Theme.line
        Row {
            x: 16; y: 14
            spacing: 10
            Icon { id: chip; path: Icons.chip; size: 20; color: Theme.inkMuted }
            Text {
                width: root.width - 32 - chip.width - 10; elide: Text.ElideRight
                anchors.verticalCenter: parent.verticalCenter
                text: SystemInfo.model
                color: Theme.ink
                font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.DemiBold }
            }
        }
        Grid {
            id: numbers
            x: 16; y: 26 + Math.max(20, Theme.textBody * 1.25)
            columns: 2
            rowSpacing: 12
            Repeater {
                model: [
                    [SystemInfo.cpu + "%", I18n.tr("Processor")],
                    Computer.sensor ? [SystemInfo.temperature + " °C", I18n.tr("Temperature")] : null,
                    [Health.format(SystemInfo.memUsed, 1) + " GB", I18n.tr("of %1 GB memory").arg(Math.round(SystemInfo.memTotal))],
                    Health.clockMHz > 0 ? [Health.clockMHz >= 1000 ? Health.format(Health.clockMHz / 1000, 1) + " GHz" : Health.clockMHz + " MHz", I18n.tr("Clock speed")] : null,
                    Health.fanRpm >= 0 ? [Health.fanRpm === 0 ? I18n.tr("Quiet") : I18n.tr("%1 rpm").arg(Health.fanRpm), I18n.tr("Fan")] : null,
                    Health.watts >= 0
                        ? ["≈ " + Health.format(Health.watts, 1) + " W", I18n.tr("Power use") + (Health.supplyVolts > 0 ? " · " + Health.format(Health.supplyVolts, 2) + " V" : "")]
                        : null
                ].filter(n => n !== null)
                Column {
                    required property var modelData
                    width: (root.width - 32) / 2
                    Accessible.role: Accessible.StaticText
                    Accessible.name: modelData[1] + ", " + modelData[0]
                    Text { width: parent.width - 8; elide: Text.ElideRight; text: modelData[0]; color: Theme.ink; font { family: Theme.font; pixelSize: Theme.textLarge; weight: Font.Bold } }
                    Text { width: parent.width - 8; elide: Text.ElideRight; text: modelData[1]; color: Theme.inkMuted; font { family: Theme.font; pixelSize: Theme.textHint } }
                }
            }
        }
    }

    PanelRow {
        width: parent.width
        block: true; more: true
        icon: Icons.remote
        title: I18n.tr("Remote access")
        detail: Remote.summary
        onClicked: root.open("remote")
    }
}
