import QtQuick
import Quickshell
import Quickshell.Wayland

// The calendar: opens from the date and time in the middle of the top bar.
// The time large, a month with week numbers, and date and time settings.
PanelWindow {
    id: root

    visible: ShellState.calendarOpen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "lychee-calendar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    SystemClock { id: clock; precision: SystemClock.Seconds }
    readonly property var locale: Qt.locale()

    // The month on screen
    property int viewYear: clock.date.getFullYear()
    property int viewMonth: clock.date.getMonth()
    readonly property bool showingToday: viewYear === clock.date.getFullYear() && viewMonth === clock.date.getMonth()
    function showToday() { viewYear = clock.date.getFullYear(); viewMonth = clock.date.getMonth(); }
    function step(n) {
        const d = new Date(viewYear, viewMonth + n, 1);
        viewYear = d.getFullYear(); viewMonth = d.getMonth();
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
        if (visible) { showToday(); TimeSettings.refresh(); }
        else { ShellState.calendarZonesOpen = false; zoneSearch.text = ""; }
    }

    function close() { ShellState.calendarOpen = false; }

    MouseArea { anchors.fill: parent; onClicked: root.close() }

    Shadow { target: panel }
    Rectangle {
        id: panel
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 52 }
        width: Math.round(344 * Math.max(1, Theme.textScale))
        height: Math.min(col.implicitHeight + 32, root.height - 52 - 12)
        radius: 22
        color: Theme.panel
        border.color: Theme.glassBorder
        clip: true

        MouseArea { anchors.fill: parent }   // clicks inside do not close the panel
        Keys.onEscapePressed: root.close()

        Flickable {
            anchors { fill: parent; margins: 16 }
            contentHeight: col.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: col
                width: parent.width
                spacing: 12

                // ---------- Now ----------
                Item {
                    width: parent.width
                    height: 64
                    Column {
                        x: 4
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Row {
                            spacing: 2
                            Text {
                                text: Formats.hourMinute(clock.date)
                                color: Theme.ink
                                font { family: Theme.font; pixelSize: 34; weight: Font.DemiBold }
                            }
                            Text {
                                text: Qt.formatTime(clock.date, ":ss")
                                color: Theme.accent
                                font { family: Theme.font; pixelSize: Math.round(16 * Theme.textScale); weight: Font.DemiBold }
                                anchors.baseline: parent.children[0].baseline
                            }
                            Text {
                                visible: Formats.hour12
                                leftPadding: 4
                                text: Formats.ampm(clock.date)
                                color: Theme.inkMuted
                                font { family: Theme.font; pixelSize: Math.round(16 * Theme.textScale); weight: Font.DemiBold }
                                anchors.baseline: parent.children[0].baseline
                            }
                        }
                        Text {
                            text: root.locale.toString(clock.date, "dddd d MMMM yyyy")
                            color: Theme.inkMuted
                            font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale) }
                        }
                    }
                    Rectangle {   // week number, as a little badge
                        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                        width: weekLabel.implicitWidth + 20; height: 28; radius: 14
                        color: Theme.accentSoft
                        Text {
                            id: weekLabel
                            anchors.centerIn: parent
                            text: I18n.tr("Week %1").arg(TimeSettings.weekNumber(clock.date))
                            color: Theme.accentDark
                            font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold }
                        }
                    }
                }

                // ---------- Month ---------- (folded away while choosing a time zone)
                Rectangle {
                    visible: !ShellState.calendarZonesOpen
                    width: parent.width
                    height: monthCol.implicitHeight + 24
                    radius: 16
                    color: Theme.card

                    Column {
                        id: monthCol
                        x: 12; y: 12
                        width: parent.width - 24
                        spacing: 6

                        // Month name and arrows
                        Item {
                            width: parent.width
                            height: 30
                            Text {
                                x: 4
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.locale.standaloneMonthName(root.viewMonth, Locale.LongFormat) + " " + root.viewYear
                                color: Theme.ink
                                font { family: Theme.font; pixelSize: Math.round(15 * Theme.textScale); weight: Font.DemiBold }
                            }
                            Row {
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                spacing: 4
                                Rectangle {   // back to this month
                                    visible: !root.showingToday
                                    width: todayLabel.implicitWidth + 18; height: 28; radius: 14
                                    color: todayMouse.containsMouse ? Theme.accent : Theme.accentSoft
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text {
                                        id: todayLabel
                                        anchors.centerIn: parent
                                        text: I18n.tr("Today")
                                        color: todayMouse.containsMouse ? "white" : Theme.accentDark
                                        font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold }
                                    }
                                    MouseArea { id: todayMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.showToday() }
                                }
                                Repeater {
                                    model: [-1, 1]
                                    Rectangle {
                                        required property int modelData
                                        width: 28; height: 28; radius: 14
                                        color: arrowMouse.containsMouse ? Theme.accentSoft : "transparent"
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
                                font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale); weight: Font.DemiBold }
                            }
                            Repeater {
                                model: [0, 1, 2, 3, 4, 5, 6].map(i => (Formats.firstDay + i) % 7)
                                Text {
                                    required property int modelData      // 0 = Sunday
                                    width: parent.cell
                                    text: root.locale.dayName(modelData, Locale.ShortFormat)
                                    horizontalAlignment: Text.AlignHCenter
                                    color: modelData === 0 || modelData === 6 ? Theme.accentDark : Theme.inkMuted
                                    font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale); weight: Font.DemiBold }
                                }
                            }
                        }

                        // The weeks
                        Repeater {
                            model: TimeSettings.monthGrid(root.viewYear, root.viewMonth, Formats.firstDay)
                            Row {
                                id: weekRow
                                required property var modelData
                                readonly property real cell: (monthCol.width - 28) / 7
                                Text {
                                    width: 28; height: 34
                                    text: weekRow.modelData.week
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    color: Theme.faint
                                    font { family: Theme.font; pixelSize: Math.round(10 * Theme.textScale); weight: Font.Medium }
                                }
                                Repeater {
                                    model: weekRow.modelData.days
                                    Item {
                                        id: day
                                        required property var modelData
                                        width: weekRow.cell; height: 34
                                        readonly property bool inMonth: modelData.getMonth() === root.viewMonth
                                        readonly property bool isToday: modelData.toDateString() === clock.date.toDateString()
                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: 30; height: 30; radius: 15
                                            color: day.isToday ? Theme.accent : dayMouse.containsMouse && day.inMonth ? Theme.accentSoft : "transparent"
                                        }
                                        Text {
                                            anchors.centerIn: parent
                                            text: day.modelData.getDate()
                                            opacity: day.inMonth ? 1 : 0.3
                                            color: day.isToday ? "white" : day.modelData.getDay() % 6 === 0 ? Theme.accentDark : Theme.ink
                                            font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: day.isToday ? Font.Bold : Font.Normal }
                                        }
                                        MouseArea {
                                            id: dayMouse; anchors.fill: parent; hoverEnabled: true
                                            cursorShape: root.calendarApp ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: root.openDay(day.modelData)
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
                    radius: 16
                    color: Theme.card

                    Column {
                        id: setCol
                        x: 14; y: 8
                        width: parent.width - 28

                        // Automatic time
                        Item {
                            width: parent.width
                            height: 50
                            Icon { id: clockIcon; path: Icons.clock; size: 18; color: Theme.accentDark; anchors.verticalCenter: parent.verticalCenter }
                            Column {
                                anchors { left: clockIcon.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
                                Text {
                                    text: I18n.tr("Set the time automatically")
                                    color: Theme.ink
                                    font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
                                }
                                Text {
                                    text: !TimeSettings.automatic ? I18n.tr("You set the time yourself")
                                        : TimeSettings.synced ? I18n.tr("From the internet · correct") : I18n.tr("From the internet · not synchronised yet")
                                    color: Theme.inkMuted
                                    font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale) }
                                }
                            }
                            Switch {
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
                                // 14:30, or 2:30 pm
                                const t = timeField.text.trim().match(/^(\d{1,2})[:.](\d{2})(?:\s*([ap])\.?(?:m\.?)?)?$/i);
                                if (!d) { error = I18n.tr("Date as %1").arg(I18n.tr("dd-mm-yyyy")); return; }
                                if (!t || +t[1] > 23 || +t[2] > 59 || (t[3] && (+t[1] < 1 || +t[1] > 12))) { error = I18n.tr("Time as %1").arg(Formats.hour12 ? I18n.tr("h:mm AM or PM") : I18n.tr("hh:mm")); return; }
                                const pad = n => String(n).padStart(2, "0");
                                error = "";
                                TimeSettings.setTime(d[3] + "-" + pad(d[2]) + "-" + pad(d[1]), pad(t[3] ? +t[1] % 12 + (t[3].toLowerCase() === "p" ? 12 : 0) : t[1]) + ":" + t[2]);
                            }
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                x: 28
                                spacing: 8
                                Field { id: dateField; width: Formats.hour12 ? 100 : 112; hint: I18n.tr("dd-mm-yyyy"); onAccepted: manual.apply() }
                                Field { id: timeField; width: Formats.hour12 ? 84 : 66; hint: Formats.hour12 ? I18n.tr("h:mm AM or PM") : I18n.tr("hh:mm"); onAccepted: manual.apply() }
                                Rectangle {
                                    width: setLabel.implicitWidth + 24; height: 32; radius: 16
                                    color: setMouse.containsMouse ? Theme.accentDeep : Theme.accent
                                    Text { id: setLabel; anchors.centerIn: parent; text: I18n.tr("Set"); color: "white"; font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: Font.DemiBold } }
                                    MouseArea { id: setMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: manual.apply() }
                                }
                            }
                        }
                        Text {
                            visible: manual.visible && manual.error !== ""
                            x: 28
                            text: manual.error
                            color: "#C93C3C"
                            font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale) }
                        }

                        Rectangle { width: parent.width; height: 1; color: Theme.line }

                        // Time zone
                        Item {
                            width: parent.width
                            height: 50
                            Icon { id: globeIcon; path: Icons.globe; size: 18; color: Theme.accentDark; anchors.verticalCenter: parent.verticalCenter }
                            Column {
                                anchors { left: globeIcon.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
                                Text {
                                    text: I18n.tr("Time zone")
                                    color: Theme.ink
                                    font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
                                }
                                Text {
                                    text: TimeSettings.zone.replace(/_/g, " ") + (TimeSettings.offset ? " · " + TimeSettings.offset : "")
                                    color: Theme.inkMuted
                                    font { family: Theme.font; pixelSize: Math.round(11 * Theme.textScale) }
                                }
                            }
                            Icon {
                                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                                path: Icons.chevron; size: 16
                                color: ShellState.calendarZonesOpen ? Theme.accent : Theme.inkMuted
                                rotation: ShellState.calendarZonesOpen ? 90 : 0
                                Behavior on rotation { NumberAnimation { duration: 150 } }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { ShellState.calendarZonesOpen = !ShellState.calendarZonesOpen; if (ShellState.calendarZonesOpen) TimeSettings.loadZones(); }
                            }
                        }

                        // Choose a time zone
                        Column {
                            visible: ShellState.calendarZonesOpen
                            width: parent.width
                            spacing: 6
                            bottomPadding: 6
                            onVisibleChanged: if (visible) { TimeSettings.loadZones(); zoneSearch.forceActiveFocus(); }
                            Field { id: zoneSearch; width: parent.width; hint: I18n.tr("Search for a city or country…") }
                            ListView {
                                id: zoneList
                                width: parent.width
                                height: 260
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds
                                model: {
                                    const q = zoneSearch.text.trim().toLowerCase().replace(/ /g, "_");
                                    return q ? TimeSettings.zones.filter(z => z.toLowerCase().includes(q)) : TimeSettings.zones;
                                }
                                // start at the current time zone
                                onCountChanged: if (zoneSearch.text === "") positionViewAtIndex(Math.max(0, TimeSettings.zones.indexOf(TimeSettings.zone)), ListView.Center)
                                onVisibleChanged: if (visible && zoneSearch.text === "") positionViewAtIndex(Math.max(0, TimeSettings.zones.indexOf(TimeSettings.zone)), ListView.Center)
                                delegate: Rectangle {
                                    required property string modelData
                                    width: zoneList.width; height: 32; radius: 8
                                    readonly property bool current: modelData === TimeSettings.zone
                                    color: current ? Theme.accentSoft : zoneMouse.containsMouse ? Theme.subtle : "transparent"
                                    Text {
                                        x: 10; anchors.verticalCenter: parent.verticalCenter
                                        text: parent.modelData.replace(/_/g, " ")
                                        color: parent.current ? Theme.accentDark : Theme.ink
                                        font { family: Theme.font; pixelSize: Math.round(12 * Theme.textScale); weight: parent.current ? Font.DemiBold : Font.Normal }
                                    }
                                    MouseArea {
                                        id: zoneMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: { TimeSettings.setZone(parent.modelData); ShellState.calendarZonesOpen = false; zoneSearch.text = ""; }
                                    }
                                }
                            }
                        }
                    }
                }

                // ---------- Calendar app ----------
                Rectangle {
                    visible: root.calendarApp !== null
                    width: parent.width; height: 40; radius: 20
                    color: appMouse.containsMouse ? Theme.accent : Theme.accentSoft
                    Row {
                        anchors.centerIn: parent
                        spacing: 8
                        Icon { path: Icons.calendar; size: 16; color: appMouse.containsMouse ? "white" : Theme.accentDark }
                        Text {
                            text: I18n.tr("Open calendar")
                            color: appMouse.containsMouse ? "white" : Theme.accentDark
                            font { family: Theme.font; pixelSize: Math.round(13 * Theme.textScale); weight: Font.DemiBold }
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    MouseArea {
                        id: appMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: root.openDay(clock.date)
                    }
                }
            }
        }
    }
}
