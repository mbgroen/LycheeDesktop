import QtQuick
import "../../common/qml"

// What is being done, what waits and what did not work, above the installed apps.
Column {
    id: root
    spacing: 6

    Text {
        x: 8
        height: implicitHeight + 6
        text: qsTr("In the queue")
        Accessible.role: Accessible.Heading
        Accessible.name: text
        font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.Bold; color: win.muted
    }
    Row {       // after the job that is busy the Pi restarts, turns off or logs out
        visible: market.leaving !== ""
        x: 8
        width: parent.width - 16
        spacing: 12
        Text {
            width: parent.width - stay.width - 12
            anchors.verticalCenter: parent.verticalCenter
            wrapMode: Text.WordWrap
            text: market.leaving === "logout" ? qsTr("You are logged out as soon as this is finished.")
                : market.leaving === "poweroff" ? qsTr("The Pi turns off as soon as this is finished.") : qsTr("The Pi restarts as soon as this is finished.")
            font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.dark
        }
        SmallBtn { id: stay; label: qsTr("Cancel"); anchors.verticalCenter: parent.verticalCenter; onClicked: market.stay() }
    }
    // Only as many rows as there are jobs, which then look up their own: with the list itself every change
    // would make all rows again, and the keyboard would lose its place
    ListModel { id: rows }
    readonly property int count: market.queue.length
    function fit() {
        while (rows.count < count) rows.append({ at: rows.count });
        if (rows.count > count) rows.remove(count, rows.count - count);
    }
    onCountChanged: fit()
    Component.onCompleted: fit()
    Repeater {
        model: rows
        Rectangle {
            id: row
            required property int index
            readonly property var job: market.queue[index] || { id: 0, package: "", name: "", icon: "", action: "", state: "waiting", error: "" }
            readonly property bool failed: job.state === "failed"
            readonly property string says: failed ? job.error
                : job.state === "running" ? (job.action === "upgrade" ? qsTr("Installing updates") : job.action === "remove" ? qsTr("Is being removed") : qsTr("Is being installed"))
                : job.action === "upgrade" ? qsTr("Waiting to be installed") : job.action === "remove" ? qsTr("Waiting to be removed") : qsTr("Waiting to be installed")
            width: root.width
            height: Math.max(54, words.implicitHeight + 14)
            radius: theme.radiusControl
            color: theme.card
            border.color: win.line
            Accessible.role: Accessible.StaticText
            Accessible.name: job.name + ": " + says
            AppLogo { id: logo; x: 10; anchors.verticalCenter: parent.verticalCenter; size: 32; source: row.job.icon; name: row.job.name }
            Column {
                id: words
                anchors { left: logo.right; leftMargin: 12; right: buttons.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: row.job.name
                    font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: win.ink
                }
                Text {
                    width: parent.width; wrapMode: Text.Wrap
                    text: row.says
                    font.family: "Inter"; font.pixelSize: theme.textHint; color: row.failed ? theme.danger : win.muted
                }
            }
            Row {
                id: buttons
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 8
                SmallBtn {
                    visible: row.failed
                    label: qsTr("Try again")
                    Accessible.name: qsTr("Try again: %1").arg(row.job.name)
                    onClicked: market.tryAgain(row.job.id)
                }
                SmallBtn {
                    visible: row.job.state !== "running"
                    label: row.failed ? qsTr("Clear") : qsTr("Take out")
                    Accessible.name: (row.failed ? qsTr("Clear: %1") : qsTr("%1 is waiting. Take it out of the queue")).arg(row.job.name)
                    onClicked: market.takeOut(row.job.id)
                }
                Text {
                    visible: row.job.state === "running"
                    text: market.progress + "%"
                    rightPadding: 8
                    font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.dark
                }
            }
        }
    }
    Item { width: 1; height: 10 }
}
