import QtQuick
import Quickshell.Widgets
import Quickshell
import Quickshell.Wayland

// The calendar: opens from the date and time in the middle of the top bar.
// The time large on the landscape, a month with week numbers, and date and time settings.
// With the keyboard: the arrows go through the days, PageUp and PageDown through the months.
PanelWindow {
    id: root

    visible: ShellState.calendarOpen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "lychee-calendar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    SystemClock { id: clock; precision: SystemClock.Seconds }
    readonly property var locale: Qt.locale()

    // The month on screen
    property int viewYear: clock.date.getFullYear()
    property int viewMonth: clock.date.getMonth()
    readonly property bool showingToday: viewYear === clock.date.getFullYear() && viewMonth === clock.date.getMonth()
    // The day the keyboard is on
    property date cursor: new Date()
    function goDay(date) {
        cursor = date; viewYear = date.getFullYear(); viewMonth = date.getMonth();
        sayDay();
    }
    function sayDay() { if (Accessibility.screenReader) Speech.say(locale.toString(cursor, "dddd d MMMM yyyy")); }
    function addDays(n) { const d = new Date(cursor); d.setDate(d.getDate() + n); goDay(d); }
    function addMonths(n) {
        const d = new Date(cursor.getFullYear(), cursor.getMonth() + n + 1, 0);      // the last day of that month
        d.setDate(Math.min(cursor.getDate(), d.getDate()));
        goDay(d);
    }
    // A small screen: everything a little closer, so nothing falls off
    readonly property bool low: height < 700
    function showToday() { cursor = clock.date; viewYear = clock.date.getFullYear(); viewMonth = clock.date.getMonth(); }
    function step(n) {
        const d = new Date(viewYear, viewMonth + n, 1);
        viewYear = d.getFullYear(); viewMonth = d.getMonth();
        cursor = new Date(viewYear, viewMonth, Math.min(cursor.getDate(), new Date(viewYear, viewMonth + 1, 0).getDate()));
    }

    // A calendar app, if one is installed: GNOME Calendar (it can open on a day), or another
    readonly property var calendarApp: DesktopEntries.byId("org.gnome.Calendar")
        ?? DesktopEntries.applications.values.find(e => (e.categories ?? []).includes("Calendar")) ?? null

    // Open the calendar app on this day (only GNOME Calendar knows how; others just open)
    function openDay(date) {
        if (!calendarApp) return;
        if (calendarApp.id === "org.gnome.Calendar") {
            const pad = n => (n < 10 ? "0" : "") + n;
            // It reads the date the way the language of the Pi writes it (strftime %x)
            const iso = date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate());
            Quickshell.execDetached(["sh", "-c", 'exec gnome-calendar --date "$(date -d "$0" +%x)"', iso]);
        } else {
            calendarApp.execute();
        }
        close();
    }

    onVisibleChanged: {
        if (visible) { showToday(); TimeSettings.refresh(); focusDays.restart(); }
        else { ShellState.calendarZonesOpen = false; zoneSearch.text = ""; }
    }

    function close() { ShellState.calendarOpen = false; }
    Timer { id: focusDays; interval: 0; onTriggered: if (!ShellState.calendarZonesOpen) days.forceActiveFocus(Qt.TabFocusReason) }

    MouseArea { anchors.fill: parent; onClicked: root.close() }

    Shadow { target: panel }
    Rectangle {
        id: panel
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 52 }
        width: Math.round(344 * Math.max(1, Theme.textScale))
        height: Math.min(col.implicitHeight + (root.low ? 24 : 32), root.height - 52 - 12)
        radius: Theme.radiusPanel
        color: Theme.panel
        border.color: Theme.glassBorder
        clip: true

        MouseArea { anchors.fill: parent }   // clicks inside do not close the panel
        Keys.onEscapePressed: root.close()

        // What the keyboard is on stays in sight
        readonly property Item focused: Window.activeFocusItem
        onFocusedChanged: {
            let inside = focused;
            while (inside && inside !== col) inside = inside.parent;
            if (!inside) return;
            if (focused === days) { flick.contentY = 0; return; }    // near the top: nothing to move
            const y = focused.mapToItem(col, 0, 0).y;
            if (y < flick.contentY) flick.contentY = y;
            else if (y + focused.height > flick.contentY + flick.height) flick.contentY = y + focused.height - flick.height;
        }

        Flickable {
            id: flick
            anchors { fill: parent; margins: root.low ? 12 : 16 }
            contentHeight: col.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: col
                width: parent.width
                spacing: root.low ? 8 : 12

                // ---------- Now ----------
                Item {
                    id: now
                    width: parent.width
                    height: Math.max(root.low ? 68 : 84, nowText.implicitHeight + 16)

                    ClippingRectangle {
                        anchors.fill: parent
                        visible: !Theme.contrast
                        radius: Theme.radiusCard
                        color: "transparent"
                        Landscape {     // drawn wider than high; from the sun down to the hills
                            width: parent.width
                            height: width * 0.625
                            y: -220 * width / 1440
                            colors: Theme.landscape
                            night: Theme.isDark
                            detailed: false
                        }
                        Rectangle {     // quiet behind the text
                            anchors.fill: parent
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: Qt.alpha(Theme.panel, 0.65) }
                                GradientStop { position: 0.8; color: Qt.alpha(Theme.panel, 0.15) }
                            }
                        }
                    }
                    Column {
                        id: nowText
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Row {
                            spacing: 2
                            Text {
                                text: Formats.hourMinute(clock.date)
                                color: Theme.ink
                                font { family: Theme.font; pixelSize: Theme.textDisplay; weight: Font.DemiBold }
                            }
                            Text {
                                text: Qt.formatTime(clock.date, ":ss")
                                color: Theme.accent
                                font { family: Theme.font; pixelSize: Theme.textLarge; weight: Font.DemiBold }
                                anchors.baseline: parent.children[0].baseline
                            }
                            Text {
                                visible: Formats.hour12
                                leftPadding: 4
                                text: Formats.ampm(clock.date)
                                color: Theme.inkMuted
                                font { family: Theme.font; pixelSize: Theme.textLarge; weight: Font.DemiBold }
                                anchors.baseline: parent.children[0].baseline
                            }
                        }
                        Text {
                            text: root.locale.toString(clock.date, "dddd d MMMM yyyy")
                            color: Theme.inkMuted
                            font { family: Theme.font; pixelSize: Theme.textBody }
                        }
                    }
                    Rectangle {   // week number, as a little badge
                        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        width: weekLabel.implicitWidth + 20; height: 28; radius: Theme.radiusCard
                        color: Theme.accentSoft
                        Text {
                            id: weekLabel
                            anchors.centerIn: parent
                            text: I18n.tr("Week %1").arg(TimeSettings.weekNumber(clock.date))
                            color: Theme.accentDark
                            font { family: Theme.font; pixelSize: Theme.textHint; weight: Font.DemiBold }
                        }
                    }
                }

                // ---------- Month ---------- (folded away while choosing a time zone)
                Rectangle {
                    visible: !ShellState.calendarZonesOpen
                    width: parent.width
                    height: monthCol.implicitHeight + (root.low ? 16 : 24)
                    radius: Theme.radiusCard
                    color: Theme.card

                    Column {
                        id: monthCol
                        x: 12; y: root.low ? 8 : 12
                        width: parent.width - 24
                        spacing: root.low ? 2 : 6

                        // Month name and arrows
                        Item {
                            width: parent.width
                            height: Math.max(Theme.heightCompact, month.implicitHeight)
                            Text {
                                id: month
                                x: 4
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.locale.standaloneMonthName(root.viewMonth, Locale.LongFormat) + " " + root.viewYear
                                color: Theme.ink
                                font { family: Theme.font; pixelSize: Theme.textLarge; weight: Font.DemiBold }
                            }
                            Row {
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                spacing: 4
                                Btn {   // back to this month
                                    visible: !root.showingToday
                                    small: true
                                    anchors.verticalCenter: parent.verticalCenter
                                    label: I18n.tr("Today")
                                    onClicked: { root.showToday(); days.forceActiveFocus(Qt.TabFocusReason); }
                                }
                                Repeater {
                                    model: [-1, 1]
                                    Rectangle {
                                        required property int modelData
                                        width: Theme.heightCompact; height: width; radius: Theme.radiusCard
                                        color: arrowMouse.containsMouse ? Theme.accentSoft : "transparent"
                                        activeFocusOnTab: true
                                        Accessible.role: Accessible.Button
                                        Accessible.name: modelData < 0 ? I18n.tr("Previous month") : I18n.tr("Next month")
                                        Accessible.onPressAction: root.step(modelData)
                                        Keys.onSpacePressed: root.step(modelData)
                                        Keys.onReturnPressed: root.step(modelData)
                                        Keys.onEnterPressed: root.step(modelData)
                                        FocusRing {}
                                        Icon {
                                            anchors.centerIn: parent
                                            path: Icons.chevron; size: 16
                                            color: arrowMouse.containsMouse ? Theme.accentDark : Theme.ink
                                            rotation: modelData < 0 ? 180 : 0
                                        }
                                        MouseArea { id: arrowMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.step(modelData) }
                                    }
                                }
                            }
                        }

                        // Day names
                        Row {
                            readonly property real cell: (parent.width - 28) / 7
                            Text {
                                width: 28
                                text: I18n.tr("wk")
                                horizontalAlignment: Text.AlignHCenter
                                color: Theme.faint
                                font { family: Theme.font; pixelSize: Theme.textSmall; weight: Font.DemiBold }
                            }
                            Repeater {
                                model: [0, 1, 2, 3, 4, 5, 6].map(i => (Formats.firstDay + i) % 7)
                                Text {
                                    required property int modelData      // 0 = Sunday
                                    width: parent.cell
                                    text: root.locale.dayName(modelData, Locale.ShortFormat)
                                    horizontalAlignment: Text.AlignHCenter
                                    color: modelData === 0 || modelData === 6 ? Theme.accentDark : Theme.inkMuted
                                    font { family: Theme.font; pixelSize: Theme.textSmall; weight: Font.DemiBold }
                                }
                            }
                        }

                        // The weeks: one stop for the Tab key, the arrows go through the days
                        Column {
                            id: days
                            width: parent.width
                            spacing: monthCol.spacing
                            readonly property int cellHeight: Math.max(root.low ? 27 : 34, Theme.textBody + 8)
                            activeFocusOnTab: true
                            onActiveFocusChanged: if (activeFocus) root.sayDay()
                            Accessible.role: Accessible.Table
                            Accessible.name: root.locale.toString(root.cursor, "dddd d MMMM yyyy")
                            Accessible.onPressAction: root.openDay(root.cursor)
                            Keys.onLeftPressed: root.addDays(-1)
                            Keys.onRightPressed: root.addDays(1)
                            Keys.onUpPressed: root.addDays(-7)
                            Keys.onDownPressed: root.addDays(7)
                            Keys.onSpacePressed: root.openDay(root.cursor)
                            Keys.onReturnPressed: root.openDay(root.cursor)
                            Keys.onEnterPressed: root.openDay(root.cursor)
                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_PageUp) root.addMonths(-1);
                                else if (event.key === Qt.Key_PageDown) root.addMonths(1);
                                else if (event.key === Qt.Key_Home) root.goDay(clock.date);
                                else return;
                                event.accepted = true;
                            }
                        Repeater {
                            model: TimeSettings.monthGrid(root.viewYear, root.viewMonth, Formats.firstDay)
                            Row {
                                id: weekRow
                                required property var modelData
                                readonly property real cell: (monthCol.width - 28) / 7
                                Text {
                                    width: 28; height: days.cellHeight
                                    text: weekRow.modelData.week
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    color: Theme.faint
                                    font { family: Theme.font; pixelSize: Theme.textTiny; weight: Font.Medium }
                                }
                                Repeater {
                                    model: weekRow.modelData.days
                                    Item {
                                        id: day
                                        required property var modelData
                                        width: weekRow.cell; height: days.cellHeight
                                        readonly property bool inMonth: modelData.getMonth() === root.viewMonth
                                        readonly property bool isToday: modelData.toDateString() === clock.date.toDateString()
                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: Math.min(30, parent.height); height: width; radius: Theme.radiusCard
                                            border.width: days.activeFocus && day.modelData.toDateString() === root.cursor.toDateString() ? 2 : 0
                                            border.color: Theme.accentDark
                                            color: day.isToday ? Theme.accent : dayMouse.containsMouse && day.inMonth ? Theme.accentSoft : "transparent"
                                        }
                                        Text {
                                            anchors.centerIn: parent
                                            text: day.modelData.getDate()
                                            opacity: day.inMonth ? 1 : 0.3
                                            color: day.isToday ? "white" : day.modelData.getDay() % 6 === 0 ? Theme.accentDark : Theme.ink
                                            font { family: Theme.font; pixelSize: Theme.textBody; weight: day.isToday ? Font.Bold : Font.Normal }
                                        }
                                        MouseArea {
                                            id: dayMouse; anchors.fill: parent; hoverEnabled: true
                                            cursorShape: root.calendarApp ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: { root.cursor = day.modelData; root.openDay(day.modelData) }
                                        }
                                    }
                                }
                            }
                        }
                        }
                    }
                }

                // ---------- Date and time settings ----------
                Rectangle {
                    width: parent.width
                    height: setCol.implicitHeight + 16
                    radius: Theme.radiusCard
                    color: Theme.card

                    Column {
                        id: setCol
                        x: 14; y: 8
                        width: parent.width - 28

                        // Automatic time
                        Item {
                            width: parent.width
                            height: Math.max(root.low ? 44 : 50, autoText.implicitHeight + 6)
                            Icon { id: clockIcon; path: Icons.clock; size: 18; color: Theme.accentDark; anchors.verticalCenter: parent.verticalCenter }
                            Column {
                                id: autoText
                                anchors { left: clockIcon.right; leftMargin: 10; right: autoSwitch.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                Text {
                                    width: parent.width; wrapMode: Text.WordWrap
                                    text: I18n.tr("Set the time automatically")
                                    color: Theme.ink
                                    font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.DemiBold }
                                }
                                Text {
                                    text: !TimeSettings.automatic ? I18n.tr("You set the time yourself")
                                        : TimeSettings.synced ? I18n.tr("From the internet · correct") : I18n.tr("From the internet · not synchronised yet")
                                    width: parent.width; wrapMode: Text.WordWrap
                                    color: Theme.inkMuted
                                    font { family: Theme.font; pixelSize: Theme.textSmall }
                                }
                            }
                            Switch {
                                id: autoSwitch
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                name: I18n.tr("Set the time automatically")
                                on: TimeSettings.automatic
                                busy: TimeSettings.busy
                                onClicked: TimeSettings.setAutomatic(!TimeSettings.automatic)
                            }
                        }

                        // Set by hand (only when not automatic)
                        Item {
                            id: manual
                            visible: !TimeSettings.automatic
                            width: parent.width
                            height: visible ? 52 : 0
                            property string error: ""
                            onVisibleChanged: if (visible) {
                                dateField.text = Qt.formatDate(clock.date, "dd-MM-yyyy");
                                timeField.text = Formats.time(clock.date);
                                error = "";
                            }
                            function apply() {
                                const d = dateField.text.trim().match(/^(\d{1,2})-(\d{1,2})-(\d{4})$/);
                                // 14:30, or 2:30 pm; also the language's own words for am and pm (μ.μ., du.)
                                let typed = timeField.text.trim().toLowerCase();
                                for (const [own, latin] of [[Qt.locale().amText, "am"], [Qt.locale().pmText, "pm"]])
                                    if (own) typed = typed.replace(own.toLowerCase(), latin);
                                const t = typed.match(/^(\d{1,2})[:.](\d{2})(?:\s*([ap])\.?(?:m\.?)?)?$/i);
                                if (!d) { error = I18n.tr("Date as %1").arg(I18n.tr("dd-mm-yyyy")); return; }
                                if (!t || +t[1] > 23 || +t[2] > 59 || (t[3] && (+t[1] < 1 || +t[1] > 12))) { error = I18n.tr("Time as %1").arg(Formats.hour12 ? I18n.tr("h:mm AM or PM") : I18n.tr("hh:mm")); return; }
                                const pad = n => String(n).padStart(2, "0");
                                error = "";
                                TimeSettings.setTime(d[3] + "-" + pad(d[2]) + "-" + pad(d[1]), pad(t[3] ? +t[1] % 12 + (t[3].toLowerCase() === "p" ? 12 : 0) : t[1]) + ":" + t[2]);
                            }
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 8
                                Field { id: dateField; width: 112; hint: I18n.tr("dd-mm-yyyy"); onAccepted: manual.apply() }
                                Field { id: timeField; width: Formats.hour12 ? 84 : 66; hint: Formats.hour12 ? I18n.tr("h:mm AM or PM") : I18n.tr("hh:mm"); onAccepted: manual.apply() }
                                Btn {
                                    small: true
                                    primary: true
                                    label: I18n.tr("Set")
                                    onClicked: manual.apply()
                                }
                            }
                        }
                        Text {
                            visible: manual.visible && manual.error !== ""
                            x: 28
                            text: manual.error
                            color: Theme.danger
                            font { family: Theme.font; pixelSize: Theme.textSmall }
                        }

                        Rectangle { width: parent.width; height: 1; color: Theme.line }

                        // Time zone
                        Item {
                            id: zoneRow
                            width: parent.width
                            height: Math.max(root.low ? 44 : 50, zoneText.implicitHeight + 6)
                            function toggle() { ShellState.calendarZonesOpen = !ShellState.calendarZonesOpen; if (ShellState.calendarZonesOpen) TimeSettings.loadZones(); }
                            activeFocusOnTab: true
                            Accessible.role: Accessible.Button
                            Accessible.name: I18n.tr("Time zone") + ": " + TimeSettings.zone.replace(/_/g, " ")
                            Accessible.onPressAction: toggle()
                            Keys.onSpacePressed: toggle()
                            Keys.onReturnPressed: toggle()
                            Keys.onEnterPressed: toggle()
                            FocusRing { anchors.margins: 0; radius: Theme.radiusSmall }
                            Icon { id: globeIcon; path: Icons.globe; size: 18; color: Theme.accentDark; anchors.verticalCenter: parent.verticalCenter }
                            Column {
                                id: zoneText
                                anchors { left: globeIcon.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
                                Text {
                                    text: I18n.tr("Time zone")
                                    color: Theme.ink
                                    font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.DemiBold }
                                }
                                Text {
                                    text: TimeSettings.zone.replace(/_/g, " ") + (TimeSettings.offset ? " · " + TimeSettings.offset : "")
                                    color: Theme.inkMuted
                                    font { family: Theme.font; pixelSize: Theme.textSmall }
                                }
                            }
                            Icon {
                                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                                path: Icons.chevron; size: 16
                                color: ShellState.calendarZonesOpen ? Theme.accent : Theme.inkMuted
                                rotation: ShellState.calendarZonesOpen ? 90 : 0
                                Behavior on rotation { NumberAnimation { duration: Theme.fast } }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: zoneRow.toggle()
                            }
                        }

                        // Choose a time zone
                        Column {
                            visible: ShellState.calendarZonesOpen
                            width: parent.width
                            spacing: 6
                            bottomPadding: 6
                            onVisibleChanged: if (visible) { TimeSettings.loadZones(); zoneSearch.forceActiveFocus(); }
                            // Down goes from the search field into the list
                            Field { id: zoneSearch; width: parent.width; hint: I18n.tr("Search for a city or country…"); Keys.onDownPressed: zoneList.go(zoneList.currentIndex) }
                            ListView {
                                id: zoneList
                                width: parent.width
                                height: Math.min(260, root.height - 340)
                                clip: true
                                keyNavigationEnabled: false
                                function go(i) {
                                    if (!count) return;
                                    currentIndex = Math.max(0, Math.min(count - 1, i));
                                    positionViewAtIndex(currentIndex, ListView.Contain);
                                    forceLayout();
                                    if (currentItem) currentItem.forceActiveFocus(Qt.TabFocusReason);
                                }
                                boundsBehavior: Flickable.StopAtBounds
                                model: {
                                    const q = zoneSearch.text.trim().toLowerCase().replace(/ /g, "_");
                                    return q ? TimeSettings.zones.filter(z => z.toLowerCase().includes(q)) : TimeSettings.zones;
                                }
                                // start at the current time zone
                                onCountChanged: if (zoneSearch.text === "") positionViewAtIndex(Math.max(0, TimeSettings.zones.indexOf(TimeSettings.zone)), ListView.Center)
                                onVisibleChanged: if (visible && zoneSearch.text === "") positionViewAtIndex(Math.max(0, TimeSettings.zones.indexOf(TimeSettings.zone)), ListView.Center)
                                delegate: Rectangle {
                                    id: zone
                                    required property string modelData
                                    required property int index
                                    function choose() { TimeSettings.setZone(modelData); ShellState.calendarZonesOpen = false; zoneSearch.text = ""; zoneRow.forceActiveFocus(); }
                                    activeFocusOnTab: ListView.isCurrentItem
                                    Accessible.role: Accessible.ListItem
                                    Accessible.name: modelData.replace(/_/g, " ")
                                    Accessible.onPressAction: choose()
                                    Keys.onSpacePressed: choose()
                                    Keys.onReturnPressed: choose()
                                    Keys.onUpPressed: zoneList.go(index - 1)
                                    Keys.onDownPressed: zoneList.go(index + 1)
                                    FocusRing { anchors.margins: 0 }
                                    width: zoneList.width; height: Theme.heightCompact; radius: Theme.radiusSmall
                                    readonly property bool current: modelData === TimeSettings.zone
                                    color: current ? Theme.accentSoft : zoneMouse.containsMouse ? Theme.subtle : "transparent"
                                    Text {
                                        x: 10; anchors.verticalCenter: parent.verticalCenter
                                        text: parent.modelData.replace(/_/g, " ")
                                        color: parent.current ? Theme.accentDark : Theme.ink
                                        font { family: Theme.font; pixelSize: Theme.textHint; weight: parent.current ? Font.DemiBold : Font.Normal }
                                    }
                                    MouseArea {
                                        id: zoneMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: zone.choose()
                                    }
                                }
                            }
                        }
                    }
                }

                // ---------- Calendar app ----------
                Btn {
                    visible: root.calendarApp !== null
                    width: parent.width
                    height: root.low ? Theme.heightCompact + 4 : Theme.heightControl
                    label: I18n.tr("Open calendar")
                    onClicked: root.openDay(clock.date)
                }
            }
        }
    }
}
