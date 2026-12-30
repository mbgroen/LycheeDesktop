"""Whether the real Mail and Calendar have the accounts that page.py added. For tools/accounts-test.sh."""
import os
import sqlite3
import subprocess
import sys
import time
from pathlib import Path

import gi
gi.require_version("EDataServer", "1.2")
gi.require_version("ECal", "2.0")
from gi.repository import ECal, EDataServer, GLib  # noqa: E402

bad = 0


def check(what, good, info=""):
    global bad
    print("ok  " if good else "FAIL", what, "" if good else info, flush=True)
    bad += not good


def until(good, seconds):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        while GLib.MainContext.default().iteration(False):
            pass
        if good():
            return True
        time.sleep(0.2)
    return False


# Calendar shows the calendars of Evolution Data Server
registry = EDataServer.SourceRegistry.new_sync(None)


def calendars():
    found = {}
    for s in registry.list_sources(EDataServer.SOURCE_EXTENSION_CALENDAR):
        parent = registry.ref_source(s.get_parent() or "")
        if s.get_display_name().startswith("Home of"):
            found[parent.get_display_name()] = s
    return found


names = {"bea@icloud.com", "only@icloud.com", "anna@cloud.example.test", "anna@calendar.example.test"}
until(lambda: names <= set(calendars()), 30)
check("Calendar has the calendars of iCloud, Nextcloud and the other one", names <= set(calendars()), sorted(calendars()))
for name, source in sorted(calendars().items()):
    try:
        client = ECal.Client.connect_sync(source, ECal.ClientSourceType.EVENTS, 10, None)

        def events():
            return [e.get_summary().get_value() for e in client.get_object_list_as_comps_sync("#t", None)[1]]
        check(f"… with the appointments of {name}", until(lambda: "Lunch with Carl" in events(), 15), events())
    except GLib.Error as e:
        check(f"… with the appointments of {name}", False, e.message)

# Mail
mail = subprocess.Popen(["geary"], stdout=open("/tmp/geary.log", "w"), stderr=subprocess.STDOUT)
data = Path.home() / ".local/share/geary"


def subjects():
    found = {}
    for path in data.glob("goa_*/geary.db"):
        try:
            with sqlite3.connect(f"file:{path}?mode=ro", uri=True) as db:
                found[path.parent.name] = [(r[0] or "").strip() for r in db.execute("SELECT subject FROM MessageTable")]
        except sqlite3.Error:
            pass
    return found


until(lambda: sum("Hello from the pretend server" in s for s in subjects().values()) >= 2, 40)
check("Mail has read the mail of both accounts by itself", sum("Hello from the pretend server" in s for s in subjects().values()) >= 2,
      f"{subjects()}\n{Path('/tmp/geary.log').read_text()[-1500:]}")
check("… and has all three", len(list(data.glob("goa_*"))) == 3 or len(list((Path.home() / ".config/geary").glob("goa_*"))) == 3, os.listdir(Path.home() / ".config/geary"))
if os.environ.get("SHOT"):
    subprocess.run(["grim", os.environ["SHOT"] + "/geary.png"])
mail.terminate()
rss = {n: int(subprocess.run(f"ps -C {n} -o rss=", shell=True, capture_output=True, text=True).stdout.split()[0]) // 1024 for n in ("goa-daemon",)}
print("note goa-daemon uses", rss["goa-daemon"], "MB")
sys.exit(bool(bad))
