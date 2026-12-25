pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// How times and calendars are written: a 24-hour or 12-hour clock, and the day
// a week starts on. Chosen in Settings → Language and region and kept in
// ~/.config/lychee/formats.json; "auto" (also without that file) follows the
// language. The apps read the same file (apps/common/lychee_app.py).
Singleton {
    id: root

    property string clock: "auto"        // "auto", "24" or "12"
    property string weekStart: "auto"    // "auto", "monday", "saturday" or "sunday"
    property bool loaded: false

    // AM and PM in the short time of the language (quoted words are only text)
    readonly property bool localeHour12: /a/i.test(Qt.locale().timeFormat(Locale.ShortFormat).replace(/'[^']*'/g, ""))
    readonly property bool hour12: clock === "12" || (clock !== "24" && localeHour12)
    // 0 = Sunday … 6 = Saturday, as in JavaScript
    readonly property int firstDay: ({ sunday: 0, monday: 1, saturday: 6 })[weekStart] ?? Qt.locale().firstDayOfWeek % 7

    function time(date) { return Qt.formatTime(date, hour12 ? "h:mm AP" : "HH:mm"); }
    // Hours and minutes, and AM or PM apart, for where the time is shown large
    function hourMinute(date) { return hour12 ? time(date).replace(/\s*[AP]M$/, "") : time(date); }
    function ampm(date) { return hour12 ? (date.getHours() < 12 ? "AM" : "PM") : ""; }

    FileView {
        path: Quickshell.env("HOME") + "/.config/lychee/formats.json"
        blockLoading: true
        printErrors: false
        watchChanges: true                 // Settings writes here
        onFileChanged: reload()
        onLoaded: root.use(text())
        onLoadFailed: root.use("")
    }
    function use(text) {
        let v = {};
        try { v = JSON.parse(text) ?? {}; } catch (e) {}
        clock = ["24", "12"].includes(v.clock) ? v.clock : "auto";
        weekStart = ["monday", "saturday", "sunday"].includes(v.weekStart) ? v.weekStart : "auto";
        loaded = true;
    }

    // Outside the shell: other apps (GTK: Calendar, the file windows) and the
    // login screen. Only the shell calls this, not the lock screen.
    function apply() {
        const hours = hour12 ? "12h" : "24h";
        Quickshell.execDetached(["sh", "-c",
            'gsettings set org.gnome.desktop.interface clock-format "$1"; '
            + 'for s in org.gtk.Settings.FileChooser org.gtk.gtk4.Settings.FileChooser; do gsettings set $s clock-format "$1"; done; '
            // Files (Nemo) looks at the setting of Cinnamon
            + 'gsettings set org.cinnamon.desktop.interface clock-use-24h "$3"; '
            // not from a test: the login screen is the real one
            + 'if [ -z "$LYCHEE_TEST" ]; then sudo -n /usr/libexec/lychee/lychee-system greeter-clock "$2"; fi',
            "formats", hours, clock, hour12 ? "false" : "true"]);
    }
}
