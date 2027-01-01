#!/usr/bin/env python3
"""Pit Crew in the terminal, also over SSH: the command `pitcrew`. The same conversations, models,
folder and extensions as the window (assistant.py); what it does is in crew.py. Part of Lychee Desktop.

Everything a model, a file or an extension wrote goes through clean() or shown() (words.py) before
it is drawn: a terminal obeys hidden characters, so such text could otherwise change what you see.
"""
import argparse
import json
import locale
import os
import re
import shlex
import signal
import subprocess
import sys
import time
from pathlib import Path
from urllib.parse import unquote, urlsplit

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))

from languages import _, system_languages   # noqa: E402

try:
    from rich.markdown import Markdown
    from rich.markup import escape
    from rich.text import Text
    from rich.theme import Theme as Styles
    from textual.actions import SkipAction
    from textual.app import App
    from textual.binding import Binding
    from textual.containers import Vertical, VerticalScroll
    from textual.message import Message
    from textual.screen import ModalScreen
    from textual.theme import Theme
    from textual.widgets import Footer, Input, OptionList, Static, TextArea
    from textual.widgets.option_list import Option
except ModuleNotFoundError:
    sys.exit(_("The package %s is not installed. Pit Crew needs it in the terminal.") % "python3-textual")

import extensions   # noqa: E402
import themes   # noqa: E402
from crew import KEY_PAGES, NAMES, Core, Rows, Told, window_open   # noqa: E402
from keys import Keys, KeyringError   # noqa: E402
from words import HIDDEN, JOINER, shown   # noqa: E402

QUIET = 0.6                    # seconds without a key before a question for permission takes an answer
LINES = 8                      # of what a command said, until you ask for all of it


def clean(text):
    """An answer without what cannot be seen, also not what a terminal would obey."""
    return HIDDEN.sub(lambda m: JOINER if m.group() == JOINER else "", text)


def short(path):
    home = str(Path.home())
    return "~" + path[len(home):] if path == home or path.startswith(home + "/") else path


def typed_path(text):
    """A file as someone types or drops it in a terminal: with quotes, backslashes, ~ or file://."""
    text = text.strip()
    if not os.path.exists(os.path.expanduser(text)):
        try:
            words = shlex.split(text)
        except ValueError:
            words = []
        text = words[0] if len(words) == 1 else text
    if text.startswith("file://"):
        text = unquote(urlsplit(text).path)
    return os.path.abspath(os.path.expanduser(text))


def colours():
    """The chosen theme of Lychee (~/.config/lychee/colors), as in the apps."""
    chosen = themes.THEMES["Lychee"]
    try:
        saved = json.loads((Path.home() / ".config/lychee/colors").read_text())
        if all(re.fullmatch(r"#[0-9A-Fa-f]{6}", saved.get(k, "")) for k in ("accent", "dark", "soft")):
            chosen = saved
    except (OSError, ValueError, AttributeError, TypeError):
        pass
    dark = chosen.get("mode") == "dark"
    c = themes.palette({"accent": chosen["accent"], "dark": chosen.get("deep", chosen["dark"]), "soft": chosen["soft"]},
                       dark, chosen.get("contrast") == "high")
    return Theme(name="lychee", primary=c["accent"], secondary=c["dark"], accent=c["accent"], foreground=c["ink"], background=c["window"],
                 surface=c["card"], panel=c["soft"], warning=c["warn"], error=c["danger"], success=c["ok"], dark=dark,
                 variables={"soft": c["soft"], "deep": c["dark"], "quiet": c["muted"], "warn-soft": c["warnSoft"], "subtle": c["subtle"],
                            "footer-background": c["window"], "footer-key-foreground": c["dark"], "footer-description-foreground": c["muted"],
                            "input-selection-background": c["accent"] + " 35%"})


# ---- what crew.py needs ------------------------------------------------------------------


class Later(Message):
    """Something from a thread, to do in the thread of the screen."""
    def __init__(self, work):
        super().__init__()
        self.work = work


class Talk(Rows):
    """The conversation, and which rows have to be drawn again."""
    def __init__(self, app):
        super().__init__()
        self.app = app

    def clear(self):
        super().clear()
        self.app.draw(None)

    def _insert(self, row):
        super()._insert(row)
        self.app.draw(len(self.rows) - 1)

    def change(self, n, **values):
        if super().change(n, **values):
            self.app.draw(n)


