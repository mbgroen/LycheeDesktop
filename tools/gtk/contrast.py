"""Measures whether texts can be read in GTK 3 apps with the app theme of Lychee, as it is now in $HOME. For
tools/gtk-test.sh, which makes that theme in every colour. Draws the parts off-screen: the bars with messages, the parts
of Mail (with Mail's own style, which a theme cannot overrule) and common ones, in the window in use and not in use.

    contrast.py <name of this theme> [folder for a picture] [mail]

"mail": only the parts of Mail, for high contrast, where Mail takes another theme.
"""
import collections
import subprocess
import sys

import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gdk, GLib, Gtk  # noqa: E402

name, folder = sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else ""
S = Gtk.StateFlags
ONLY_MAIL = sys.argv[3:] == ["mail"]
NEED = 4.5                       # as in tools/design-test.py


def node(css, base=Gtk.Box):
    """A widget that themes know by this name, as the ones of Mail."""
    kind = type("Node" + css.title().replace("-", ""), (base,), {})
    kind.set_css_name(css)
    return kind


InfoBar = node("infobar")
things = []                      # (what, the text, the states of it)


def box(*children, classes="", kind=Gtk.Box, vertical=False):
    b = kind(orientation=Gtk.Orientation.VERTICAL if vertical else Gtk.Orientation.HORIZONTAL)
    for c in classes.split():
        b.get_style_context().add_class(c)
    for c in children:
        b.add(c)
    return b


def label(what, text="Reading this is easy", classes="", markup=False):
    w = Gtk.Label(label=text)
    if markup:
        w.set_markup(text)
    for c in classes.split():
        w.get_style_context().add_class(c)
    things.append((what, w))
    return w


def button(what, classes="", state=None):
    b = Gtk.Button(label="Button")
    for c in classes.split():
        b.get_style_context().add_class(c)
    if state:
        b.set_state_flags(state, False)
    things.append((what, b.get_child()))
    return b


def mail_style():
    try:
        css = subprocess.run(["gresource", "extract", "/usr/bin/geary", "/org/gnome/Geary/geary.css"], capture_output=True, check=True).stdout
    except (OSError, subprocess.CalledProcessError):
        return False
    provider = Gtk.CssProvider()
    provider.load_from_data(css)
    Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
    return True


KINDS = ("info", "warning", "error", "question")
page = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4, margin=8)
for kind in (*KINDS, "other"):
    bar = Gtk.InfoBar(message_type=getattr(Gtk.MessageType, kind.upper()))
    bar.get_content_area().add(label(f"bar {kind}"))
    for b in (button(f"bar {kind}, button"), button(f"bar {kind}, button under the mouse", state=S.PRELIGHT)):
        bar.get_action_area().add(b)
    page.add(bar)

has_mail = mail_style()
for kind in KINDS:
    flow = Gtk.FlowBox()
    flow.add(box(label(f"Mail: bar {kind}", "<b>Remote images not shown</b>", markup=True), label(f"Mail: bar {kind}, second line", "Only show remote images from senders you trust."), vertical=True))
    flow.add(box(button(f"Mail: bar {kind}, button"), button(f"Mail: bar {kind}, button under the mouse", state=S.PRELIGHT)))
    bar = box(box(flow), classes=kind, kind=InfoBar)
    page.add(box(box(bar, classes="geary-info-bar-stack"), classes="geary-message"))

rows = Gtk.ListBox(selection_mode=Gtk.SelectionMode.MULTIPLE)
for unread in (False, True):
    for chosen in (False, True):
        what = f"Mail: {'unread' if unread else 'read'} mail{', chosen' if chosen else ''}"
        badge = label(f"{what}, number", "3", "count-badge")
        row = Gtk.ListBoxRow()
        row.add(box(box(label(f"{what}, from", "Anna", "participants"), label(f"{what}, subject", "The garden behind the house", "subject"),
                        label(f"{what}, first words", "Shall we plant the trees?", "preview tertiary"), classes="details", vertical=True),
                    label(f"{what}, date", "10:24", "date tertiary"), box(badge)))
        for c in ("conversation-list", *(["unread"] if unread else [])):
            row.get_style_context().add_class(c)
        rows.add(row)
        if chosen:
            rows.select_row(row)
