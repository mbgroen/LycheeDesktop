import QtQuick
import Quickshell
import Quickshell.Wayland

// Compass: type to find and start apps, do a quick sum, or run an action.
// Open it from the search field in the shelf, the Lychee Desktop logo, or Super.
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
    readonly property var results: search(query)
    readonly property var selected: results.length > 0 ? results[Math.min(current, results.length - 1)] : null

    onVisibleChanged: {
        if (visible) {
            input.text = "";
            current = 0;
            input.forceActiveFocus();
        }
    }

    function close() { ShellState.compassOpen = false; }

    function run(item) {
        if (!item) return;
        close();
        item.run();
    }

    // ---------- Searching ----------

    function score(q, text, base) {
        if (!text) return 0;
        const t = text.toLowerCase();
        if (t.startsWith(q)) return base;
        if (t.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return base * 0.8;
        if (t.includes(q)) return base * 0.6;
        return 0;
    }

    function appItems(q) {
        const out = [];
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay || e.id === "lychee-switch") continue;   // that one is for the Pi desktop
            const k = Apps.info(e.id);
            const name = k ? k.name : e.name;
            let s = 1;
            if (q) {
                s = Math.max(
                    score(q, name, 100),
                    score(q, e.name, 90),
                    score(q, k ? k.words : "", 70),
                    score(q, e.genericName, 60),
                    score(q, (e.keywords || []).join(" "), 50),
                    score(q, e.comment, 25));
                if (s === 0) continue;
            }
            out.push({
                kind: "app", section: I18n.tr("Apps"), score: s,
                name: name,
                sub: k && k.name !== e.name ? e.name : (e.genericName || I18n.tr("App")),
                desc: e.comment || e.genericName || "",
                command: e.execString,
                desktopId: e.id, icon: e.icon, glyph: "",
                run: () => e.execute()
            });
        }
        out.sort((a, b) => b.score - a.score || a.name.localeCompare(b.name));
        return out;
    }

    // Simple sums such as "12*7", "(3+4)/2" or "2^10": digits and + - * / ( ) , . ^ only.
    function calcItems(q) {
        if (!/^[0-9+\-*/().,\s^]+$/.test(q) || !/[0-9]/.test(q) || !/[+\-*/^]/.test(q.replace(/^\s*-/, ""))) return [];
        let value;
        try {
            const expr = q.replace(/,/g, ".").replace(/\^/g, "**");
            value = Function('"use strict"; return (' + expr + ");")();
        } catch (err) {
            return [];
        }
        if (typeof value !== "number" || !isFinite(value)) return [];
        const text = String(Math.round(value * 1e10) / 1e10).replace(".", Qt.locale().decimalPoint);
        return [{
            kind: "calc", section: I18n.tr("Calculate"), score: 1000,
            name: "= " + text, sub: q.trim(),
            desc: I18n.tr("Press Enter to copy the result."),
            command: "", desktopId: "", icon: "", glyph: Icons.calculator,
            run: () => { Quickshell.clipboardText = text; }
        }];
    }

    function actionItems(q) {
        const actions = Theme.names.map(n => ({
            name: I18n.tr("Theme %1").arg(n), words: Apps.words("theme colour color colours look") + " " + n,
            desc: I18n.tr("Change the colours of Lychee Desktop to %1.").arg(n), glyph: Icons.palette,
            run: () => { Theme.name = n; }
        }));
        actions.push({
            name: I18n.tr("Take a screenshot"), words: Apps.words("screenshot screen capture print"),
            desc: I18n.tr("Saves a screenshot in your pictures folder."), glyph: Icons.camera,
            run: () => Quickshell.execDetached(["sh", "-c",
                'sleep 0.4; d=$(xdg-user-dir PICTURES 2>/dev/null); [ -d "$d" ] || d="$HOME"; grim "$d/$0-$(date +%Y%m%d-%H%M%S).png"', I18n.tr("Screenshot")])
        });
        actions.push(
            { name: I18n.tr("Log out"), words: Apps.words("log out sign out logout session end"),
              desc: I18n.tr("Closes Lychee Desktop and goes back to the login screen."), glyph: Icons.logout,
              run: () => Quickshell.execDetached(["labwc", "--exit"]) },
            { name: I18n.tr("Restart"), words: Apps.words("restart reboot"),
              desc: I18n.tr("Restarts the Raspberry Pi."), glyph: Icons.restart,
              run: () => Quickshell.execDetached(["systemctl", "reboot"]) },
            { name: I18n.tr("Shut down"), words: Apps.words("shut down shutdown power off turn off"),
              desc: I18n.tr("Turns the Raspberry Pi off. Only unplug the power after that."), glyph: Icons.power,
              run: () => Quickshell.execDetached(["systemctl", "poweroff"]) },
            { name: I18n.tr("Switch to the Raspberry Pi desktop"), words: Apps.words("raspberry pi desktop back normal session switch"),
              desc: I18n.tr("Closes all apps and starts the normal Raspberry Pi desktop."), glyph: Icons.swap,
              run: () => Quickshell.execDetached(["lychee-switch", "pi"]) }
        );
        if (!q) return [];
        return actions
            .map(a => ({ a: a, s: Math.max(score(q, a.name, 65), score(q, a.words, 55)) }))
            .filter(x => x.s > 0)
            .map(x => ({
                kind: "action", section: I18n.tr("Actions"), score: x.s,
                name: x.a.name, sub: I18n.tr("Action"), desc: x.a.desc,
                command: "", desktopId: "", icon: "", glyph: x.a.glyph, run: x.a.run
            }));
    }

    function search(text) {
        const q = text.trim().toLowerCase();
        const calc = calcItems(text);
        const apps = appItems(q);
        const actions = actionItems(q);
        if (!q) return apps.map(a => Object.assign({}, a, { section: I18n.tr("All apps") }));

        // The best match gets its own section at the top.
        const all = calc.concat(apps, actions).sort((a, b) => b.score - a.score);
        if (all.length === 0) return [];
        const best = Object.assign({}, all[0], { section: I18n.tr("Best match") });
        const rest = all.slice(1);
        const order = [I18n.tr("Calculate"), I18n.tr("Apps"), I18n.tr("Actions")];
        rest.sort((a, b) => order.indexOf(a.section) - order.indexOf(b.section) || b.score - a.score);
        return [best].concat(rest);
    }

    // ---------- Looks ----------

    MouseArea { anchors.fill: parent; onClicked: root.close() }

    Rectangle {
        id: panel
        width: Math.min(780, parent.width - 40)
        height: Math.min(500, parent.height - 150)
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(60, (parent.height - height) / 2 - 40)
        radius: 22
        color: Qt.rgba(250 / 255, 250 / 255, 252 / 255, 0.97)
        border.color: Theme.glassBorder

        MouseArea { anchors.fill: parent }   // clicks inside do not close Compass

        // Search field
        Rectangle {
            id: field
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            height: 52
            radius: 14
            color: "white"
            border.color: Theme.accent
            border.width: 2

            Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; path: Icons.search; color: Theme.accent; size: 20 }

            TextInput {
                id: input
                anchors { left: parent.left; leftMargin: 48; right: esc.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                font { family: Theme.font; pixelSize: 18; weight: Font.Medium }
                color: Theme.ink
                selectionColor: Theme.accentSoft
                selectedTextColor: Theme.ink
                clip: true
                onTextChanged: { root.query = text; root.current = 0; }

                Text {
                    visible: input.text === ""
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
                color: "#EEF0F4"
                Text { anchors.centerIn: parent; text: "Esc"; color: Theme.inkMuted; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
            }
        }

        // Results
        ListView {
            id: list
            anchors { left: parent.left; top: field.bottom; bottom: footer.top; margins: 14; topMargin: 6 }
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
                font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold; letterSpacing: 0.8 }
            }

            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool isCurrent: index === list.currentIndex

                width: ListView.view.width
                height: 50
                radius: 12
                color: isCurrent ? Theme.accentSoft : (hover.containsMouse ? "#F1F2F6" : "transparent")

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
                        font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold }
                    }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: row.modelData.sub; color: Theme.inkMuted
                        font { family: Theme.font; pixelSize: 12 }
                    }
                }
                Text {
                    visible: row.isCurrent
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    text: "↵ " + (row.modelData.kind === "calc" ? I18n.tr("Copy") : row.modelData.kind === "action" ? I18n.tr("Run") : I18n.tr("Open"))
                    color: Theme.accentDark
                    font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold }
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
                font { family: Theme.font; pixelSize: 14 }
            }
        }

        Rectangle {   // divider
            anchors { left: list.right; leftMargin: 8; top: field.bottom; topMargin: 14; bottom: footer.top; bottomMargin: 14 }
            width: 1
            color: "#E6E8EE"
        }

        // Details of the selected item
        Item {
            id: details
            anchors { left: list.right; leftMargin: 24; right: parent.right; rightMargin: 22; top: field.bottom; topMargin: 26; bottom: footer.top }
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
                    font { family: Theme.font; pixelSize: 22; weight: Font.Bold }
                }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    visible: text !== ""
                    text: root.selected ? root.selected.desc : ""
                    color: Theme.inkMuted
                    lineHeight: 1.25
                    font { family: Theme.font; pixelSize: 14 }
                }

                // For makers: the command behind the app
                Rectangle {
                    visible: root.selected !== null && root.selected.command !== ""
                    width: parent.width
                    height: cmd.implicitHeight + 16
                    radius: 10
                    color: "#F1F2F6"
                    Text {
                        id: cmd
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                        elide: Text.ElideRight
                        text: root.selected ? "$ " + root.selected.command.replace(/\s*%[fFuUick]/g, "") : ""
                        color: Theme.ink
                        font { family: "JetBrains Mono, DejaVu Sans Mono, monospace"; pixelSize: 12 }
                    }
                }

                Rectangle {
                    width: openText.implicitWidth + 36
                    height: 38
                    radius: 12
                    color: openMouse.containsMouse ? Theme.accentDark : Theme.accent
                    Text {
                        id: openText
                        anchors.centerIn: parent
                        text: !root.selected ? "" : root.selected.kind === "calc" ? I18n.tr("Copy") : root.selected.kind === "action" ? I18n.tr("Run") : I18n.tr("Open")
                        color: "white"
                        font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold }
                    }
                    MouseArea {
                        id: openMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.run(root.selected)
                    }
                }
            }
        }

        // Key hints
        Rectangle {
            id: footer
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 40
            radius: 22
            color: "transparent"
            Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: 1; color: "#E6E8EE" }
            Row {
                anchors { left: parent.left; leftMargin: 22; verticalCenter: parent.verticalCenter }
                spacing: 18
                Repeater {
                    model: [["↑↓", I18n.tr("Choose")], ["↵", I18n.tr("Open")], ["Esc", I18n.tr("Close")]]
                    Row {
                        required property var modelData
                        spacing: 6
                        Text { text: modelData[0]; color: Theme.ink; font { family: Theme.font; pixelSize: 12; weight: Font.Bold } }
                        Text { text: modelData[1]; color: Theme.inkMuted; font { family: Theme.font; pixelSize: 12 } }
                    }
                }
            }
            Text {
                anchors { right: parent.right; rightMargin: 22; verticalCenter: parent.verticalCenter }
                text: I18n.tr("Also: sums (12*7) and actions (theme, screenshot)")
                color: Theme.inkMuted
                font { family: Theme.font; pixelSize: 12 }
            }
        }
    }
}