class Extensions:
    """The extensions of the window; here they are only turned on and off."""
    def __init__(self, crew):
        self.crew, self.store = crew, extensions.Store()
        self.lame = {}

    def every(self):
        return self.store.read()

    def names(self):
        return {a["id"]: a["name"] for a in self.every()}

    def told(self, lame):
        new = [i for i in lame if i not in self.lame]
        self.lame = lame
        if new:
            self.crew.failed.emit(_("The extension %s does not work: %s") % (shown(self.names().get(new[0], new[0])), self.crew.words_for(*lame[new[0]])))

    def turn(self, which):
        every = self.every()
        for a in every:
            if a["id"] == which:
                a["on"] = not a["on"]
        self.store.write(every)
        self.lame = {}
        self.crew.renew()


class Crew(Core):
    def __init__(self, app):
        self.app = app
        self.changed, self.titled, self.failed, self.done = Told(), Told(), Told(), Told()
        self.talk = Talk(app)
        self._addons = Extensions(self)
        self.talk.names = self._addons.names
        self._waits = False
        self._prepare()

    def ring(self):
        return Keys(window=False)

    def _give(self, done, value, error):
        self.app.post_message(Later(lambda: done(value, error)))

    def _report(self, engine, event):
        self.app.post_message(Later(lambda: self._happened(engine, event)))

    def _soon(self):
        if not self._waits:
            self._waits = True
            self.app.set_timer(0.1, self._flush)

    def _flush(self):
        self._waits = False
        super()._flush()

    def renew(self):
        if self._engine:
            self._again()


# ---- the screen ----------------------------------------------------------------------------


class Row(Static):
    """One row of the conversation. A click on something it did shows all of it."""
    def __init__(self, row):
        self.whole = False
        super().__init__(self.made(row), classes=row["kind"])
        self.row = row

    def show(self, row):
        self.row = row
        self.set_classes(row["kind"])
        self.update(self.made(row))

    def on_click(self):
        if self.row["kind"] == "tool":
            self.whole = not self.whole
            self.show(self.row)

    def made(self, row):
        kind, text = row["kind"], row["text"]
        if kind == "text":
            return Markdown(clean(text), hyperlinks=False)      # the address is there to read, behind the words
        if kind == "me" and row.get("detail"):
            return Text.assemble(shown(text).expandtabs(4), *(("\n+ " + shown(name), "italic") for name in row["detail"].split("\n")))
        if kind != "tool":
            return Text(shown(text).expandtabs(4))
        state = {"completed": _("Done"), "failed": _("Did not work"), "stopped": _("Stopped")}.get(row["state"], _("Busy…"))
        out = Text.assemble((shown(row["title"]), "bold"), "  ", (state, "italic"))
        for piece in (row["detail"], text):
            lines = shown(piece).strip("\n").expandtabs(4).split("\n") if piece.strip() else []
            if len(lines) > LINES and not (self.whole or self.app_whole()):
                lines = lines[:LINES] + ["… +%d (F5)" % (len(lines) - LINES)]
            out.append("".join("\n  " + line for line in lines))
        return out

    def app_whole(self):
        return Row.all_whole

    all_whole = False


class View(VerticalScroll, can_focus=False):
    """The conversation. It follows the answer, until you scroll back to read."""
    follow = True

    def watch_scroll_y(self, old, new):
        super().watch_scroll_y(old, new)
        if new >= self.max_scroll_y - 1:
            self.follow = True

    def _size_updated(self, *args, **more):
        """The conversation became longer, or its place smaller, as for a question. Textual says
        so with no message that always comes (2.1.2), so this looks where it is told itself."""
        changed = super()._size_updated(*args, **more)
        if changed and self.follow:
            self.call_after_refresh(self.end)
        return changed

    def on_mouse_scroll_up(self, _event):
        self.follow = False

    def on_scroll_up(self, _event):                      # the bar beside it
        self.follow = False

    def on_scroll_to(self, message):
        if message.y is not None and message.y < self.max_scroll_y - 1:
            self.follow = False

    def end(self):
        if self.follow:
            self.scroll_to(y=self.max_scroll_y, animate=False, force=True, immediate=True)


