import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// A package file (.deb) from a disk: choose it, see what is in it and what it does, and install it.
// The texts in a package are from whoever made it: always PlainText.
Flickable {
    id: page

    readonly property var file: market.file
    readonly property bool known: !!file.package            // it is a package, also when it does not fit
    readonly property bool fits: known && !file.problem
    readonly property bool mine: market.busy !== "" && market.busy === file.package
    readonly property bool installed: known && file.installed !== ""
    readonly property bool waits: { market.queue; return known && market.turn(file.package) === "waiting" }

    function go() {
        if (market.readingFile || market.busy !== "" || market.queued || (page.file.askPassword && secret.text === "")) return;
        const word = secret.text;
        secret.text = "";                                   // a password never stays in a field
        market.installFile(word);
    }
    onVisibleChanged: secret.text = ""

    contentHeight: body.implicitHeight + 20
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Basic.ScrollBar.vertical: ScrollLine { flick: page; gap: 4 }

    component Words: Text {
        width: parent.width
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        font.family: "Inter"; font.pixelSize: theme.textBody; color: win.ink
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }

    Column {
        id: body
        x: 8
        width: page.width - 16
        spacing: 18

        Words {
            color: win.muted
            text: qsTr("Install a package (.deb) that you downloaded or have on a disk. Market first shows what is in it.")
        }
        Btn {
            primary: !page.known
            label: page.file.file ? qsTr("Choose another file…") : qsTr("Choose a file…")
            icon: "M4 7a2 2 0 0 1 2-2h4l2 2h6a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2z"
            opacity: market.busy === "" || market.queued ? 1 : 0.5     // looking is fine while the queue works
            onClicked: if (market.busy === "" || market.queued) market.chooseFile()
        }
        Words {
            visible: market.readingFile && !page.file.file
            color: win.muted
            text: qsTr("Reading the file…")
        }

        Row {
            visible: page.known
            width: parent.width - 4
            spacing: 20
            AppLogo { size: 84; source: page.file.icon || ""; name: page.file.name || "" }
            Column {
                width: parent.width - 84 - parent.spacing
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Words { text: page.file.name || ""; font.pixelSize: theme.textTitle; font.weight: Font.Bold }
                Words { visible: text !== ""; text: page.file.summary || ""; color: win.muted }
                Words {
                    font.pixelSize: theme.textHint; color: win.muted
                    text: [qsTr("Version %1").arg(page.file.versionShort || ""),
                           page.file.maker ? qsTr("Made by %1").arg(page.file.maker) : "", page.file.file || ""].filter(t => t !== "").join("  ·  ")
                }
                Text {      // the address itself, so you see where it goes
                    visible: !!page.file.website
                    width: Math.min(implicitWidth, parent.width)
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: page.file.website || ""
                    font.family: "Inter"; font.pixelSize: theme.textHint; font.underline: true; color: theme.dark
                    activeFocusOnTab: visible
                    function visit() { Qt.openUrlExternally(page.file.website); }
                    Accessible.role: Accessible.Link
                    Accessible.name: qsTr("Website") + ": " + text
                    Accessible.onPressAction: visit()
                    Keys.onReturnPressed: visit()
                    Keys.onSpacePressed: visit()
                    FocusRing {}
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: parent.visit() }
                }
            }
        }

        // Why it cannot be installed
        Rectangle {
            visible: !!page.file.why
            width: parent.width
            height: why.implicitHeight + 24
            radius: theme.radiusControl
            color: theme.soft
            Words { id: why; x: 14; width: parent.width - 28; anchors.verticalCenter: parent.verticalCenter; text: page.file.why || ""; color: theme.dark }
        }

        // What installing it does
        Column {
            visible: page.fits
            width: parent.width
            spacing: 6
            Words {
                visible: text !== ""
                font.weight: Font.DemiBold
                text: page.file.relation === "same" ? qsTr("This version is already installed.")
                    : page.file.relation === "newer" ? qsTr("Replaces version %1.").arg(page.file.installedShort)
                    : page.file.relation === "older" ? qsTr("Older than the version you have now (%1).").arg(page.file.installedShort) : ""
            }
            Words { visible: (page.file.adds || []).length > 0; text: qsTr("Also installs: %1").arg((page.file.adds || []).join(", ")) }
            Words { visible: (page.file.removes || []).length > 0; color: theme.danger; text: qsTr("Removes: %1").arg((page.file.removes || []).join(", ")) }
            Words { color: win.muted; text: qsTr("A package can change everything on this Pi, and nobody has checked this one. Only install it when you trust who made it.") }
        }

        Row {
            visible: page.fits && !page.mine
            spacing: 8
            Basic.TextField {
                id: secret
                EditMenu {}
                visible: !!page.file.askPassword
                width: 240; height: theme.heightControl
                echoMode: TextInput.Password
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                placeholderText: qsTr("Your password")
                Accessible.name: placeholderText
                font.family: "Inter"; font.pixelSize: theme.textBody; color: win.ink
                placeholderTextColor: win.muted
                background: Rectangle { radius: theme.radiusControl; color: theme.field; border.width: secret.activeFocus ? 2 : 0; border.color: theme.accent }
                onAccepted: page.go()
            }
            Btn {
                primary: page.file.relation !== "same"
                opacity: market.busy !== "" || market.queued || market.readingFile || (page.file.askPassword && secret.text === "") ? 0.5 : 1
                label: page.file.relation === "same" ? qsTr("Install again") : qsTr("Install")
                onClicked: page.go()
            }
            Btn {
                visible: { win.tick; return page.installed && market.state(page.file.package) === "open" }
                label: qsTr("Open")
                onClicked: market.open(page.file.package)
            }
            Btn {
                visible: page.installed && !page.file.keep && !page.waits
                label: confirm ? qsTr("Really remove?") : qsTr("Remove")
                property bool confirm: false
                onClicked: { if (confirm) { confirm = false; market.remove(page.file.package) } else { confirm = true; forget.restart() } }
                Timer { id: forget; interval: 4000; onTriggered: parent.confirm = false }
            }
        }

        // It asks for your password, which is never kept: so it cannot wait in the queue itself
        Words { visible: page.fits && market.queued; text: qsTr("This can start when the queue is finished.") }

        Words { visible: text !== ""; text: page.file.description || ""; lineHeight: 1.3 }
    }
}
