import QtQuick
import Quickshell
import Quickshell.Wayland

// Compass: all apps on the landscape, over the whole screen. Type to find an app, a page of Settings,
// a file or an action, or to do a quick sum. Open it from the search button in the Dock, the logo, or Super.
// The searching itself is in Search.qml.
PanelWindow {
    id: root

    visible: ShellState.compassOpen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "lychee-compass"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.contrast ? Theme.window : Theme.landscape.sky2

    property string query: ""
    property int current: 0
    property string group: ""        // the chosen category ("" = all apps)
    property bool byKeys: false      // chosen with the arrow keys: a line shows what is chosen
    readonly property bool browsing: query.trim() === ""
    readonly property var allApps: Search.search("")
    // The groups that have apps, for the buttons under the search field
    readonly property var groupsShown: Search.groups.filter(g => allApps.some(r => Search.inGroup(r, g.key)))
    readonly property var apps: group === "" ? allApps : allApps.filter(r => Search.inGroup(r, group))
    readonly property var found: browsing ? [] : Search.search(query)
    readonly property var results: browsing ? apps : found
    readonly property var selected: results.length > 0 ? results[Math.min(current, results.length - 1)] : null

    property var more: null          // the app whose card is open: what it is, and the Dock
    property point moreAt: Qt.point(0, 0)

    // Sizes: a small or low screen gets smaller icons, large letters more room
    readonly property real grow: Math.max(1, Theme.textScale)
    readonly property bool low: height < 760
    readonly property int margin: low ? 24 : 40
    readonly property int iconSize: low ? 64 : 84
    readonly property int cellWidth: Math.round((low ? 154 : 176) * grow)
    readonly property int columns: Math.max(2, Math.min(6, Math.floor((width - 2 * margin) / cellWidth)))

    onVisibleChanged: {
        more = null;
        if (visible) {
            input.text = ShellState.compassQuery;   // text to start with, if any
            ShellState.compassQuery = "";
            current = 0;
            group = "";
            byKeys = false;
            grid.contentY = 0;
            input.forceActiveFocus();
            appear.restart();
            if (Accessibility.screenReader) sayLater.restart();
        } else {
            input.text = "";
        }
    }
    Connections {      // another search while it is open
        target: ShellState
        function onCompassQueryChanged() {
            if (!root.visible || ShellState.compassQuery === "") return;
            input.text = ShellState.compassQuery;
            ShellState.compassQuery = "";
        }
    }
    onQueryChanged: { current = 0; list.contentY = 0; if (visible) Search.look(query); }

    // The search field keeps the keyboard, so the screen reader is told what is chosen
    readonly property string selectedName: selected ? selected.name + ", " + selected.sub : ""
    onSelectedNameChanged: if (visible && Accessibility.screenReader && selected) sayLater.restart()
    Timer { id: sayLater; interval: 300; onTriggered: if (root.visible && root.selected) Speech.say(root.selectedName) }

    function close() { ShellState.compassOpen = false; }

    function openSettings() {
        close();
        Apps.launch(DesktopEntries.byId("lychee-settings"));
    }

    function run(item) {
        if (!item) return;
        close();
        item.run();
    }
    function verb(item) { return !item ? "" : item.kind === "calc" ? I18n.tr("Copy") : item.kind === "action" ? I18n.tr("Run") : I18n.tr("Open"); }

    function showMore(item, from) {      // from: the thing it belongs to
        if (!item || item.kind !== "app") return;
        const at = from ? from.mapToItem(content, from.width / 2, from.height / 2) : Qt.point(width / 2, height / 2);
        moreAt = Qt.point(at.x, at.y);
        more = item;
        moreOpen.forceActiveFocus();
    }
    function closeMore() { more = null; input.forceActiveFocus(); }

    function step(by, round) {
        const n = results.length;
        if (!n) return;
        const to = Math.min(current, n - 1) + by;
        byKeys = true;
        current = round ? (to + n) % n : to < 0 || to >= n ? current : to;
    }
    // One row down from an unfinished last but one row: the last app
    function stepRow(by) {
        const n = results.length, rows = Math.ceil(n / columns), row = Math.floor(current / columns);
        if (row + by < 0 || row + by >= rows) { byKeys = true; return; }
        current = Math.min(n - 1, current + by * columns);
        byKeys = true;
    }

    // Every key that no button takes, also when a button has the keyboard: typing always searches
    function key(event) {
        const k = event.key, arrows = [Qt.Key_Up, Qt.Key_Down, Qt.Key_Left, Qt.Key_Right, Qt.Key_PageUp, Qt.Key_PageDown];
        event.accepted = true;
        if (k === Qt.Key_Escape) { if (more) closeMore(); else close(); return; }
        if (more) { event.accepted = false; return; }
        if (k === Qt.Key_Menu || (k === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))) {
            showMore(selected, browsing ? grid.currentItem : list.currentItem);
        } else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            run(selected);
        } else if (arrows.includes(k) && (browsing || (k !== Qt.Key_Left && k !== Qt.Key_Right))) {
            input.forceActiveFocus();
            const page = k === Qt.Key_PageUp || k === Qt.Key_PageDown, back = k === Qt.Key_Up || k === Qt.Key_PageUp || k === Qt.Key_Left;
            if (!browsing) step(back ? -1 : 1, true);
            else if (k === Qt.Key_Left || k === Qt.Key_Right) step(back ? -1 : 1, false);
            else for (let i = page ? 3 : 1; i > 0; i--) stepRow(back ? -1 : 1);
        } else if (!input.activeFocus && event.text !== "" && event.text >= " " && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            input.forceActiveFocus();
            input.insert(input.length, event.text);
        } else {
            event.accepted = false;
        }
    }

    // For tests: what is chosen, everything that was found, and how many apps do not fit in the width
    function status() { return more ? "more " + more.name : selected ? selected.kind + " " + selected.name : ""; }
    function resultList() { return results.map(r => r.kind + " " + r.name + " (" + r.sub + ")").join("\n"); }
    function outside() { return grid.x < 0 || grid.x + grid.width > width || row.x < 0 || row.x + row.width > width ? 1 : 0; }

    // ---------- The landscape ----------

    Landscape {
        anchors.fill: parent
        visible: !Theme.contrast
        colors: Theme.landscape
        night: Theme.isDark
    }
    Rectangle {      // a veil, so it stays behind the apps
        anchors.fill: parent
        visible: !Theme.contrast
        color: Qt.alpha(Theme.mix(Theme.landscape.sky1, Theme.landscape.sky2, 0.5), 0.3)
    }

    // The round button with three dots on an app: what it is, and the Dock
    component MoreButton: Rectangle {
        id: dots
        property var item
        property Item from
        width: 30; height: 30; radius: height / 2
        color: dotsMouse.containsMouse ? Theme.accentSoft : Theme.card
        border.width: Theme.contrast ? 1 : 0
        border.color: Theme.line
        Accessible.role: Accessible.Button
        Accessible.name: I18n.tr("More about %1").arg(item ? item.name : "")
        Accessible.onPressAction: root.showMore(item, from)
        Icon { anchors.horizontalCenter: parent.horizontalCenter; path: Icons.more; size: 18; stroke: 3; color: Theme.accentDark }
        MouseArea { id: dotsMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.showMore(dots.item, dots.from) }
    }

    // The mouse on an app or a result: a click opens it, the right button or a long press shows more
    component ItemMouse: MouseArea {
        property var item
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => { if (mouse.button === Qt.RightButton) root.showMore(item, parent); else root.run(item); }
        onPressAndHold: root.showMore(item, parent)
    }

    Item {
        id: content
        width: parent.width; height: parent.height
        Keys.onPressed: event => root.key(event)

        ParallelAnimation {      // it comes up softly
            id: appear
            NumberAnimation { target: content; property: "opacity"; from: Theme.still ? 1 : 0; to: 1; duration: Theme.normal; easing.type: Easing.OutCubic }
            NumberAnimation { target: content; property: "y"; from: Theme.still ? 0 : 14; to: 0; duration: Theme.normal; easing.type: Easing.OutCubic }
        }

        MouseArea { anchors.fill: parent; onClicked: root.more ? root.closeMore() : root.close() }

        Item {
            id: main
            anchors.fill: parent
            enabled: root.more === null

            // ---------- The search field, and Settings ----------
            Item {
                id: row
                width: Math.min(parent.width - 2 * root.margin, 680 + settingsButton.width + 12)
                height: Math.max(root.low ? 48 : 56, input.implicitHeight + 16)
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.low ? 20 : Math.round(root.height * 0.07)

                Rectangle {
                    id: field
                    anchors { left: parent.left; right: settingsButton.left; rightMargin: 12; top: parent.top; bottom: parent.bottom }
                    radius: height / 2
                    color: Theme.card
                    border.color: Theme.isDark ? Theme.accentDark : Theme.accent
                    border.width: 2

                    Icon { x: 20; anchors.verticalCenter: parent.verticalCenter; path: Icons.search; color: Theme.accentDark; size: Math.round(22 * root.grow) }

                    TextInput {
                        id: input
                        anchors { left: parent.left; leftMargin: 34 + Math.round(22 * root.grow); right: esc.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        font { family: Theme.font; pixelSize: Theme.textLarge; weight: Font.Medium }
                        color: Theme.ink
                        selectionColor: Theme.accentSoft
                        selectedTextColor: Theme.ink
                        clip: true
                        activeFocusOnTab: true
                        Accessible.role: Accessible.EditableText
                        Accessible.name: "Compass"
                        onTextChanged: root.query = text
                        Keys.onPressed: event => root.key(event)

                        Text {
                            visible: input.text === ""
                            width: parent.width; elide: Text.ElideRight
                            text: I18n.tr("Search for an app, file or setting")
                            color: Theme.inkMuted
                            font: input.font
                        }
                    }

                    Rectangle {
                        id: esc
                        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                        width: escText.implicitWidth + 18; height: escText.implicitHeight + 8; radius: Theme.radiusSmall
                        color: Theme.subtle
                        Text { id: escText; anchors.centerIn: parent; text: "Esc"; color: Theme.inkMuted; font { family: Theme.font; pixelSize: Theme.textHint; weight: Font.DemiBold } }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.close() }
                    }
                }

                Rectangle {
                    id: settingsButton
                    anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                    width: settingsRow.implicitWidth + 40
                    radius: height / 2
                    color: settingsMouse.containsMouse ? Theme.accentSoft : Theme.card
                    border.width: Theme.contrast ? 1 : 0
                    border.color: Theme.line
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Button
                    Accessible.name: I18n.tr("Settings")
                    Accessible.onPressAction: root.openSettings()
                    Keys.onSpacePressed: root.openSettings()
                    Keys.onReturnPressed: root.openSettings()
                    Keys.onEnterPressed: root.openSettings()
                    FocusRing {}
                    Row {
                        id: settingsRow
                        anchors.centerIn: parent
                        spacing: 9
                        Icon { path: Icons.sliders; size: Math.round(20 * root.grow); color: Theme.accentDark }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: I18n.tr("Settings")
                            color: Theme.ink
                            font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.DemiBold }
                        }
                    }
                    MouseArea { id: settingsMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.openSettings() }
                }
            }

            // ---------- The categories: while nothing is typed; typing searches everything again ----------
            Flow {
                id: chips
                visible: root.browsing && root.groupsShown.length > 1
                // In the middle when they fit on one line
                readonly property real wanted: { let w = -spacing; for (const c of children) if (c.implicitWidth > 0) w += c.implicitWidth + spacing; return w; }
                width: Math.min(wanted, parent.width - 2 * root.margin)
                anchors { horizontalCenter: parent.horizontalCenter; top: row.bottom; topMargin: root.low ? 12 : 22 }
                height: visible ? implicitHeight : 0
                spacing: 8
                Repeater {
                    model: [{ key: "", label: I18n.tr("All") }].concat(root.groupsShown)
                    Btn {
                        required property var modelData
                        readonly property bool on: root.group === modelData.key
                        small: true
                        primary: on
                        quiet: !on
                        label: modelData.label
                        onClicked: { root.group = modelData.key; root.current = 0; root.byKeys = false; grid.contentY = 0; if (!activeFocus) input.forceActiveFocus(); }
                    }
                }
            }

            // ---------- The apps ----------
            GridView {
                id: grid
                visible: root.browsing
                anchors { horizontalCenter: parent.horizontalCenter; top: chips.bottom; topMargin: root.low ? 12 : 26; bottom: hint.top; bottomMargin: 10 }
                width: root.columns * cellWidth
                cellWidth: root.cellWidth
                // The icon and its name, and the space to the next row
                readonly property int gap: root.low ? 8 : 24
                cellHeight: root.iconSize + nameSize.height + 8 + gap + (root.low ? 20 : 24)
                clip: true
                model: root.apps
                currentIndex: Math.min(root.current, count - 1)
                highlightFollowsCurrentItem: false
                boundsBehavior: Flickable.StopAtBounds
                onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, GridView.Contain)
                FontMetrics { id: nameSize; font { family: Theme.font; pixelSize: Theme.textBody } }

                // Beside an app: back to the desktop
                MouseArea { parent: grid.contentItem; z: -1; width: grid.width; height: Math.max(grid.height, grid.contentHeight); onClicked: root.close() }

                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property bool isCurrent: index === grid.currentIndex
                    width: root.cellWidth
                    height: grid.cellHeight
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.name + ", " + modelData.sub
                    Accessible.selected: isCurrent
                    Accessible.onPressAction: root.run(modelData)

                    Rectangle {
                        id: block
                        anchors { fill: parent; margins: 4; bottomMargin: grid.gap }
                        radius: Theme.radiusCard
                        color: Qt.alpha(Theme.card, cell.isCurrent ? 0.6 : area.containsMouse ? 0.4 : 0)
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        border.width: cell.isCurrent && (root.byKeys || Theme.contrast) ? 2 : 0
                        border.color: Theme.accentDark
                    }
                    AppIcon {
                        id: icon
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: root.low ? 10 : 14
                        size: root.iconSize
                        desktopId: cell.modelData.desktopId
                        systemIcon: cell.modelData.icon
                        label: cell.modelData.name
                        glyph: cell.modelData.glyph
                    }
                    Rectangle {      // the name on glass, so it can be read on every landscape
                        anchors { horizontalCenter: parent.horizontalCenter; top: icon.bottom; topMargin: 6 }
                        width: Math.min(parent.width - 4, name.implicitWidth + 18)
                        height: name.implicitHeight + 6
                        radius: height / 2
                        color: Theme.glass
                        Text {
                            id: name
                            anchors { left: parent.left; right: parent.right; margins: 9; verticalCenter: parent.verticalCenter }
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: cell.modelData.name
                            color: Theme.labelInk
                            font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.Medium }
                        }
                    }
                    ItemMouse { id: area; anchors.fill: block; item: cell.modelData }
                    MoreButton {
                        anchors { right: block.right; top: block.top; margins: 4 }
                        visible: area.containsMouse || cellHover.hovered || (cell.isCurrent && root.byKeys)
                        item: cell.modelData
                        from: block
                    }
                    HoverHandler { id: cellHover }
                }
            }
            Rectangle {      // how far you are, when not every app fits
                visible: grid.visible && grid.contentHeight - grid.gap > grid.height + 1
                x: Math.min(parent.width - 10, grid.x + grid.width + 6)
                y: grid.y + grid.visibleArea.yPosition * grid.height
                width: 5; height: Math.max(30, grid.visibleArea.heightRatio * grid.height)
                radius: width / 2
                color: Qt.alpha(Theme.ink, 0.35)
            }

            // ---------- What was found ----------
            Shadow { target: card; spread: 24 }
            Rectangle {
                id: card
                visible: !root.browsing
                anchors { horizontalCenter: parent.horizontalCenter; top: row.bottom; topMargin: root.low ? 12 : 22 }
                width: row.width
                height: Math.min(list.count === 0 ? 120 : list.contentHeight + 20, hint.y - y - 16)
                radius: Theme.radiusPanel
                color: Qt.alpha(Theme.panel, 1)
                border.color: Theme.glassBorder

                MouseArea { anchors.fill: parent }   // clicks inside do not close Compass

                ListView {
                    id: list
                    anchors { fill: parent; margins: 10 }
                    clip: true
                    model: root.found
                    currentIndex: Math.min(root.current, count - 1)
                    highlightFollowsCurrentItem: false
                    boundsBehavior: Flickable.StopAtBounds
                    onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)

                    section.property: "section"
                    section.delegate: Text {
                        required property string section
                        width: ListView.view.width
                        topPadding: 10; bottomPadding: 6; leftPadding: 12
                        text: section
                        color: Theme.inkMuted
                        font { family: Theme.font; pixelSize: Theme.textSmall; weight: Font.DemiBold }
                    }

                    delegate: Rectangle {
                        id: result
                        required property var modelData
                        required property int index
                        readonly property bool isCurrent: index === list.currentIndex
                        readonly property bool isFolder: modelData.kind === "folder"
                        readonly property int iconSize: Math.round(36 * root.grow)
                        Accessible.role: Accessible.ListItem
                        Accessible.name: modelData.name + ", " + modelData.sub
                        Accessible.selected: isCurrent
                        Accessible.onPressAction: root.run(modelData)

                        width: ListView.view.width
                        height: Math.max(52, words.implicitHeight + 12)
                        radius: Theme.radiusControl
                        color: isCurrent ? Theme.accentSoft : resultArea.containsMouse ? Theme.hover : "transparent"
                        border.width: isCurrent && Theme.contrast ? 2 : 0
                        border.color: Theme.accentDark

                        AppIcon {
                            visible: !result.isFolder
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            size: result.iconSize
                            desktopId: result.modelData.desktopId
                            systemIcon: result.modelData.icon
                            label: result.modelData.name
                            glyph: result.modelData.glyph
                            tint: result.modelData.tint ?? ""
                        }
                        FileIcon {
                            visible: result.isFolder
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            size: result.iconSize
                            kind: "folder"
                        }
                        Column {
                            id: words
                            anchors { left: parent.left; leftMargin: result.iconSize + 26; right: end.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            Text {
                                width: parent.width; elide: result.modelData.kind === "file" ? Text.ElideMiddle : Text.ElideRight
                                text: result.modelData.name; color: Theme.ink
                                textFormat: Text.PlainText
                                font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.DemiBold }
                            }
                            Text {
                                width: parent.width; elide: Text.ElideRight
                                text: result.modelData.kind === "app" ? result.modelData.sub : result.modelData.desc || result.modelData.sub
                                textFormat: Text.PlainText
                                color: Theme.inkMuted
                                font { family: Theme.font; pixelSize: Theme.textHint }
                            }
                        }
                        ItemMouse { id: resultArea; item: result.modelData }
                        Row {
                            id: end
                            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            spacing: 12
                            Text {
                                visible: result.isCurrent
                                anchors.verticalCenter: parent.verticalCenter
                                text: "↵ " + root.verb(result.modelData)
                                color: Theme.accentDark
                                font { family: Theme.font; pixelSize: Theme.textHint; weight: Font.DemiBold }
                            }
                            MoreButton {
                                visible: result.modelData.kind === "app" && (result.isCurrent || resultArea.containsMouse || resultHover.hovered)
                                item: result.modelData
                                from: result
                            }
                        }
                        HoverHandler { id: resultHover }
                    }
                }
                Text {
                    visible: list.count === 0 && !Search.looking
                    anchors.centerIn: parent
                    width: parent.width - 40
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    textFormat: Text.PlainText
                    text: I18n.tr("Nothing found for “%1”.").arg(root.query.trim())
                    color: Theme.inkMuted
                    font { family: Theme.font; pixelSize: Theme.textBody }
                }
            }

            // ---------- How it works ----------
            Rectangle {
                id: hint
                readonly property string back: I18n.tr("Click beside an app, or press Esc, to go back")
                readonly property string also: I18n.tr("Also: sums (12*7) and actions (theme, screenshot)")
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: root.low ? 12 : 28 }
                width: hintText.width + 28
                height: hintText.implicitHeight + 10
                radius: height / 2
                color: Theme.glass
                TextMetrics { id: whole; text: hint.also + "  ·  " + hint.back; font: hintText.font }
                Text {
                    id: hintText
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, main.width - 2 * root.margin - 28)
                    elide: Text.ElideRight
                    text: whole.advanceWidth < main.width - 2 * root.margin - 28 ? whole.text : hint.back
                    color: Theme.labelInk
                    font { family: Theme.font; pixelSize: Theme.textHint; weight: Font.Medium }
                }
            }
        }

        // ---------- More about an app ----------
        Shadow { target: moreCard; spread: 24 }
        Rectangle {
            id: moreCard
            visible: root.more !== null
            width: Math.min(root.width - 40, Math.round(360 * root.grow))
            height: moreItems.implicitHeight + 40
            x: Math.max(20, Math.min(root.width - width - 20, root.moreAt.x - width / 2))
            y: Math.max(20, Math.min(root.height - height - 20, root.moreAt.y - height / 2))
            radius: Theme.radiusPanel
            color: Qt.alpha(Theme.panel, 1)
            border.color: Theme.glassBorder

            MouseArea { anchors.fill: parent }

            Column {
                id: moreItems
                x: 20; y: 20
                width: parent.width - 40
                spacing: 14

                Row {
                    width: parent.width
                    spacing: 14
                    AppIcon {
                        id: moreIcon
                        size: 52
                        desktopId: root.more ? root.more.desktopId : ""
                        systemIcon: root.more ? root.more.icon : ""
                        label: root.more ? root.more.name : ""
                    }
                    Column {
                        width: parent.width - moreIcon.width - 14
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            width: parent.width; wrapMode: Text.WordWrap
                            text: root.more ? root.more.name : ""
                            color: Theme.ink
                            font { family: Theme.font; pixelSize: Theme.textLarge; weight: Font.Bold }
                        }
                        Text {
                            width: parent.width; wrapMode: Text.WordWrap
                            text: root.more ? root.more.sub : ""
                            color: Theme.inkMuted
                            font { family: Theme.font; pixelSize: Theme.textHint }
                        }
                    }
                }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    visible: text !== ""
                    text: root.more ? root.more.desc : ""
                    color: Theme.ink
                    font { family: Theme.font; pixelSize: Theme.textBody }
                }

                // For makers: the command behind the app
                Rectangle {
                    visible: root.more !== null && root.more.command !== ""
                    width: parent.width
                    height: cmd.implicitHeight + 16
                    radius: Theme.radiusControl
                    color: Theme.subtle
                    Text {
                        id: cmd
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                        elide: Text.ElideRight
                        text: root.more ? "$ " + root.more.command.replace(/\s*%[fFuUick]/g, "") : ""
                        color: Theme.ink
                        font { family: "JetBrains Mono, DejaVu Sans Mono, monospace"; pixelSize: Theme.textHint }
                    }
                }

                Flow {
                    width: parent.width
                    spacing: 10
                    Btn {
                        id: moreOpen
                        label: I18n.tr("Open")
                        primary: true
                        onClicked: root.run(root.more)
                    }
                    Btn {      // keep it in the Dock, or take it out
                        readonly property bool docked: root.more !== null && Apps.isDocked(root.more.desktopId)
                        label: docked ? I18n.tr("Remove from the Dock") : I18n.tr("Keep in the Dock")
                        onClicked: docked ? Apps.undock(root.more.desktopId) : Apps.dock(root.more.desktopId)
                    }
                }
            }
        }
    }
}