class Box(TextArea):
    """The question. Enter sends it; a pasted text keeps its lines."""
    BINDINGS = [Binding("ctrl+j,alt+enter,shift+enter", "line", show=False)]

    async def _on_key(self, event):
        if event.key == "enter":
            event.stop()
            event.prevent_default()
            self.app.send()

    def on_click(self, event):
        if event.button == 3:                   # the terminal shows no menu of its own while Pit Crew has the mouse
            self.action_paste()

    def action_line(self):
        self.insert("\n")

    def on_resize(self, _event):
        self.call_after_refresh(self.fit)

    def fit(self):
        self.styles.height = min(max(self.wrapped_document.height, 1), 8) + 2


class May(Vertical, can_focus=True):
    """May it do this? One key: 1, 2 or 3, the same on every keyboard and in every language."""
    BINDINGS = [Binding("up", "roll(-1)", show=False), Binding("down", "roll(1)", show=False),
                Binding("pageup", "roll(-6)", show=False), Binding("pagedown", "roll(6)", show=False)]

    def __init__(self):
        super().__init__(id="may")
        self.number, self.until = "", 0

    def compose(self):
        yield Static(id="what")
        with VerticalScroll(id="exactly", can_focus=False):
            yield Static(id="detail")
        yield Static(id="n1", classes="answer")
        yield Static(id="n2", classes="answer")
        yield Static(id="n3", classes="answer")

    def ask(self, ask):
        """ask: the question, or None."""
        number = str(ask["id"]) if ask else ""
        if number == self.number:
            return
        self.number, self.display = number, bool(ask)
        if not ask:
            return
        self.query_one("#what").update(Text(shown(ask["what"]) + "?"))
        self.query_one("#detail").update(Text(shown(ask["detail"]).expandtabs(4)))
        self.query_one("#exactly").display = bool(ask["detail"])
        self.query_one("#exactly").scroll_home(animate=False)
        always = _("Allow all commands in this conversation") if ask["tool"] == "shell" else _("Always allow this in this conversation")
        for n, text in (("1", _("Allow")), ("2", always), ("3", _("Refuse"))):
            self.query_one("#n" + n).update(Text.assemble((f" {n} ", "reverse bold"), " " + text))
        self.hush()

    def hush(self):
        """Keys that were meant for the question must not allow anything: first a moment without any."""
        self.until = time.monotonic() + QUIET
        self.add_class("early")
        self.set_timer(QUIET + 0.02, lambda: self.settled and self.remove_class("early"))

    @property
    def settled(self):
        return time.monotonic() >= self.until

    def on_key(self, event):
        if event.key in ("1", "2", "3"):
            event.stop()
            self.reply(event.key)
        elif event.is_printable and not self.settled:
            self.hush()

    def on_click(self, event):
        name = getattr(event.widget, "id", None) or ""
        if name in ("n1", "n2", "n3"):
            self.reply(name[1])

    def reply(self, which):
        if self.settled:
            self.app.crew.reply(self.number, which != "3", which == "2")
        else:
            self.hush()

    def action_roll(self, lines):
        self.query_one("#exactly").scroll_relative(y=int(lines), animate=False)


class Page(ModalScreen):
    """Something in front of the conversation. Esc goes back."""
    BINDINGS = [Binding("escape", "back", show=False)]

    def action_back(self):
        self.dismiss(None)


class Choose(Page):
    """A list to choose from. With many choices, type to find one. answer: what was chosen, or with
    Delete ("delete", what)."""
    BINDINGS = [Binding("delete", "delete", show=False)]

    def __init__(self, title, options, now=None, hint="", about="", delete=False):
        super().__init__()
        self.head, self.options, self.now, self.hint, self.about, self.may_delete = title, options, now, hint, about, delete

    def compose(self):
        with Vertical(classes="page"):
            yield Static(Text(self.head), classes="head")
            if self.about:
                yield Static(Text(self.about), classes="about")
            if len(self.options) > 12 and not self.may_delete:
                yield Line(placeholder=_("Search"), id="find")
            yield OptionList(id="list", markup=False)
            if self.hint:
                yield Static(Text(self.hint), classes="hint")

    def on_mount(self):
        self.fill("")
        self.query_one("#find" if self.query("#find") else "#list").focus()

    def fill(self, words):
        box = self.query_one("#list")
        box.clear_options()
        self.there = [(value, text) for value, text in self.options if all(w in f"{text} {value}".lower() for w in words.lower().split())]
        box.add_options([Option(Text(text)) for _value, text in self.there])
        if self.there:
            box.highlighted = next((i for i, (value, _text) in enumerate(self.there) if value == self.now), 0)

    def on_input_changed(self, event):
        self.fill(event.value)

    def on_input_submitted(self, _event):
        self.query_one("#list").action_select()

    def on_key(self, event):
        if self.query("#find") and event.key in ("up", "down"):
            box = self.query_one("#list")
            box.action_cursor_up() if event.key == "up" else box.action_cursor_down()

    def on_option_list_option_selected(self, event):
        self.dismiss(("choose", self.there[event.option_index][0]))

    def action_delete(self):
        n = self.query_one("#list").highlighted
        if not self.may_delete or n is None:
            raise SkipAction()
        self.dismiss(("delete", self.there[n][0]))


