.pragma library
// The name a screen reader gives a control: its own, or else the title of the
// setting it belongs to (Setting.qml has a settingTitle).
function nameFor(item, own) {
    if (own) return own;
    for (let p = item.parent; p; p = p.parent)
        if (p.settingTitle !== undefined) return p.settingTitle;
    return "";
}
