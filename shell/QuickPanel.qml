import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

// The quick panel: opens from the status pill at the top right. At the top the landscape with a
// greeting and how the computer is doing; then four switches, the volume, one line about the computer,
// and the notifications; at the bottom Settings, Lock and Turn off. What is behind those is a page of
// its own, one step deeper in the same panel (ShellState.quickPage): Quick….qml.
PanelWindow {
    id: root

    visible: ShellState.quickOpen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "lychee-quickpanel"
    // The keyboard comes along, except when a device that pairs opened the panel by itself
    WlrLayershell.keyboardFocus: Bluetooth.request ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    readonly property string page: ShellState.quickPage
    readonly property var pages: ({
        wifi: { title: "Wi-Fi", file: "QuickWifi.qml" },
        bluetooth: { title: "Bluetooth", file: "QuickBluetooth.qml" },
        sound: { title: I18n.tr("Sound"), file: "QuickSound.qml" },
        computer: { title: I18n.tr("This computer"), file: "QuickComputer.qml" },
        remote: { title: I18n.tr("Remote access"), file: "QuickRemote.qml", from: "computer" },
        power: { title: I18n.tr("Turn off"), file: "QuickPower.qml" }
    })

    // It stays above the Dock; where that leaves little room, everything is a bit lower
    readonly property int fromTop: 52
    readonly property int room: height - fromTop - ShellState.shelfHeight - 34
    readonly property real grow: Math.max(1, Theme.textScale)
    readonly property bool low: room < 620 * grow
    readonly property int gap: low ? 8 : 12
    readonly property int panelHeight: panel.height     // for tests

    property var cameFrom: []          // what had the keyboard before a page opened
    onVisibleChanged: {
        if (visible) {
            Notifs.markRead();
            Notifs.popups = [];
            panel.forceActiveFocus();
            if (Accessibility.screenReader) Speech.say(panel.greeting + ". " + panel.wellbeing);
        } else {
            ShellState.quickPage = "";
            cameFrom = [];
        }
    }
    onPageChanged: {
        panel.forceActiveFocus();      // Tab goes to the first thing on the page
        if (page && Accessibility.screenReader) Speech.say(pages[page].title);
    }

    function close() { ShellState.quickOpen = false; }
    // For tests: how many tiles do not lie in the panel
    function tilesOutside() { return tiles.children.filter(t => t.visible && (t.x < 0 || t.x + t.width > main.width)).length; }
    function open(name) {
        cameFrom = cameFrom.concat([panel.Window.activeFocusItem]);
        ShellState.quickPage = name;
    }
    function back() {
        const item = cameFrom.pop();
        ShellState.quickPage = pages[page].from ?? "";
        if (item && item.visible && item !== panel) item.forceActiveFocus();
    }

    MouseArea { anchors.fill: parent; onClicked: root.close() }

    Shadow { target: panel }
    Rectangle {
        id: panel
        anchors { top: parent.top; right: parent.right; topMargin: root.fromTop; rightMargin: 12 }
        width: Math.min(root.width - 24, Math.round(420 * root.grow))
        height: Math.min(1 + head.height + scroll.contentHeight + foot.height, root.room)
        radius: Theme.radiusPanel
        color: Qt.alpha(Theme.panel, 1)
        border.color: Theme.glassBorder

        MouseArea { anchors.fill: parent }   // clicks inside do not close the panel

        Keys.onEscapePressed: root.page ? root.back() : root.close()

        // ---------- The landscape, with a greeting or the name of the page ----------
        SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }
        property string firstName: ""
        readonly property string user: Quickshell.env("USER") || ""
        Process {      // the name of who is logged in; not "pi", which is nobody's name
            running: panel.user !== "" && panel.user !== "pi" && !Computer.stick
            command: ["getent", "passwd", panel.user]
            stdout: StdioCollector {
                onStreamFinished: {
                    const name = (text.split(":")[4] || "").split(",")[0].trim().split(" ")[0] || panel.user;
                    panel.firstName = name.charAt(0).toUpperCase() + name.slice(1);
                }
            }
        }
        readonly property string greeting: {
            const h = clock.date.getHours();
            const words = h >= 5 && h < 12 ? I18n.tr("Good morning") : h >= 12 && h < 18 ? I18n.tr("Good afternoon") : I18n.tr("Good evening");
            return firstName ? words + ", " + firstName : words;
        }
        readonly property string wellbeing: Health.level > 0 ? Health.summary : Computer.isPi ? I18n.tr("Everything works well") : SystemInfo.model

        ClippingRectangle {
            id: head
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
            height: Math.round((root.page ? 60 : root.low ? 72 : 112) * root.grow)
            color: "transparent"
            topLeftRadius: panel.radius - 1; topRightRadius: panel.radius - 1

            Landscape {      // the part with the sun or the moon, at the right
                visible: !Theme.contrast
                readonly property real part: head.width / 760
                width: 1440 * part; height: 900 * part
                x: head.width * 0.74 - 1040 * part
                y: (root.page || root.low ? 40 : 58) * root.grow - 330 * part
                colors: Theme.landscape
                night: Theme.isDark
                hills: false
                fade: Theme.normal
            }
            Rectangle {      // quiet behind the text, and into the panel at the bottom
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.alpha(Theme.panel, 0.6) }
                    GradientStop { position: 0.7; color: Qt.alpha(Theme.panel, 0) }
                }
            }
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: parent.height * 0.6
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.alpha(Theme.panel, 0) }
                    GradientStop { position: 1; color: panel.color }
                }
            }

            Column {
                visible: !root.page
                x: 22; y: Math.round((root.low ? 10 : 18) * root.grow)
                width: parent.width * 0.62
                spacing: 2
                Text {
                    width: parent.width; elide: Text.ElideRight
                    fontSizeMode: Text.HorizontalFit; minimumPixelSize: Theme.textBody
                    text: panel.greeting
                    color: Theme.ink
                    font { family: Theme.font; pixelSize: Theme.textTitle; weight: Font.Bold }
                }
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: panel.wellbeing
                    color: Theme.ink
                    font { family: Theme.font; pixelSize: Theme.textBody }
                }
            }

            Item {
                visible: root.page !== ""
                anchors.fill: parent
                Rectangle {
                    id: backButton
                    x: 14; anchors.verticalCenter: parent.verticalCenter
                    width: 36; height: 36; radius: height / 2
                    color: backMouse.containsMouse ? Theme.hover : Theme.card
                    border.width: Theme.contrast ? 1 : 0
                    border.color: Theme.line
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Button
                    Accessible.name: I18n.tr("Back")
                    Accessible.onPressAction: root.back()
                    Keys.onSpacePressed: root.back()
                    Keys.onReturnPressed: root.back()
                    FocusRing {}
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; path: Icons.chevron; size: 18; rotation: 180 }
                    MouseArea { id: backMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.back() }
                }
                Text {
                    anchors { left: backButton.right; leftMargin: 12; right: pageSwitch.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight
                    text: root.pages[root.page]?.title ?? ""
                    color: Theme.ink
                    font { family: Theme.font; pixelSize: Theme.textLarge; weight: Font.Bold }
                }
                Switch {
                    id: pageSwitch
                    visible: pageLoader.item?.canSwitch ?? false
                    anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                    name: root.pages[root.page]?.title ?? ""
                    on: pageLoader.item?.on ?? false
                    busy: pageLoader.item?.busy ?? false
                    onClicked: pageLoader.item.toggle()
                }
            }
        }

        // ---------- The middle: scrolls when there is no room ----------
        Flickable {
            id: scroll
            anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: foot.top; leftMargin: 14; rightMargin: 14 }
            contentHeight: (root.page ? pageLoader.height : main.implicitHeight) + 2 * margin
            readonly property int margin: 4      // for the line around what has the keyboard
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            Connections { target: root; function onPageChanged() { scroll.contentY = 0; } }
            // What you reach with the Tab key comes into view
            readonly property Item focused: panel.Window.activeFocusItem
            onFocusedChanged: {
                if (!focused || !contentItem.contains(focused.mapToItem(contentItem, 0, 0))) return;
                let p = focused; while (p && p !== contentItem) p = p.parent;
                if (!p) return;
                const y = focused.mapToItem(contentItem, 0, 0).y;
                if (y < contentY + 8) contentY = Math.max(0, y - 8);
                else if (y + focused.height > contentY + height - 8) contentY = Math.min(contentHeight - height, y + focused.height - height + 8);
            }

            Loader {
                id: pageLoader
                x: 4; y: scroll.margin
                width: parent.width - 8
                active: root.page !== ""
                source: root.page ? root.pages[root.page].file : ""
                onLoaded: arrive.restart()
                NumberAnimation { id: arrive; target: pageLoader; property: "opacity"; from: Theme.still ? 1 : 0; to: 1; duration: Theme.normal; easing.type: Easing.OutCubic }
                Connections {
                    target: pageLoader.item
                    ignoreUnknownSignals: true
                    function onOpen(page) { root.open(page); }
                    function onDone() { root.close(); }
                }
            }

            Column {
                id: main
                visible: !root.page
                x: 4; y: scroll.margin
                width: parent.width - 8
                spacing: root.gap

                Flow {      // two in a row; an odd last one fills its row
                    id: tiles
                    width: parent.width
                    spacing: root.gap
                    readonly property real half: Math.floor((width - spacing) / 2)
                    Tile {
                        width: parent.half; low: root.low
                        icon: Wifi.none ? (Wifi.wiredConnected ? Icons.cable : Icons.wifiOff)
                            : !Wifi.enabled ? Icons.wifiOff : Wifi.current ? Icons.wifi : Wifi.wiredConnected ? Icons.cable : Icons.wifiOff
                        title: Wifi.none ? I18n.tr("Network") : "Wi-Fi"
                        subtitle: Wifi.summary
                        on: Wifi.none ? Wifi.wiredConnected : Wifi.enabled
                        expandable: !Wifi.none
                        onExpand: root.open("wifi")
                    }
                    Tile {
                        visible: Bluetooth.available
                        width: parent.half; low: root.low
                        icon: Icons.bluetooth
                        title: "Bluetooth"
                        subtitle: Bluetooth.summary
                        on: Bluetooth.enabled
                        expandable: true
                        onExpand: root.open("bluetooth")
                    }
                    Tile {
                        width: parent.half; low: root.low
                        icon: Icons.moon
                        title: I18n.tr("Do not disturb")
                        subtitle: Notifs.doNotDisturb ? I18n.tr("On") : I18n.tr("Off")
                        on: Notifs.doNotDisturb
                        onToggled: Notifs.setDoNotDisturb(!Notifs.doNotDisturb)
                    }
                    Tile {   // light or dark; "automatic" (by the time of day) is chosen in Settings
                        width: Bluetooth.available ? parent.half : main.width; low: root.low
                        icon: Icons.contrast
                        title: I18n.tr("Dark mode")
                        subtitle: Theme.mode === "auto" ? I18n.tr("Automatic") : Theme.isDark ? I18n.tr("On") : I18n.tr("Off")
                        on: Theme.isDark
                        onToggled: Theme.setMode(Theme.isDark ? "light" : "dark")
                    }
                }

                // The volume; the round button shows where sound can go
                Row {
                    width: parent.width
                    spacing: root.gap
                    BigSlider {
                        width: parent.width - soundMore.width - parent.spacing
                        low: root.low
                        opacity: Audio.ready ? 1 : 0.5
                        icon: Audio.muted || !Audio.ready ? Icons.volumeOff : Icons.volume
                        iconButton: true
                        name: I18n.tr("Volume")
                        value: Audio.muted ? 0 : Audio.volume
                        label: Audio.muted ? I18n.tr("off") : Math.round(Audio.volume * 100) + "%"
                        onMoved: v => Audio.setVolume(v)
                        onIconClicked: Audio.toggleMute()
                    }
                    Rectangle {
                        id: soundMore
                        width: height; height: root.low ? 44 : 52; radius: height / 2
                        color: soundMouse.containsMouse ? Theme.hover : Theme.subtle
                        border.width: Theme.contrast ? 1 : 0
                        border.color: Theme.line
                        activeFocusOnTab: true
                        Accessible.role: Accessible.Button
                        Accessible.name: I18n.tr("Sound") + ", " + Audio.deviceName
                        Accessible.onPressAction: root.open("sound")
                        Keys.onSpacePressed: root.open("sound")
                        Keys.onReturnPressed: root.open("sound")
                        FocusRing {}
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; path: Icons.chevron; size: 18; color: Theme.inkMuted }
                        MouseArea { id: soundMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.open("sound") }
                    }
                }

                BigSlider {      // only for a screen with a backlight
                    visible: Brightness.available
                    width: parent.width
                    low: root.low
                    icon: Icons.sun
                    name: I18n.tr("Brightness")
                    value: Brightness.value
                    onMoved: v => Brightness.set(v)
                }

                // The computer in one line: what is wrong, or the battery, or that all is well
                PanelRow {
                    readonly property var problem: Health.problems[0] ?? null
                    readonly property bool battery: !problem && Battery.available
                    readonly property color tint: problem ? (problem.level === 2 ? Theme.danger : Theme.warn)
                        : battery ? (Battery.level === 2 ? Theme.danger : Battery.level === 1 ? Theme.warn : Theme.accentDark)
                        : Computer.isPi ? Theme.ok : Theme.inkMuted
                    width: parent.width
                    block: true; more: true; low: root.low
                    quiet: !problem ? Theme.subtle : problem.level === 2 ? Theme.dangerSoft : Theme.warnSoft
                    icon: battery ? "" : problem ? Icons.warning : Computer.isPi ? Icons.check : Icons.chip
                    iconColor: tint
                    BatteryIcon { visible: parent.parent.battery; color: parent.parent.tint; size: 20 }
                    title: problem ? problem.title : battery ? Battery.percent + "%" : Computer.isPi ? I18n.tr("This computer is fine") : I18n.tr("This computer")
                    detail: problem ? (root.low ? "" : problem.advice) : battery ? Battery.status : ""
                    wrapDetail: problem !== null && !root.low
                    onClicked: root.open("computer")
                }

                // ---------- Notifications ----------
                Item {
                    visible: Notifs.list.length > 0
                    width: parent.width
                    height: Math.max(clear.height, notesTitle.implicitHeight)
                    Text {
                        id: notesTitle
                        anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                        text: I18n.tr("Notifications")
                        color: Theme.ink
                        font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.Bold }
                    }
                    Btn {
                        id: clear
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        small: true; quiet: true
                        label: I18n.tr("Clear all")
                        onClicked: Notifs.clearAll()
                    }
                }
                Text {
                    visible: Notifs.list.length === 0
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    topPadding: root.low ? 2 : 6; bottomPadding: root.low ? 2 : 6
                    text: I18n.tr("No notifications")
                    color: Theme.inkMuted
                    font { family: Theme.font; pixelSize: Theme.textHint }
                }
                Repeater {
                    model: Notifs.list
                    NotificationCard {
                        required property var modelData
                        notification: modelData
                        width: main.width
                    }
                }
            }
        }
        // There is more above or below
        Repeater {
            model: 2
            Rectangle {
                required property int index
                visible: index ? scroll.contentY < scroll.contentHeight - scroll.height - 2 : scroll.contentY > 2
                x: 1; width: panel.width - 2; height: 18
                y: index ? foot.y - height : head.y + head.height
                gradient: Gradient {
                    GradientStop { position: 0; color: index ? Qt.alpha(Theme.panel, 0) : panel.color }
                    GradientStop { position: 1; color: index ? panel.color : Qt.alpha(Theme.panel, 0) }
                }
            }
        }

        // ---------- Settings, Lock, Turn off… ----------
        Item {
            id: foot
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: root.page ? 14 : buttons.height + (root.low ? 20 : 28)
            Row {
                id: buttons
                visible: !root.page
                x: 18; y: root.low ? 8 : 10
                spacing: 8
                readonly property var shown: [
                    { key: "settings", icon: Icons.sliders, label: I18n.tr("Settings") },
                    { key: "lock", icon: Icons.lock, label: I18n.tr("Lock") },
                    { key: "power", icon: Icons.power, label: I18n.tr("Turn off…") }
                ].filter(a => a.key !== "lock" || !Computer.stick)   // nobody knows the password of the installer's stick
                // Together as wide as the panel; a long word gets more of it
                readonly property real wanted: { let w = 0; for (const c of children) if (c.words) w += c.words; return w; }
                readonly property real spare: panel.width - 36 - spacing * (shown.length - 1) - wanted
                Repeater {
                    model: buttons.shown
                    Rectangle {
                        id: button
                        required property var modelData
                        readonly property real words: 18 + 7 + label.implicitWidth + 20
                        function press() {
                            if (modelData.key === "power") { root.open("power"); return; }
                            root.close();
                            if (modelData.key === "lock") ShellState.lockRequested();
                            else Apps.launch(DesktopEntries.byId("lychee-settings"));
                        }
                        width: words + buttons.spare / buttons.shown.length
                        height: Math.max(root.low ? Theme.heightControl : 48, label.implicitHeight + 16)
                        radius: height / 2
                        color: buttonMouse.containsMouse ? Theme.accentSoft : Theme.card
                        border.color: Theme.line
                        activeFocusOnTab: true
                        Accessible.role: Accessible.Button
                        Accessible.name: modelData.label
                        Accessible.onPressAction: press()
                        Keys.onSpacePressed: press()
                        Keys.onReturnPressed: press()
                        FocusRing {}
                        Row {
                            anchors.centerIn: parent
                            spacing: 7
                            Icon { path: button.modelData.icon; size: 18; color: Theme.accentDark }
                            Text {
                                id: label
                                anchors.verticalCenter: parent.verticalCenter
                                text: button.modelData.label
                                color: Theme.accentDark
                                font { family: Theme.font; pixelSize: Theme.textHint; weight: Font.DemiBold }
                            }
                        }
                        MouseArea { id: buttonMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: button.press() }
                    }
                }
            }
        }
    }
}