class Line(Input):
    """A field of one line. What is pasted may begin or end with a line break; a password is never copied out of it."""
    @staticmethod
    def one_line(text):
        return re.sub(r"[\r\n\t]+", " ", text.strip("\r\n\t"))

    def _on_paste(self, event):
        event.stop()
        event.prevent_default()                 # Textual takes the first line, also when that is empty
        self.replace(self.one_line(event.text), *self.selection)

    def action_paste(self):
        self.replace(self.one_line(self.app.clipboard), *self.selection)

    def on_click(self, event):
        if event.button == 3:
            self.action_paste()

    def action_copy(self):
        if not self.password:
            super().action_copy()

    def action_cut(self):
        if not self.password:
            super().action_cut()


class Fill(Page):
    """One field to fill in."""
    def __init__(self, title, about="", text="", secret=False):
        super().__init__()
        self.head, self.about, self.text, self.secret = title, about, text, secret

    def compose(self):
        with Vertical(classes="page"):
            yield Static(Text(self.head), classes="head")
            if self.about:
                yield Static(Text(self.about), classes="about")
            yield Line(self.text, password=self.secret, id="field")

    def on_input_submitted(self, event):
        if event.value.strip():
            self.dismiss(event.value)


class Read(Page):
    """The help."""
    def __init__(self, text):
        super().__init__()
        self.text = text

    def compose(self):
        with VerticalScroll(classes="page tall"):
            yield Static(Markdown(self.text, hyperlinks=False))


def help_text():
    """The help of the app, with the terminal first; its other topics are about the window."""
    for language in [*system_languages(), "en"]:
        try:
            text = (HERE / "help" / (language + ".md")).read_text(encoding="utf-8")
        except OSError:
            continue
        title, *topics = re.split(r"^(?=## )", text, flags=re.M)
        topics.sort(key=lambda t: "<!-- pages: terminal -->" not in t)
        return re.sub(r"<!--.*?-->\n?", "", title + "".join(topics))
    return ""


class Desktop(App):
    """Ctrl+V and Ctrl+C with what every program copies. Textual only knows what was copied in here itself, and the terminal
    of Lychee does not pass on what it copies. Over SSH there is no desktop to ask, and it stays as it was."""
    @property
    def clipboard(self):
        if os.environ.get("WAYLAND_DISPLAY"):
            try:
                return subprocess.run(["wl-paste", "--no-newline", "--type", "text"], stdin=subprocess.DEVNULL, capture_output=True, timeout=2).stdout.decode(errors="replace")
            except (OSError, subprocess.SubprocessError):
                pass
        return super().clipboard

    def copy_to_clipboard(self, text):
        super().copy_to_clipboard(text)
        if os.environ.get("WAYLAND_DISPLAY") and text:
            try:
                subprocess.run(["wl-copy", "--type", "text/plain"], input=text.encode(), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=2)
            except (OSError, subprocess.SubprocessError):
                pass


