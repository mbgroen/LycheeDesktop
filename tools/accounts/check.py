"""What finding and trying servers does with pretend providers (accountcheck.py). For tools/accounts-test.sh."""
import subprocess
import sys
import time

sys.path[:0] = ["/src/apps/settings", "/src/apps/common"]
import accountcheck as a  # noqa: E402

PASSWORD = "pass wörd 1"
bad = 0


def check(what, good, info=""):
    global bad
    print("ok  " if good else "FAIL", what, "" if good else info)
    bad += not good


def says(what, words, kind, job, *args):
    try:
        out = job(*args)
        check(what, False, f"no problem, but {out}")
    except a.Problem as e:
        check(what, type(e) is kind and words in str(e) and PASSWORD not in str(e), f"{type(e).__name__}: {e}")


imap, smtp = a.find_mail("anna@example.test")
check("the provider's own list: secure IMAP, no POP or plain", (imap.host, imap.port, imap.security, smtp.port, smtp.security)
      == ("imap.example.test", 993, "ssl", 587, "starttls"), (imap, smtp))
check("mail, a password with a space and an accent", a.try_mail(imap, smtp, "anna@example.test", PASSWORD) in ("plain", "login"))
says("a wrong password", "does not accept", a.Refused, a.try_mail, imap, smtp, "anna@example.test", "wrong")
imap, smtp = a.find_mail("anna@guess.test")
check("no list: the usual names", (imap.host, smtp.host, smtp.port) == ("imap.guess.test", "smtp.guess.test", 465), (imap, smtp))
says("servers that are not there", "not found", a.NotFound, a.find_mail, "x@nothing.test")
says("Google", "choose Google", a.Problem, a.find_mail, "x@gmail.com")
says("iCloud", "choose iCloud", a.Problem, a.find_mail, "x@me.com")
says("Microsoft", "Microsoft", a.Problem, a.find_mail, "x@hotmail.com")
real, a.mail_hosts = a.mail_hosts, lambda _d: ["l.google.com", "google.com"]
says("an own domain at Google", "at Google", a.Problem, a.find_mail, "x@company.test")
a.mail_hosts = lambda _d: ["example.test"]
seen = open("/run/pretend/seen").read()
check("only the domain is looked up, never the address, and first at the provider", "anna@" not in seen and "autoconfig.thunderbird.net/v1.1/guess.test" in seen
      and "autoconfig.thunderbird.net/v1.1/example.test" not in seen, seen[-500:])
says("an own domain at an unknown provider", "not found", a.NotFound, a.find_mail, "x@company.test")
a.mail_hosts = real
for text in ("anna", "anna@", "@example.test", "a b@example.test", "anna@localhost", "a@b@c.test", "a@-x.test"):
    says(f"not an address: {text}", "whole email address", a.Problem, a.split_address, text)
says("a server without encryption", "no secure connection", a.Problem, a.try_smtp, a.Server("plain.example.test", 2525, "starttls", "x"), PASSWORD)
says("a certificate for another name", "not valid", a.Problem, a.try_imap, a.Server("badcert.example.test", 993, "ssl", "x"), PASSWORD)
says("… also with STARTTLS", "not valid", a.Problem, a.try_smtp, a.Server("badcert.example.test", 587, "starttls", "x"), PASSWORD)
says("a server that is off", "cannot be reached", a.Problem, a.try_imap, a.Server("imap.example.test", 994, "ssl", "x"), PASSWORD)

got = a.find_calendar("calendar.example.test", "anna", "cal1")
check("a calendar from only the name of the server", got.startswith("https://calendar.example.test/"), got)
got = a.find_calendar("https://calendar.example.test/anna/", "anna", "cal1")
check("… and from the address of a person", got == "https://calendar.example.test/anna/", got)
says("a calendar with a wrong password", "does not accept", a.Refused, a.find_calendar, "calendar.example.test", "anna", "wrong")
says("a website without calendars", "no calendars", a.Problem, a.find_calendar, "autoconfig.example.test", "anna", "cal1")
says("http is refused", "https://", a.Problem, a.find_calendar, "http://calendar.example.test", "anna", "cal1")
says("a certificate for another name", "not valid", a.Problem, a.find_calendar, "badcert.example.test", "anna", "cal1")
for text in ("", "a b.test", "https://", "x.test/?a=b", "file:///etc/passwd"):
    says(f"not a server: {text!r}", "not the address", a.Problem, a.web_address, text)
for text in ("cloud.example.test", "https://cloud.example.test/", "https://cloud.example.test/index.php/apps/calendar", "https://cloud.example.test/apps/files",
             "https://cloud.example.test/remote.php/dav"):
    check(f"Nextcloud as copied: {text}", a.nextcloud_address(text) == "https://cloud.example.test/", a.nextcloud_address(text))
for name, data in (("no XML", b"hello"), ("empty", b"<a/>"), ("a strange port", b'<c><incomingServer type="imap"><hostname>a.b</hostname><port>x</port>'
                   b"<socketType>SSL</socketType></incomingServer></c>"), ("a strange name", b'<c><incomingServer type="imap"><hostname>a b/../</hostname>'
                   b"<port>1</port><socketType>SSL</socketType></incomingServer></c>")):
    check("a list that is wrong: " + name, a.read_config(data, "a@b.test") is None)
subprocess.run(["ip", "route", "del", "default"], check=True)
end = time.monotonic() + 5
while a.Gio.NetworkMonitor.get_default().get_network_available() and time.monotonic() < end:
    a.GLib.MainContext.default().iteration(False)
says("without a network: a calendar", "no network", a.Problem, a.find_calendar, "calendar.nothing.test", "anna", "cal1")
says("… and finding mail servers", "no network", a.Problem, a.find_mail, "x@nothing.test")
sys.exit(bool(bad))
