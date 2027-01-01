import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// One app in full: what it is, a picture, and Install, Open or Remove.
Flickable {
    id: page

    readonly property var app: { win.tick; return win.open ? market.details(win.open) : ({}) }
    readonly property string turn: { market.queue; return win.open !== "" ? market.turn(win.open) : "" }
    readonly property bool mine: turn === "running" || (market.busy === win.open && win.open !== "")
    readonly property bool waits: turn === "waiting"
    readonly property bool canOpen: { win.tick; return win.open !== "" && market.state(win.open) === "open" }

    readonly property bool gone: { win.tick; return market.state(win.open) === "gone" }     // it came from a file

    readonly property bool flathub: !!app.flathub
    property var cost: ({})         // of an app from Flathub: what it takes, or what removing it gives
    readonly property bool fits: !flathub || !!app.installed || cost.fits !== false
    property bool removing: false
    readonly property var versions: app.choices || []        // the same app from apt and from Flathub
    property var costs: []          // what each of these takes, in the same order
    function look() {
        if (app.flathub) market.lookCost(win.open);
        for (const c of versions) market.lookCost(c.package);
        tell();
    }
    function tell() { cost = market.cost(win.open); costs = versions.map(c => c.installed ? "" : market.cost(c.package).words || ""); }
    onAppChanged: look()
    onVersionsChanged: look()       // worked out after the app itself
    Connections { target: market; function onCostChanged() { page.tell() } }
    Connections { target: win; function onOpenChanged() { page.removing = false; page.contentY = 0 } }

    contentHeight: body.implicitHeight + 20
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Basic.ScrollBar.vertical: ScrollLine { flick: page; gap: 4 }
    Column {
        id: body
        x: 8
        width: page.width - 16
        spacing: 18

        Btn { label: qsTr("Back"); icon: "M15 6l-6 6 6 6"; onClicked: win.open = "" }

        Row {
            width: parent.width - 4
            spacing: 20
            AppLogo { size: 84; source: page.app.icon || ""; name: page.app.name || "" }
            Column {
                width: parent.width - 84 - 2 * parent.spacing - actions.width   // logo, two gaps, the buttons
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: page.app.name || ""
                    font.family: "Inter"; font.pixelSize: theme.textTitle; font.weight: Font.Bold; color: win.ink
                }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: page.app.summary || ""
                    font.family: "Inter"; font.pixelSize: theme.textBody; color: win.muted
                }
                Row {
                    spacing: 8
                    Rectangle {
                        visible: (page.app.source || "") !== ""
                        height: 22; radius: theme.radiusControl; width: srcText.implicitWidth + 16; color: theme.subtle
                        Text { id: srcText; anchors.centerIn: parent; text: page.app.source || ""; font.family: "Inter"; font.pixelSize: theme.textSmall; font.weight: Font.DemiBold; color: win.muted }
                    }
                    Rectangle {
                        visible: !!page.app.installed
                        height: 22; radius: theme.radiusControl; width: instText.implicitWidth + 16; color: theme.soft
                        Text {
                            id: instText; anchors.centerIn: parent
                            text: page.app.versionShort ? qsTr("Installed · %1").arg(page.app.versionShort) : qsTr("Installed")
                            font.family: "Inter"; font.pixelSize: theme.textSmall; font.weight: Font.DemiBold; color: theme.dark
                        }
                    }
                    Rectangle {
                        visible: !page.app.installed && !!page.app.candidate
                        height: 22; radius: theme.radiusControl; width: verText.implicitWidth + 16; color: theme.subtle
                        Text { id: verText; anchors.centerIn: parent; text: qsTr("Version %1").arg(page.app.candidateShort || ""); font.family: "Inter"; font.pixelSize: theme.textSmall; font.weight: Font.DemiBold; color: win.muted }
                    }
                }
            }
            Row {
                id: actions
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Btn {
                    visible: page.waits
                    icon: win.clock
                    label: qsTr("Waiting")
                    Accessible.name: qsTr("%1 is waiting. Take it out of the queue").arg(page.app.name || "")
                    onClicked: market.cancel(win.open)
                }
                Btn {
                    visible: !page.app.installed && !page.mine && !page.gone && !page.waits && page.fits
                    primary: true
                    label: qsTr("Install")
                    onClicked: market.install(win.open)
                }
                Btn {
                    visible: !!page.app.installed && page.canOpen && !page.mine
                    primary: true
                    label: qsTr("Open")
                    onClicked: market.open(win.open)
                }
                Btn {
                    visible: !!page.app.installed && !page.mine && !page.app.keep && !page.waits
                    label: confirm ? qsTr("Really remove?") : qsTr("Remove")
                    property bool confirm: false
                    onClicked: { if (page.flathub) page.removing = !page.removing; else if (confirm) { confirm = false; market.remove(win.open) } else { confirm = true; forget.restart() } }
                    Timer { id: forget; interval: 4000; onTriggered: parent.confirm = false }
                }
                Text {
                    visible: page.mine
                    text: market.progress + "%"
                    font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.dark
                }
            }
        }

        Rectangle {     // two sources have this app: which one you want
            visible: page.versions.length > 1
            width: parent.width
            height: sources.implicitHeight + 28
            radius: theme.radiusControl
            color: theme.subtle
            Column {
                id: sources
                x: 14; y: 14; width: parent.width - 28
                spacing: 10
                Flow {
                    width: parent.width
                    spacing: 12
                    Text {
                        height: pick.height; verticalAlignment: Text.AlignVCenter
                        text: qsTr("Which version")
                        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: win.ink
                    }
                    Seg {
                        id: pick
                        name: qsTr("Which version")
                        width: implicitWidth
                        options: page.versions.map(c => ({ value: c.package, label: c.version ? c.source + " · " + c.version : c.source }))
                        value: win.open
                        onPicked: value => win.open = value
                    }
                }
                Repeater {
                    model: page.versions
                    delegate: Text {
                        required property var modelData
                        required property int index
                        readonly property string words: modelData.installed ? qsTr("Installed") : page.costs[index] || ""
                        visible: words !== ""
                        width: sources.width; wrapMode: Text.WordWrap
                        text: modelData.source + ": " + words
                        Accessible.role: Accessible.StaticText
                        Accessible.name: text
                        font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted
                    }
                }
                Text {
                    visible: text !== ""
                    width: parent.width; wrapMode: Text.WordWrap
                    text: page.app.otherWords || ""
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                    font.family: "Inter"; font.pixelSize: theme.textBody; color: win.ink
                }
            }
        }

        Rectangle {     // removing an app from Flathub: what else may go
            visible: page.removing && !!page.app.installed && !page.mine && !page.waits
            width: parent.width
            height: choices.implicitHeight + 28
            radius: theme.radiusControl
            color: theme.subtle
            onVisibleChanged: { data_.on = false; unused.on = true }
            Column {
                id: choices
                x: 14; y: 14; width: parent.width - 28
                spacing: 12
                Row {
                    width: parent.width; spacing: 12
                    Switch { id: data_; name: dataText.text; onClicked: on = !on; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        id: dataText
                        width: parent.width - data_.width - 12; wrapMode: Text.WordWrap; anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Also remove its settings and what it kept for you. This cannot be undone. Files in your own folders stay.")
                        font.family: "Inter"; font.pixelSize: theme.textBody; color: win.ink
                    }
                }
                Row {
                    visible: !!page.cost.unused
                    width: parent.width; spacing: 12
                    Switch { id: unused; on: true; name: unusedText.text; onClicked: on = !on; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        id: unusedText
                        width: parent.width - unused.width - 12; wrapMode: Text.WordWrap; anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Also remove shared parts that no other app needs: %1").arg(page.cost.unused || "")
                        font.family: "Inter"; font.pixelSize: theme.textBody; color: win.ink
                    }
                }
                Row {
                    spacing: 8
                    Btn {
                        primary: true
                        label: qsTr("Remove")
                        onClicked: { page.removing = false; market.removeWith(win.open, data_.on, unused.on && !!page.cost.unused) }
                    }
                    Btn { label: qsTr("Cancel"); onClicked: page.removing = false }
                }
            }
        }

        Rectangle {     // from Flathub: what it takes, who made it and what it may reach
            visible: page.flathub
            width: parent.width
            height: about.implicitHeight + 28
            radius: theme.radiusControl
            color: theme.subtle
            Column {
                id: about
                x: 14; y: 14; width: parent.width - 28
                spacing: 8
                component Line: Text {
                    width: about.width; wrapMode: Text.WordWrap
                    visible: text !== ""
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                    font.family: "Inter"; font.pixelSize: theme.textBody; color: win.ink
                }
                Line { text: page.app.installed || (page.versions.length > 1 && page.fits) ? "" : page.cost.words || ""; font.weight: Font.DemiBold; color: page.fits ? win.ink : theme.danger }
                Line { text: page.app.makerWords || "" }
                Line {
                    readonly property var words: page.app.reachWords || []
                    text: words.length > 0 ? qsTr("It may use this without asking you: %1.").arg(words.join(" · "))
                                           : page.app.reach ? qsTr("It reaches nothing of yours without asking you.") : ""
                }
                Line { text: qsTr("It is only for you, not for other people on this Pi."); font.pixelSize: theme.textHint; color: win.muted }
            }
        }

        Rectangle {     // the last time it did not work: why
            visible: page.turn === "failed"
            width: parent.width
            height: why.implicitHeight + 24
            radius: theme.radiusControl
            color: theme.soft
            Text {
                id: why
                x: 14; width: parent.width - 28; anchors.verticalCenter: parent.verticalCenter
                wrapMode: Text.Wrap
                text: { market.queue; return page.turn === "failed" ? market.problem(win.open) : "" }
                Accessible.role: Accessible.StaticText
                Accessible.name: text
                font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.dark
            }
        }

        Image {
            id: shot
            visible: status === Image.Ready
            width: Math.min(parent.width, 720)
            height: visible ? Math.min(implicitHeight * width / Math.max(1, implicitWidth), 420) : 0
            fillMode: Image.PreserveAspectFit
            horizontalAlignment: Image.AlignLeft
            asynchronous: true
            source: page.app.screenshot || ""
        }

        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            visible: text !== ""
            text: page.app.description || ""
            lineHeight: 1.3
            font.family: "Inter"; font.pixelSize: theme.textBody; color: win.ink
        }

        Column {
            spacing: 4
            Text {
                visible: (page.app.homepage || "") !== ""
                text: "<a href=\"" + page.app.homepage + "\">" + qsTr("Website") + "</a>"
                textFormat: Text.StyledText
                linkColor: theme.dark
                onLinkActivated: link => Qt.openUrlExternally(link)
                font.family: "Inter"; font.pixelSize: theme.textBody
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; cursorShape: Qt.PointingHandCursor }
            }
            Text {
                text: qsTr("Package: %1").arg(win.open.replace("flatpak:", ""))
                font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted
            }
            Text {   // the full version numbers, for whoever wants them
                visible: !!(page.app.version || page.app.candidate)
                text: page.app.version && page.app.candidate && page.app.version !== page.app.candidate
                      ? qsTr("Version: %1 (available: %2)").arg(page.app.version).arg(page.app.candidate)
                      : qsTr("Version: %1").arg(page.app.version || page.app.candidate || "")
                font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted
            }
        }
    }
}