class PitCrew(Desktop):
    TITLE = "Pit Crew"
    ENABLE_COMMAND_PALETTE = False
    CSS = """
    Screen { background: $background; color: $foreground; }
    #top { height: 1; padding: 0 1; background: $soft; color: $deep; text-style: bold; }
    #talk { padding: 1 1 0 1; scrollbar-size-vertical: 1; }
    #empty { color: $quiet; margin: 1 0; }
    Row { margin-bottom: 1; }
    Row.me { background: $soft; color: $deep; padding: 0 1; }
    Row.code { background: $subtle; padding: 0 1; }
    Row.tool { color: $quiet; border-left: thick $accent; padding-left: 1; }
    Row.bad { color: $error; }
    #state { height: auto; padding: 0 1; color: $quiet; }
    #state.wrong { color: $error; }
    Box { height: 3; border: round $accent; background: $surface; padding: 0 1; }
    Box:focus { border: round $accent; }
    May { height: auto; max-height: 70%; border: round $warning; background: $warn-soft; padding: 0 1; display: none; }
    May #what { text-style: bold; }
    May #exactly { height: auto; max-height: 14; background: $surface; margin: 1 0; padding: 0 1; scrollbar-size-vertical: 1; }
    May.early .answer { opacity: 50%; }
    Page { align: center middle; }
    .page { width: 76; max-width: 96%; height: auto; max-height: 100%; background: $surface; border: round $accent; padding: 1 2; }
    .page .head { text-style: bold; margin-bottom: 1; }
    .page .about, .page .hint { color: $quiet; margin-bottom: 1; }
    .page .hint { margin: 1 0 0 0; }
    .page OptionList { height: auto; max-height: 16; border: none; background: $surface; padding: 0; }
    .page OptionList:focus { background-tint: $foreground 0%; }
    .page OptionList > .option-list--option { padding: 0 1; background: $surface; }
    .tall { height: 90%; }
    """
    BINDINGS = [
        Binding("f1", "help", _("Help")),
        Binding("ctrl+n", "new", _("New"), priority=True),
        Binding("f2", "chats", _("Conversations")),
        Binding("f3", "setup", _("Settings")),
        Binding("f4", "extensions", _("Extensions")),
        Binding("f5", "whole", show=False),
        Binding("f6", "options", show=False, priority=True),      # named in the line at the top: the one at the bottom is full
        Binding("ctrl+o", "file", show=False, priority=True),
        Binding("ctrl+q", "quit", _("Quit"), priority=True),
        Binding("escape", "stop", show=False),
        Binding("pageup", "page(-1)", show=False, priority=True),
        Binding("pagedown", "page(1)", show=False, priority=True),
    ]
    crew_class = Crew              # a test gives another

    def __init__(self, question="", last=False):
        super().__init__()
        look = colours()
        self.register_theme(look)
        code, link = f"{look.secondary} on {look.panel}", f"underline {look.secondary}"
        self.console.push_theme(Styles({"markdown.code": code, "markdown.link": link, "markdown.link_url": link, "markdown.item.bullet": look.primary,
                                        "markdown.item.number": look.primary, "markdown.h1.border": look.primary, "markdown.block_quote": look.foreground}))
        self.theme = "lychee"
        self.question, self.last = question, last
        self.dirty, self.fresh = set(), False
        self.asked_password = self.asked_key = False

    def compose(self):
        yield Static(id="top")
        with View(id="talk"):
            yield Static(Text(_("What can Pit Crew do for you?") + "\n\n" + _("Ask something, or let it work with the files in your folder. It asks before it changes a file or runs a command.")), id="empty")
        yield Static(id="state")
        yield May()
        yield Box(id="box", show_line_numbers=False, tab_behavior="focus")
        yield Footer(show_command_palette=False)

    def on_mount(self):
        self.box, self.may, self.view = self.query_one("#box"), self.query_one("#may"), self.query_one("#talk")
        self.box.highlight_cursor_line = False
        self.box.border_title = _("Type your question")
        self.box.border_subtitle = _("Enter: send · Ctrl+J: new line · Ctrl+O: add a file · Esc: stop")
        self.box.focus()
        self.crew = self.crew_class(self)
        self.crew.changed.connect(self.look)
        self.crew.failed.connect(lambda text: self.say(text, "error"))
        self.crew.done.connect(self.say)
        self.crew.start()

    def on_later(self, message):
        message.work()

    def say(self, text, kind="information"):
        self.notify(escape(shown(text)), severity=kind, timeout=8)

    # ---- drawing --------------------------------------------------------------------------

    def draw(self, n):
        """Row n is new or different; None: the conversation is empty. All at once, a moment later."""
        if not self.dirty and not self.fresh:
            self.call_later(self.drawn)
        if n is None:
            self.fresh = True
            self.dirty.clear()
        else:
            self.dirty.add(n)

    async def drawn(self):
        dirty, fresh, self.dirty, self.fresh = self.dirty, self.fresh, set(), False
        rows = self.crew.talk.rows
        if fresh:
            await self.view.query(Row).remove()
            self.view.follow = True
        there = list(self.view.query(Row))
        for n in sorted(n for n in dirty if n < len(there)):
            there[n].show(rows[n])
        self.query_one("#empty").display = not rows
        if len(rows) > len(there):
            await self.view.mount_all([Row(row) for row in rows[len(there):]])

    def look(self):
        """Something else changed: what it is doing, a question for permission, the choices."""
        crew = self.crew
        internet = {"off": _("Internet off"), "on": _("Internet on")}.get(crew._mine.get("internet"), "")
        self.query_one("#top").update(Text(" · ".join(x for x in ("Pit Crew", self.model_name(), internet, "F6: " + _("Options"), shown(short(crew._folder))) if x), no_wrap=True, overflow="ellipsis"))
        added = ", ".join(shown(f["name"]) for f in crew._files)
        self.box.border_title = escape(_("With your question: %s") % added if added else _("Type your question"))
        ask = crew._asks[0] if crew._asks else None
        self.may.ask(ask)
        self.box.display = not ask
        (self.may if ask else self.box).focus()
        text = {"starting": _("One moment…"), "opening": _("One moment…"), "checking": _("Checking…"), "stopping": _("Stopping…"),
                "answering": _("Pit Crew is thinking…") if crew._thinks else _("Pit Crew is busy…")}.get(crew._busy, "")
        wrong = not text and bool(crew._problem)
        if ask:
            text = _("Pit Crew asks for permission")
        state = self.query_one("#state")
        state.update(Text(shown(crew._problem) if wrong else text))
        state.set_class(wrong, "wrong")
        if crew._busy:
            return
        if crew.locked and not self.asked_password:
            self.asked_password = True
            self.unlock()
        elif crew._has and not crew.locked and not crew._has.get(crew._provider) and not self.asked_key:
            self.asked_key = True
            if not crew._problem:
                self.action_setup()
        elif crew._engine and (self.last or self.question):
            if self.last and crew._chats:
                self.last = False
                crew.open(crew._chats[0]["id"])
                return
            self.last = False
            question, self.question = self.question, ""
            if question:
                crew.ask(question)

    def model_name(self):
        now = self.crew.modelNow()
        return shown(next((m[1] for m in self.crew._models.get(self.crew._provider, []) if m[0] == now), now))

    # ---- the keyring ------------------------------------------------------------------------

    def unlock(self, about=""):
        def typed(password):
            if password is None:
                return
            try:
                good = self.crew.ring().unlock(password)
            except KeyringError as error:
                self.say(self.crew.words_for(str(error)), "error")
                return
            if good:
                self.asked_password = False
                self.crew.start()
            else:
                self.unlock(_("That password is not right."))
        self.push_screen(Fill(_("The keyring of this Pi is locked"), "\n\n".join(x for x in (about, _("Your key is in it. Type the password of your keyring: usually the one you log in with.")) if x), secret=True), typed)

    # ---- the keys --------------------------------------------------------------------------------

    def free(self):
        """Nothing in front of the conversation, and nothing going on."""
        if len(self.screen_stack) > 1:
            return False
        if self.crew._busy:
            self.say(_("Pit Crew is busy…"))
            return False
        return True

    def send(self):
        if self.crew.ask(self.box.text):
            self.view.follow = True
            self.box.clear()

    def on_text_area_changed(self, _event):
        self.call_after_refresh(self.box.fit)

    def action_page(self, way):
        if len(self.screen_stack) > 1 or self.focused is self.may:
            raise SkipAction()
        if int(way) < 0:
            self.view.follow = False
            self.view.scroll_page_up(animate=False)
        else:
            self.view.scroll_page_down(animate=False)

    def action_whole(self):
        Row.all_whole = not Row.all_whole
        for row in self.view.query(Row):
            row.show(row.row)

    def action_stop(self):
        self.crew.stop()

    def action_help_quit(self):       # Ctrl+C
        if self.crew._busy == "answering":
            self.crew.stop()
        else:
            self.say(_("Press Ctrl+Q to quit."))

    def action_new(self):
        if self.free():
            self.crew.newChat()

    def action_help(self):
        if len(self.screen_stack) == 1:
            self.push_screen(Read(help_text()))

    def action_chats(self):
        if not self.free():
            return
        crew = self.crew

        def chosen(answer):
            if answer and answer[0] == "choose":
                crew.open(answer[1])
            elif answer:
                self.ask_delete(answer[1])
        self.push_screen(Choose(_("Conversations"), [(c["id"], f"{shown(c['title'])}  ·  {c['when']}") for c in crew._chats], crew._current,
                                _("Enter: open · Delete: delete · Esc: back") if crew._chats else _("There are no conversations yet."), delete=True), chosen)

    def ask_delete(self, chat):
        def sure(answer):
            if answer == ("choose", True):
                self.crew.remove(chat)
        title = next((c["title"] for c in self.crew._chats if c["id"] == chat), "")
        self.push_screen(Choose(_("Delete this conversation?"), [(False, _("Cancel")), (True, _("Delete"))],
                                about=shown(title) + "\n" + _("This cannot be undone. The files in your folder stay.")), sure)

    def action_extensions(self):
        if not self.free():
            return
        every = self.crew._addons.every()

        def chosen(answer):
            if not answer:
                return
            if window_open():         # it keeps the list too, and would write its own over this one
                self.say(_("The window of Pit Crew is open. Turn extensions on and off there."), "warning")
                return
            self.crew._addons.turn(answer[1])
        self.push_screen(Choose(_("Extensions"), [(a["id"], ("[x] " if a["on"] else "[ ] ") + shown(a["name"])) for a in every],
                                hint=_("Enter: turn on or off · Esc: back") if every else "",
                                about=_("You add and change extensions in the window of Pit Crew.")), chosen)

    # ---- what counts for this conversation, and files with the question ------------------------------

    def action_options(self):
        crew = self.crew
        if not self.free():
            return
        if not crew._has.get(crew._provider):
            self.action_setup()
            return
        mine = crew._mine
        rows = [("model", _("Model"), self.model_name()), ("internet", _("Internet"), self.internets()[mine.get("internet", "extensions")])]
        if not crew._engine or not crew._engine.efforts or len(crew._engine.efforts) > 1:
            rows += [("effort", _("Thinking"), self.efforts()[mine.get("effort", "")])]
        every = crew._addons.every()
        if every:
            rows += [("addons", _("Extensions"), ", ".join(shown(a["name"]) for a in crew._taking_part()) or "–")]
        rows += [("file", _("Add a file…"), "")]
        rows += [(n, _("Do not add %1").replace("%1", shown(f["name"])), "") for n, f in enumerate(crew._files)]

        def chosen(answer):
            if answer and isinstance(answer[1], int):
                crew.dropFile(answer[1])
            elif answer:
                {"file": self.action_file}.get(answer[1], getattr(self, "here_" + answer[1], None))()
        self.push_screen(Choose(_("Options of this conversation"), [(what, name + (": " + value if value else "")) for what, name, value in rows],
                                about=_("These choices count for this conversation only. A new conversation begins with the standard ones.")), chosen)

    @staticmethod
    def internets():
        return {"off": _("Off"), "extensions": _("Only extensions"), "on": _("On")}

    @staticmethod
    def efforts():
        return {"low": _("Short"), "": _("Standard"), "high": _("Long")}

    def here_model(self):
        crew = self.crew
        self.push_screen(Choose(_("Model"), [(m[0], shown(m[1])) for m in crew._models.get(crew._provider, [])], crew.modelNow()),
                         lambda answer: answer and crew.chatModel(answer[1]))

    def here_internet(self):
        names = self.internets()
        self.push_screen(Choose(_("Internet"), list(names.items()), self.crew._mine.get("internet", "extensions"), hint="\n".join((
            names["off"] + ": " + _("Nothing in this conversation can use the internet, extensions neither. An extension with a web address does not take part. Only your questions still go to the provider of the model."),
            names["extensions"] + ": " + _("Pit Crew itself has no internet. An extension has it only where you allowed it."),
            names["on"] + ": " + _("Commands of Pit Crew can use the internet and your home network, and extensions where you allowed it.")
            + " " + _("What Pit Crew can read, a command could send to the internet. So look closely at what it asks before you allow it.")))),
                         lambda answer: answer and self.crew.chatInternet(answer[1]))

    def here_effort(self):
        self.push_screen(Choose(_("Thinking"), list(self.efforts().items()), self.crew._mine.get("effort", ""),
                                about=_("Thinking longer helps with difficult questions, but it takes more time and can cost more. Not every model can choose.")),
                         lambda answer: answer and self.crew.chatEffort(answer[1]))

    def here_addons(self):
        on = [a["id"] for a in self.crew._taking_part()]
        self.push_screen(Choose(_("Extensions"), [(a["id"], ("[x] " if a["id"] in on else "[ ] ") + shown(a["name"])) for a in self.crew._addons.every()],
                                hint=_("Enter: turn on or off · Esc: back")),
                         lambda answer: answer and self.crew.chatAddon(answer[1], answer[1] not in on))

    def action_file(self):
        if len(self.screen_stack) > 1:
            raise SkipAction()
        if self.crew._busy != "answering" and not self.free():
            return

        def typed(path):
            if path and self.crew.addFile(typed_path(path)) and self.crew.blind() and self.crew._files[-1]["picture"]:
                self.say(_("This model cannot look at pictures."), "warning")
        self.push_screen(Fill(_("Add a file…"), _("Type where the file is, or drag it into this window. Pit Crew gets that file only, and cannot change it.")), typed)

    # ---- key, model and folder ----------------------------------------------------------------------

    def action_setup(self):
        if not self.free():
            return
        crew = self.crew
        has = bool(crew._has.get(crew._provider))
        rows = [("provider", _("Provider"), NAMES[crew._provider]), ("key", _("Key"), _("In the keyring") if has else _("There is no key yet."))]
        if has:
            rows += [("model", _("Model"), shown(crew._model.get(crew._provider, "")))]
        rows += [("folder", _("Folder"), shown(short(crew._folder)))]
        if has:
            rows += [("remove", _("Remove the key"), "")]
        self.push_screen(Choose(_("Key, model and folder"), [(what, name + (": " + value if value else "")) for what, name, value in rows], "" if has else "key",
                                about="" if has else _("Pit Crew works with a model on the internet. For that you need a key: a long code that you make on the website of the provider.")),
                         lambda answer: answer and getattr(self, "set_" + answer[1])())

    def set_provider(self):
        self.push_screen(Choose(_("Provider"), list(NAMES.items()), self.crew._provider,
                                about="OpenRouter: " + _("Free, with an account but without a subscription. You get about 50 questions a day, and every step that Pit Crew takes counts as one. Only free models are used, so it never costs money.")
                                + "\n\n" + _("You pay %1 for what you use, also when you have a subscription there. Set a limit for the costs on their website.").replace("%1", "Anthropic / OpenAI")),
                         self.provider_chosen)

    def provider_chosen(self, answer):
        if answer:
            self.asked_key = False
            self.crew.chooseProvider(answer[1])

    def set_key(self):
        name = NAMES[self.crew._provider]
        self.push_screen(Fill(_("Paste your key of %1 here").replace("%1", name),
                              _("You make a key on this page: %s") % KEY_PAGES[self.crew._provider] + "\n\n"
                              + _("Your questions and the files it reads are sent to %1. Do not use it for passwords or for things of others that are private. An answer can be wrong, so check what matters.").replace("%1", name),
                              secret=True), lambda key: key and self.crew.saveKey(key))

    def set_model(self):
        crew = self.crew
        self.push_screen(Choose(_("Model"), [(m[0], shown(m[1])) for m in crew._models.get(crew._provider, [])], crew._model.get(crew._provider),
                                about=_("A smaller model is faster and uses less; a larger one is better at difficult tasks.")),
                         lambda answer: answer and crew.chooseModel(answer[1]))

    def set_folder(self):
        self.push_screen(Fill(_("Folder for Pit Crew"), _("Pit Crew can only see and change the files in this folder. Keep a copy of files you cannot miss."),
                              short(self.crew._folder)), lambda path: path and self.crew.useFolder(os.path.expanduser(path.strip())))

    def set_remove(self):
        self.asked_key = True
        self.crew.removeKey()


def main():
    parser = argparse.ArgumentParser(prog="pitcrew", description=_("Pit Crew in the terminal, with the same conversations, model and extensions as the window."))
    parser.add_argument("-c", "--continue", dest="last", action="store_true", help=_("go on with your last conversation"))
    parser.add_argument("question", nargs="*", help=_("a question to begin with"))
    chosen = parser.parse_args()
    if not (sys.stdin.isatty() and sys.stdout.isatty()):
        sys.exit(_("This command only works in a terminal."))
    try:
        locale.setlocale(locale.LC_ALL, "")
    except locale.Error:
        pass
    app = PitCrew(" ".join(chosen.question), chosen.last)

    def gone(*_what):
        """The connection or the terminal is gone: nothing may stay behind."""
        if getattr(app, "crew", None):
            app.crew.close()
        os._exit(1)
    signal.signal(signal.SIGHUP, gone)
    signal.signal(signal.SIGTERM, gone)
    app.run()
    if getattr(app, "crew", None):
        app.crew.close()
    return app.return_code or 0


if __name__ == "__main__":
    sys.exit(main())
