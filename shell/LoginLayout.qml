import QtQuick

// Where the time and the card go on the login screen and the lock screen: the card under the time; next to
// it when that does not fit (a low screen, large letters, the keys on the screen); and with only the name and
// the password when the keys leave no room for more. It knows nothing of the shell: the login screen
// (apps/greeter) uses it too.
QtObject {
    property real width
    property real height
    property real bottom            // the card ends above this
    property real clock             // how high the time and the date are, under each other
    property real need              // how high the card is with everything in it (a list: with a few rows)
    property real extra: 0          // what else goes under the card (notifications)

    readonly property real gap: 16
    readonly property real top: height * 0.1
    readonly property real under: bottom - top - clock - gap       // room for the card under the time
    readonly property bool compact: bottom - gap < need
    readonly property bool tight: compact || under < need
    readonly property bool side: width >= 700 && (tight || under < need + extra)
    readonly property bool clockShown: side || !tight
    readonly property real room: side || tight ? bottom - gap : under
    readonly property real half: width / 2 - 1.5 * gap             // room for the time next to the card

    function cardX(w) { return side ? width / 2 + Math.max(0, (width / 2 - w) / 2 - gap) : (width - w) / 2; }
    function cardY(h) {
        const last = bottom - h;
        if (side || tight) return Math.max(gap / 2, last / 2);
        return Math.max(top + clock + gap, Math.min(last, height / 2 + 40 - h / 2));
    }
}
