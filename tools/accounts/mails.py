"""Mails for the pictures of tools/accounts-test.sh look: read and unread ones, a conversation, one with pictures from the
internet and one with a part that Mail cannot show. Runs in the container, before Mail starts. Every name is made up."""
import os
import shutil
from pathlib import Path

BOXES = [Path("/run/pretend/mail") / name for name in ("bea", "anna@example.test", "anna@guess.test")]       # Mail opens one of them
for box in BOXES:
    for folder in ("new", "cur", "tmp"):
        (box / folder).mkdir(parents=True, exist_ok=True)
        for old in (box / folder).iterdir():
            old.unlink()
HTML = ('<html><body><h2>News from the garden club</h2><p>The tulips are in flower. <img src="https://pictures.example.test/tulip.png" width="200" height="80"></p>'
        '<p>Come and see them on <a href="https://garden.example.test">Saturday</a>.</p></body></html>')
MAILS = [      # read?, minute, from, subject, text, kind, answer to
    (True, 50, "Garden club <news@garden.example.test>", "News from the garden club", HTML, "text/html", ""),
    (False, 45, "Carl Brown <carl@example.test>", "Lunch on Thursday?", "Shall we have lunch on Thursday, at the usual place?", "text/plain", ""),
    (True, 40, "Anna Smith <anna@example.test>", "The holiday pictures", "Thank you, they are lovely!", "text/plain", ""),
    (False, 35, "Library <desk@library.example.test>", "Your book is ready", "You can collect your book until Friday.", "text/plain", ""),
    (False, 30, "Dora Jones <dora@example.test>", "Choir practice", "We begin half an hour later this week.", "text/plain", ""),
    (False, 29, "Carl Brown <carl@example.test>", "Re: Choir practice", "Fine, see you there.", "text/plain", "<30@example.test>"),
    (True, 20, "Town hall <info@town.example.test>", "Your appointment", "Your appointment is confirmed.", "text/plain", ""),
    (True, 10, "Erik White <erik@example.test>", "Bicycle", "The bicycle is repaired.", "text/plain", ""),
]
for box in BOXES:
    for read, minute, sender, subject, text, kind, answer in MAILS:
        folder, flags = ("cur", ":2,S") if read else ("new", "")
        path = box / folder / f"{minute}.a.b{flags}"
        path.write_text(f"From: {sender}\nTo: Bea <bea@icloud.com>\nSubject: {subject}\nDate: Tue, 29 Dec 2026 10:{minute}:00 +0000\n"
                        f"Message-ID: <{minute}@example.test>\n" + (f"In-Reply-To: {answer}\nReferences: {answer}\n" if answer else "")
                        + f"MIME-Version: 1.0\nContent-Type: {kind}; charset=utf-8\n\n{text}\n")
        shutil.chown(path, "vmail", "vmail")
    for path in (box, *box.iterdir()):
        shutil.chown(path, "vmail", "vmail")
