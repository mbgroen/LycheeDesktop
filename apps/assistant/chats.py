"""What counts for one conversation, beside what goose keeps of it: the model, access to the
internet, how long it thinks, which extensions take part, and the files that were added.

In ~/.local/share/lychee/assistant/chats.json: {conversation: options}. What is not in the options
is as the choices for all conversations say. No Qt here; the window and the terminal share it."""
import contextlib
import fcntl
import json
import os
import re
import secrets
import shutil
import time

INTERNET = ("off", "extensions", "on")
STANDARD = "extensions"        # only the extensions, where the user allowed that
DAY = 86400


def clean(options):
    """Options as they are used here: someone can have changed the file."""
    options = options if isinstance(options, dict) else {}
    made = {}
    if options.get("internet") in INTERNET and options["internet"] != STANDARD:
        made["internet"] = options["internet"]
    if options.get("effort") in ("", "low", "high"):       # "": back to the standard, after another choice
        made["effort"] = options["effort"]
    if isinstance(options.get("box"), str) and re.fullmatch(r"[0-9a-f]{16}", options["box"]):
        made["box"] = options["box"]
    for name, kind in (("models", str), ("addons", bool)):
        value = options.get(name)
        value = {k: v for k, v in value.items() if isinstance(v, kind)} if isinstance(value, dict) else {}
        if value:
            made[name] = value
    return made


class Chats:
    def __init__(self, state):
        self.path, self.boxes = os.path.join(state, "chats.json"), os.path.join(state, "files")

    def _read(self):
        try:
            with open(self.path) as file:
                saved = json.load(file)
        except (OSError, ValueError):
            return {}
        return saved if isinstance(saved, dict) else {}

    def get(self, chat):
        return clean(self._read().get(chat))

    def set(self, chat, options):
        """options: None when the conversation is gone."""
        os.makedirs(os.path.dirname(self.path), mode=0o700, exist_ok=True)
        # The window and the terminal may both write
        with open(self.path + ".lock", "w") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            saved = self._read()
            saved.pop(chat, None)
            if options := clean(options):
                saved[chat] = options
            with open(os.open(self.path + ".new", os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as file:
                json.dump(saved, file, indent=1)
            os.replace(self.path + ".new", self.path)

    @staticmethod
    def new_box():
        return secrets.token_hex(8)

    def box(self, name):
        """The folder with the files of a conversation."""
        return os.path.join(self.boxes, name)

    def forget(self, chat):
        """The conversation is deleted, and the copies of its files with it."""
        box = self.get(chat).get("box")
        self.set(chat, None)
        if box:
            shutil.rmtree(self.box(box), ignore_errors=True)

    def tidy(self):
        """Copies of a conversation that never came to be."""
        used = {clean(o).get("box") for o in self._read().values()}
        with contextlib.suppress(OSError):
            for name in os.listdir(self.boxes):
                path = self.box(name)
                if name not in used and time.time() - os.stat(path).st_mtime > DAY:
                    shutil.rmtree(path, ignore_errors=True)
