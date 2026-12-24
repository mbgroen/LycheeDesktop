import QtQuick
import QtQuick.Window
import "../../common/qml"

// Music: radio, your own music and media servers on the left; the chosen one on
// the right; what plays at the bottom. Texts use qsTr(); the translations are
// in ../i18n and ../../common/i18n.
Window {
    id: win

    width: 1100
    height: 720
    minimumWidth: 900
    minimumHeight: 580
    visible: true
    title: qsTr("Music")
    color: theme.window
    palette { window: theme.window; windowText: theme.ink; base: theme.card; text: theme.ink; button: theme.field
              buttonText: theme.ink; highlight: theme.accent; highlightedText: "white"; placeholderText: theme.faint; mid: theme.track }

    readonly property color ink: theme.ink
    readonly property color muted: theme.muted
    readonly property color line: theme.line

    // radio, favourites, library, or a server: "server:<udn>"
    property string page: radio.favourites.length > 0 ? "favourites" : "radio"
    property string query: ""
    property var album: null            // the album that is open in My music

    readonly property var icons: ({
        radio: "M4 9h16v11H4zM8 9l9-5M8 14.5a1.5 1.5 0 1 0 0 .01M13 13h4M13 16h4",
        favourites: "M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z",
        library: "M9 18V6l11-2v12M9 18a3 3 0 1 1-6 0a3 3 0 0 1 6 0zM20 16a3 3 0 1 1-6 0a3 3 0 0 1 6 0z",
        server: "M4 5h16v6H4zM4 13h16v6H4zM8 8h.01M8 16h.01",
        search: "M11 4a7 7 0 1 0 0 14a7 7 0 1 0 0-14M20 20l-3.5-3.5",
        play: "M8 5v14l11-7z",
        pause: "M7 5h3v14H7zM14 5h3v14h-3z",
        stop: "M6 6h12v12H6z",
        next: "M6 5v14l9-7zM18 5v14",
        prev: "M18 5v14l-9-7zM6 5v14",
        repeat: "M4 12V9a3 3 0 0 1 3-3h11M15 3l3 3-3 3M20 12v3a3 3 0 0 1-3 3H6M9 21l-3-3 3-3",
        speaker: "M5 9h3l5-4v14l-5-4H5zM16 9a4 4 0 0 1 0 6M18.5 6.5a8 8 0 0 1 0 11",
        refresh: "M20 12a8 8 0 1 1-2.3-5.7M20 4v5h-5",
        folder: "M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z",
        star: "M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z"
    })

    function choose(key) { page = key; album = null; field.text = ""; if (key.startsWith("server:")) network.open(key.slice(7)); }
    function say(text, bad) { toast.text = text; toast.bad = bad; toast.opacity = 1; toastTimer.restart(); }
    function time(s) {
        s = Math.max(0, Math.floor(s));
        const m = Math.floor(s / 60), h = Math.floor(m / 60);
        const ss = (s % 60 < 10 ? "0" : "") + s % 60;
        return h > 0 ? h + ":" + (m % 60 < 10 ? "0" : "") + m % 60 + ":" + ss : m + ":" + ss;
    }
    function playStation(st) { radio.countClick(st.uuid); player.playStation(st); }

    Connections { target: player; function onFailed(t) { win.say(t, true) } }
    Connections { target: radio; function onFailed(t) { win.say(t, true) } }
    Connections { target: network; function onFailed(t) { win.say(t, true) } }
    Connections {
        target: speakers
        function onWarn(t) { win.say(t, true) }
        // Never let the music move to another speaker on its own
        function onLost() { if (player.state !== "stopped") { player.stop(); win.say(qsTr("The speaker went away, so the music stopped."), true); } }
    }
    // The player plays on the chosen speaker, and moves along when you choose another
    Binding { target: player; property: "target"; value: speakers.node }

    // Space plays and pauses, unless you are typing in the search field
    Shortcut { sequence: "Space"; enabled: !field.activeFocus; onActivated: player.toggle() }
    Shortcut { sequence: "Ctrl+F"; onActivated: field.forceActiveFocus() }
    Shortcut { sequence: "Escape"; enabled: speakerMenu.open; onActivated: speakerMenu.open = false }

    // ---- the list on the left -------------------------------------------------------
    Rectangle {
        id: side
        anchors { left: parent.left; top: parent.top; bottom: bar.top; margins: 18; leftMargin: 10; bottomMargin: 12 }
        width: Math.round(240 * Math.max(1, theme.textScale))
        color: "transparent"      // the list lies on the window, only the page is a card

        Text {
            id: heading
            x: 20; y: 18
            text: qsTr("Music")
            font.family: "Inter"; font.pixelSize: Math.round(20 * theme.textScale); font.weight: Font.Bold; color: win.ink
        }
        HelpButton {
            anchors { right: parent.right; rightMargin: 14; verticalCenter: heading.verticalCenter }
            page: win.page
        }

        Flickable {
            anchors { top: heading.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
            contentHeight: sideCol.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: sideCol
                width: parent.width
                spacing: 2

                component Entry: Rectangle {
                    id: entry
                    property string key
                    property string label
                    property string icon
                    property bool busy: false
                    readonly property bool chosen: win.page === key
                    width: sideCol.width
                    height: 36
                    radius: 11
                    activeFocusOnTab: true
                    Accessible.role: Accessible.PageTab
                    Accessible.name: entry.label
                    Accessible.selected: chosen
                    Accessible.onPressAction: win.choose(entry.key)
                    Keys.onSpacePressed: win.choose(entry.key)
                    Keys.onReturnPressed: win.choose(entry.key)
                    FocusRing { anchors.margins: 0 }
                    color: chosen ? theme.soft : (area.containsMouse ? theme.field : "transparent")
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 12
                        spacing: 11
                        Icon { path: entry.icon; size: 17; color: entry.chosen ? theme.dark : win.muted; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            width: sideCol.width - 60; elide: Text.ElideRight
                            text: entry.label
                            anchors.verticalCenter: parent.verticalCenter
                            font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale)
                            font.weight: entry.chosen ? Font.DemiBold : Font.Normal
                            color: entry.chosen ? theme.dark : win.ink
                        }
                    }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.choose(entry.key) }
                }
                component Group: Text {
                    width: sideCol.width
                    leftPadding: 12; topPadding: 16; bottomPadding: 6
                    font.family: "Inter"; font.pixelSize: Math.round(11 * theme.textScale); font.weight: Font.DemiBold
                    font.letterSpacing: 0.6
                    color: win.muted
                }

                Group { text: qsTr("Radio").toUpperCase(); topPadding: 0 }
                Entry { key: "favourites"; label: qsTr("Favourites"); icon: win.icons.favourites }
                Entry { key: "radio"; label: qsTr("Stations"); icon: win.icons.radio }

                Group { text: qsTr("On this computer").toUpperCase() }
                Entry { key: "library"; label: qsTr("My music"); icon: win.icons.library }

                Item {
                    width: sideCol.width; height: netHead.height
                    Group { id: netHead; text: qsTr("On your network").toUpperCase() }
                    Icon {
                        anchors { right: parent.right; rightMargin: 12; bottom: parent.bottom; bottomMargin: 6 }
                        path: win.icons.refresh; size: 14
                        color: refreshArea.containsMouse ? theme.dark : win.muted
                        opacity: network.searching ? 0.4 : 1
                        MouseArea { id: refreshArea; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: network.search() }
                    }
                }
                Repeater {
                    model: network.servers
                    Entry { required property var modelData; key: "server:" + modelData.udn; label: modelData.name; icon: win.icons.server }
                }
                Text {
                    visible: network.servers.length === 0
                    width: sideCol.width
                    leftPadding: 12; rightPadding: 12; topPadding: 2
                    wrapMode: Text.WordWrap
                    text: network.searching ? qsTr("Looking for media servers…") : qsTr("No media servers found (DLNA).")
                    font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: win.muted
                }
            }
        }
    }

    // ---- the chosen page --------------------------------------------------------------
    Rectangle {
        id: main
        anchors { left: side.right; leftMargin: 14; right: parent.right; top: parent.top; bottom: bar.top; margins: 18; bottomMargin: 12 }
        radius: 18
        color: theme.card
        border.color: win.line
        clip: true

        Text {
            id: title
            x: 26; y: 20
            width: parent.width - 26 - search.width - 40
            elide: Text.ElideRight
            text: win.page === "favourites" ? qsTr("Favourite stations")
                : win.page === "radio" ? (win.query.trim().length > 1 ? qsTr("Stations") : qsTr("Popular stations"))
                : win.page === "library" ? (win.album ? win.album.name : qsTr("My music"))
                : (network.path.length ? network.path[network.path.length - 1].title : "")
            font.family: "Inter"; font.pixelSize: Math.round(20 * theme.textScale); font.weight: Font.Bold; color: win.ink
        }

        Rectangle {
            id: search
            visible: win.page === "radio" || win.page === "library"
            anchors { right: parent.right; rightMargin: 22; verticalCenter: title.verticalCenter }
            width: 300; height: 38; radius: 12
            color: theme.field
            border.color: field.activeFocus ? theme.accent : "transparent"
            border.width: 1.5
            Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 16; color: win.muted; path: win.icons.search }
            TextInput {
                id: field
                anchors { left: parent.left; leftMargin: 36; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); color: win.ink
                selectionColor: theme.soft; selectedTextColor: win.ink
                clip: true
                onTextChanged: { win.query = text; if (win.page === "radio") searchTimer.restart(); else win.album = null; }
                Keys.onEscapePressed: text = ""
                Text {
                    visible: field.text === ""
                    text: win.page === "radio" ? qsTr("Search all stations…") : qsTr("Search your music…")
                    color: win.muted
                    font: field.font
                }
            }
            Timer { id: searchTimer; interval: 400; onTriggered: radio.search(win.query) }
        }

        Item {
            anchors { top: title.bottom; topMargin: 16; left: parent.left; right: parent.right; bottom: parent.bottom; margins: 18 }
            Stations {
                anchors.fill: parent
                visible: win.page === "radio" || win.page === "favourites"
                stations: win.page === "favourites" ? radio.favourites
                        : win.query.trim().length > 1 ? radio.results : radio.popular
                loading: win.page === "radio" && (win.query.trim().length > 1 ? radio.loading === "search" : radio.loading === "popular")
                empty: win.page === "favourites" ? qsTr("No favourites yet. Click the heart next to a station to keep it here.")
                     : win.query.trim().length > 1 ? qsTr("No stations found for “%1”.").arg(win.query.trim())
                     : qsTr("No stations.")
            }
            LibraryPage { anchors.fill: parent; visible: win.page === "library" }
            ServerPage { anchors.fill: parent; visible: win.page.startsWith("server:") }
        }
    }

    // ---- what plays -------------------------------------------------------------------
    PlayerBar { id: bar; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 18; topMargin: 0 } }

    SpeakerMenu { id: speakerMenu; anchors.fill: parent }
    PasswordDialog { anchors.fill: parent }

    Rectangle {
        id: toast
        property alias text: toastText.text
        property bool bad: false
        anchors { horizontalCenter: parent.horizontalCenter; bottom: bar.top; bottomMargin: 24 }
        width: Math.min(toastText.implicitWidth + 36, parent.width - 80)
        height: toastText.implicitHeight + 20
        radius: 14
        color: bad ? "#8E1F3B" : theme.toast
        opacity: 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Text {
            id: toastText
            anchors.centerIn: parent
            width: Math.min(implicitWidth, win.width - 116)
            wrapMode: Text.WordWrap
            font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: "white"
        }
        // Long messages (how to allow AirPlay) stay longer; a click closes it
        Timer { id: toastTimer; interval: Math.max(6000, toast.text.length * 70); onTriggered: toast.opacity = 0 }
        MouseArea { anchors.fill: parent; onClicked: toast.opacity = 0 }
    }
}