page.add(rows)

card = Gtk.ListBox()
card.get_style_context().add_class("content")
card.add(box(box(label("Mail: names above a mail", "To:", "dim-label geary-header"), label("Mail: who it is to", "Anna", "geary-header-value"), classes="geary-headers"), classes="geary-message-summary"))
card.add(label("a quiet line in a list", classes="dim-label"))
page.add(card)
page.add(box(label("note over the window", "Message sent"), button("note over the window, button"), classes="app-notification"))
page.add(label("a quiet line", classes="dim-label"))
page.add(box(button("button"), button("button under the mouse", state=S.PRELIGHT), button("main button", "suggested-action"), button("button that deletes", "destructive-action")))
page.add(label("a link", '<a href="x:">a link</a>', markup=True))
bar = Gtk.HeaderBar(title="Title")
things.append(("title bar", None))
bar.set_custom_title(box(label("title", "Title", "title"), label("subtitle", "Subtitle", "subtitle"), vertical=True))
things[:] = [t for t in things if t[1]]
page.add(bar)

window = Gtk.OffscreenWindow()
window.get_style_context().add_class("background")
window.add(page)
window.set_default_size(760, 10)
window.show_all()
Gtk.Settings.get_default().props.gtk_enable_animations = False


def settle():
    end = GLib.get_monotonic_time() + 250000
    while GLib.get_monotonic_time() < end:
        while Gtk.events_pending():
            Gtk.main_iteration()
        GLib.usleep(5000)


def lum(c):
    return sum(w * (v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4) for w, v in zip((0.2126, 0.7152, 0.0722), c))


def measure(what, w, picture):
    place = w.get_allocation()                   # of a widget without a window of its own: in that of its parent
    x, y = w.translate_coordinates(window, 0, 0)
    data, stride, n = picture.get_pixels(), picture.get_rowstride(), picture.get_n_channels()
    seen = collections.Counter(data[r * stride + c * n:r * stride + c * n + 3] for r in range(y, y + place.height) for c in range(x, x + place.width))
    back = [v / 255 for v in seen.most_common(1)[0][0]]          # most of the place of a text is what is behind it
    context = w.get_style_context()
    flags = context.get_state()
    colour = context.get_color(flags)
    if "href" in w.get_label():
        colour = context.get_color(flags | S.LINK)
    solid, up = colour.alpha, w
    while up:
        c = up.get_style_context()
        solid *= c.get_property("opacity", c.get_state())
        up = up.get_parent()
    front = [solid * f + (1 - solid) * b for f, b in zip((colour.red, colour.green, colour.blue), back)]
    a, b = sorted((lum(front), lum(back)), reverse=True)
    ratio = (a + 0.05) / (b + 0.05)
    show = lambda c: "#" + "".join(f"{round(v * 255):02X}" for v in c)
    print(f"{'ok' if ratio >= NEED else 'LOW'}\t{ratio:.2f}\t{name}\t{what}\t{show(front)} on {show(back)}", flush=True)


if not has_mail:
    print(f"note\t0\t{name}\tMail is not installed here: measured without its own style\t")
# Is unread mail really bolder? The GTK of Raspberry Pi OS leaves out font-weight (see gtk.css)
settle()
for what, w in things:
    if what in ("Mail: unread mail, from", "Mail: unread mail, subject"):
        context = w.get_pango_context()
        font = context.load_font(context.get_font_description()).describe()
        if font.get_weight() < 600:
            print(f"LOW\t0\t{name}\t{what}: not bold\t{font.to_string()}")
for backdrop in (False, True):
    (window.set_state_flags if backdrop else window.unset_state_flags)(*((S.BACKDROP, False) if backdrop else (S.BACKDROP,)))
    settle()
    picture = window.get_pixbuf()
    if folder:
        picture.savev(f"{folder}/gtk-{name.replace(' ', '-')}{'-backdrop' if backdrop else ''}.png", "png", [], [])
    for what, w in things:
        if ONLY_MAIL and not what.startswith("Mail: "):
            continue
        measure(what + (" (window not in use)" if backdrop else ""), w, picture)
