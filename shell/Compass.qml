import QtQuick
import Quickshell
import Quickshell.Wayland

// Compass: type to find and start apps, do a quick sum, or run an action.
// Open it from the search field in the shelf, the Lychee Desktop logo, or Super.
// The searching itself is in Search.qml, shared with the search field in the shelf.
PanelWindow {
    id: root

    visible: ShellState.compassOpen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "lychee-compass"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Qt.rgba(28 / 255, 32 / 255, 51 / 255, 0.28)

    property string query: ""
    property int current: 0
    property string group: ""        // the chosen category chip ("" = all apps)
    readonly property bool browsing: query.trim() === ""
    readonly property var allResults: Search.search(query)
    // The groups that have apps, for the chips
    readonly property var groupsShown: Search.groups.filter(g => allResults.some(r => Search.inGroup(r, g.key)))
    readonly property var results: browsing && group !== "" ? allResults.filter(r => Search.inGroup(r, group)) : allResults
    readonly property var selected: results.length > 0 ? results[Math.min(current, results.length - 1)] : null

    onVisibleChanged: {
        if (visible) {
            input.text = ShellState.compassQuery;   // what was typed in the shelf, if anything
            ShellState.compassQuery = "";
            current = 0;
            group = "";
            input.forceActiveFocus();
            if (Accessibility.screenReader) sayLater.restart();
        }
    }

    // The search field keeps the keyboard, so the screen reader is told what is chosen
    onSelectedChanged: if (visible && Accessibility.screenReader && selected) sayLater.restart()
    Timer { id: sayLater; interval: 300; onTriggered: if (root.visible && root.selected) Speech.say(root.selected.name + ", " + root.selected.sub) }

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

    // ---------- Looks ----------

    MouseArea { anchors.fill: parent; onClicked: root.close() }

    Shadow { target: panel; spread: 24 }
    Rectangle {
        id: panel
        width: Math.min(780, parent.width - 40)
        height: Math.min(500, parent.height - 150)
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(60, (parent.height - height) / 2 - 40)
        radius: Theme.radiusPanel
        color: Theme.panel
        border.color: Theme.glassBorder

        MouseArea { anchors.fill: parent }   // clicks inside do not close Compass

        // Settings, always here: open Compass, click Settings
        Rectangle {
            id: settingsButton
            anchors { right: parent.right; top: parent.top; margins: 14 }
            width: settingsRow.implicitWidth + 32
            height: 52
            radius: Theme.radiusCard
            color: settingsMouse.containsMouse ? Theme.accentSoft : Theme.card
            border.color: Theme.line
            Accessible.role: Accessible.Button
            Accessible.name: I18n.tr("Settings")
            Accessible.onPressAction: root.openSettings()
            Row {
                id: settingsRow
                anchors.centerIn: parent
                spacing: 8
                Icon { anchors.verticalCenter: parent.verticalCenter; path: Icons.sliders; size: 18; color: Theme.accentDark }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: I18n.tr("Settings")
                    color: Theme.ink
                    font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.DemiBold }
                }
            }
            MouseArea {
                id: settingsMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.openSettings()
            }
        }

        // Search field
        Rectangle {
            id: field
            anchors { left: parent.left; right: settingsButton.left; top: parent.top; margins: 14; rightMargin: 10 }
            height: 52
            radius: Theme.radiusCard
            color: Theme.card
            border.color: Theme.accent
            border.width: 2

            Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; path: Icons.search; color: Theme.accent; size: 20 }

            TextInput {
                id: input
                anchors { left: parent.left; leftMargin: 48; right: esc.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                font { family: Theme.font; pixelSize: Theme.textTitle; weight: Font.Medium }
                color: Theme.ink
                selectionColor: Theme.accentSoft
                selectedTextColor: Theme.ink
                clip: true
                Accessible.role: Accessible.EditableText
                Accessible.name: "Compass"
                onTextChanged: { root.query = text; root.current = 0; }

                Text {
                    visible: input.text === ""
                    width: parent.width; elide: Text.ElideRight
                    text: I18n.tr("Search for an app, work out a sum or choose an action…")
                    color: Theme.inkMuted
                    font: input.font
                }

                Keys.onPressed: event => {
                    const n = root.results.length;
                    if (event.key === Qt.Key_Escape) { root.close(); event.accepted = true; }
                    else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) { if (n) root.current = (root.current + 1) % n; event.accepted = true; }
                    else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) { if (n) root.current = (root.current - 1 + n) % n; event.accepted = true; }
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { root.run(root.selected); event.accepted = true; }
                }
            }

            Rectangle {
                id: esc
                anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                width: 38; height: 24; radius: 7
                color: Theme.subtle
                Text { anchors.centerIn: parent; text: "Esc"; color: Theme.inkMuted; font { family: Theme.font; pixelSize: Theme.textHint; weight: Font.DemiBold } }
            }
        }

        // Category chips: shown while nothing is typed; typing searches all apps again
        Flow {
            id: chips
            visible: root.browsing && root.groupsShown.length > 1
            anchors { left: parent.left; right: parent.right; top: field.bottom; leftMargin: 14; rightMargin: 14; topMargin: 10 }
            height: visible ? implicitHeight : 0
            spacing: 6
            Repeater {
                model: [{ key: "", label: I18n.tr("All") }].concat(root.groupsShown)
                Rectangle {
                    id: chip
                    required property var modelData
                    readonly property bool chosen: root.group === modelData.key
                    width: chipText.implicitWidth + 24
                    height: Math.max(28, chipText.implicitHeight + 8)
                    radius: height / 2
                    color: chosen ? Theme.accent : (chipMouse.containsMouse ? Theme.hover : Theme.subtle)
                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        text: chip.modelData.label
                        color: chip.chosen ? "white" : Theme.inkMuted
                        font { family: Theme.font; pixelSize: Theme.textHint; weight: Font.DemiBold }
                    }
                    MouseArea {
                        id: chipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { root.group = chip.modelData.key; root.current = 0; input.forceActiveFocus(); }
                    }
                }
            }
        }

        // Results
        ListView {
            id: list
            anchors { left: parent.left; top: chips.visible ? chips.bottom : field.bottom; bottom: footer.top; margins: 14; topMargin: 6 }
            width: 420
            clip: true
            model: root.results
            currentIndex: Math.min(root.current, count - 1)
            highlightMoveDuration: 0
            boundsBehavior: Flickable.StopAtBounds
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

            section.property: "section"
            section.delegate: Text {
                required property string section
                width: ListView.view.width
                height: 32
                verticalAlignment: Text.AlignBottom
                bottomPadding: 6
                leftPadding: 12
                text: section.toUpperCase()
                color: Theme.inkMuted
                font { family: Theme.font; pixelSize: Theme.textSmall; weight: Font.DemiBold; letterSpacing: 0.8 }
            }

            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool isCurrent: index === list.currentIndex
                Accessible.role: Accessible.ListItem
                Accessible.name: modelData.name + ", " + modelData.sub
                Accessible.selected: isCurrent
                Accessible.onPressAction: root.run(modelData)

                width: ListView.view.width
                height: Math.max(50, Math.round(44 * Theme.textScale))
                radius: Theme.radiusControl
                color: isCurrent ? Theme.accentSoft : (hover.containsMouse ? Theme.subtle : "transparent")

                AppIcon {
                    x: 10; anchors.verticalCenter: parent.verticalCenter
                    size: 32
                    desktopId: row.modelData.desktopId
                    systemIcon: row.modelData.icon
                    label: row.modelData.name
                    glyph: row.modelData.glyph
                }
                Column {
                    x: 54; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - 80
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: row.modelData.name; color: Theme.ink
                        font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.DemiBold }
                    }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: row.modelData.sub; color: Theme.inkMuted
                        font { family: Theme.font; pixelSize: Theme.textHint }
                    }
                }
                Text {
                    visible: row.isCurrent
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    text: "↵ " + (row.modelData.kind === "calc" ? I18n.tr("Copy") : row.modelData.kind === "action" ? I18n.tr("Run") : I18n.tr("Open"))
                    color: Theme.accentDark
                    font { family: Theme.font; pixelSize: Theme.textHint; weight: Font.DemiBold }
                }
                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.current = row.index
                    onDoubleClicked: root.run(row.modelData)
                }
            }

            Text {
                visible: list.count === 0
                anchors.centerIn: parent
                width: parent.width - 40
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: I18n.tr("Nothing found for “%1”.").arg(root.query.trim())
                color: Theme.inkMuted
                font { family: Theme.font; pixelSize: Theme.textBody }
            }
        }

        Rectangle {   // divider
            anchors { left: list.right; leftMargin: 8; top: chips.visible ? chips.bottom : field.bottom; topMargin: 14; bottom: footer.top; bottomMargin: 14 }
            width: 1
            color: Theme.line
        }

        // Details of the selected item
        Item {
            id: details
            anchors { left: list.right; leftMargin: 24; right: parent.right; rightMargin: 22; top: chips.visible ? chips.bottom : field.bottom; topMargin: 26; bottom: footer.top }
            visible: root.selected !== null

            Column {
                width: parent.width
                spacing: 12

                AppIcon {
                    size: 64
                    desktopId: root.selected ? root.selected.desktopId : ""
                    systemIcon: root.selected ? root.selected.icon : ""
                    label: root.selected ? root.selected.name : ""
                    glyph: root.selected ? root.selected.glyph : ""
                }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: root.selected ? root.selected.name : ""
                    color: Theme.ink
                    font { family: Theme.font; pixelSize: Theme.textTitle; weight: Font.Bold }
                }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    visible: text !== ""
                    text: root.selected ? root.selected.desc : ""
                    color: Theme.inkMuted
                    lineHeight: 1.25
                    font { family: Theme.font; pixelSize: Theme.textBody }
                }

                // For makers: the command behind the app
                Rectangle {
                    visible: root.selected !== null && root.selected.command !== ""
                    width: parent.width
                    height: cmd.implicitHeight + 16
                    radius: Theme.radiusControl
                    color: Theme.subtle
                    Text {
                        id: cmd
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                        elide: Text.ElideRight
                        text: root.selected ? "$ " + root.selected.command.replace(/\s*%[fFuUick]/g, "") : ""
                        color: Theme.ink
                        font { family: "JetBrains Mono, DejaVu Sans Mono, monospace"; pixelSize: Theme.textHint }
                    }
                }

                Row {
                    spacing: 10
                    Rectangle {
                        width: openText.implicitWidth + 36
                        height: 38
                        radius: Theme.radiusControl
                        color: openMouse.containsMouse ? Theme.accentDeep : Theme.accent
                        Text {
                            id: openText
                            anchors.centerIn: parent
                            text: !root.selected ? "" : root.selected.kind === "calc" ? I18n.tr("Copy") : root.selected.kind === "action" ? I18n.tr("Run") : I18n.tr("Open")
                            color: "white"
                            font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.DemiBold }
                        }
                        MouseArea {
                            id: openMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.run(root.selected)
                        }
                    }
                    // Apps: keep it in the Dock, or take it out
                    Rectangle {
                        readonly property bool isApp: root.selected !== null && root.selected.kind === "app"
                        readonly property bool docked: isApp && Apps.isDocked(root.selected.desktopId)
                        visible: isApp
                        width: dockText.implicitWidth + 32
                        height: 38
                        radius: Theme.radiusControl
                        color: dockMouse.containsMouse ? Theme.accentSoft : "transparent"
                        border.color: Theme.line
                        Text {
                            id: dockText
                            anchors.centerIn: parent
                            text: parent.docked ? I18n.tr("Remove from the Dock") : I18n.tr("Keep in the Dock")
                            color: Theme.accentDark
                            font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.DemiBold }
                        }
                        MouseArea {
                            id: dockMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: parent.docked ? Apps.undock(root.selected.desktopId) : Apps.dock(root.selected.desktopId)
                        }
                    }
                }
            }
        }

        // Key hints
        Rectangle {
            id: footer
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 40
            radius: Theme.radiusPanel
            color: "transparent"
            Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: 1; color: Theme.line }
            Row {
                id: keyHints
                anchors { left: parent.left; leftMargin: 22; verticalCenter: parent.verticalCenter }
                spacing: 18
                Repeater {
                    model: [["↑↓", I18n.tr("Choose")], ["↵", I18n.tr("Open")], ["Esc", I18n.tr("Close")]]
                    Row {
                        required property var modelData
                        spacing: 6
                        Text { text: modelData[0]; color: Theme.ink; font { family: Theme.font; pixelSize: Theme.textHint; weight: Font.Bold } }
                        Text { text: modelData[1]; color: Theme.inkMuted; font { family: Theme.font; pixelSize: Theme.textHint } }
                    }
                }
            }
            Text {
                visible: implicitWidth + keyHints.width + 60 < parent.width      // not over the keys, with large letters
                anchors { right: parent.right; rightMargin: 22; verticalCenter: parent.verticalCenter }
                text: I18n.tr("Also: sums (12*7) and actions (theme, screenshot)")
                color: Theme.inkMuted
                font { family: Theme.font; pixelSize: Theme.textHint }
            }
        }
    }
}
