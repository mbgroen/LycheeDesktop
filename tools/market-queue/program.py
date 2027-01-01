"""The queue itself, with pretend commands: see tools/market-queue-test.sh."""
import fcntl
import os
import signal
import subprocess
import sys
import time
from pathlib import Path

code = Path(sys.argv[1])
sys.path[:0] = [str(code / "test"), str(code / "apps/market")]
from common import T, asked, check, clean, failed, go, lines, until  # noqa: E402

os.environ["LYCHEE_LOCKS"] = str(T / "aptlock")
(T / "aptlock").touch()
(T / "installed").write_text("old-app 1.0 installed\n")
import jobs  # noqa: E402

slow = T / "slow"
add = lambda package, action="install", **more: jobs.add(kind="apt", action=action, package=package, name=package.title(), **more)
stand = lambda: [(j["package"], j["state"]) for j in jobs.read()["jobs"]]
number = lambda package: next(j["id"] for j in jobs.read()["jobs"] if j["package"] == package)
ended = lambda: subprocess.run(["pgrep", "-f", f"{code}/apps/market/jobs.py run"], capture_output=True).returncode != 0      # also the notification is sent
ready = lambda: until(lambda: ended() and not any(j["state"] != "failed" for j in jobs.read()["jobs"]))

print("-- one after another")
slow.touch()
for package in ("one", "bad-two", "three", "four"):
    add(package)
add("old-app", "remove", tidy=True)
check("the first is busy", until(lambda: stand()[:1] == [("one", "running")]))
check("the others wait", stand()[1:], [(p, "waiting") for p in ("bad-two", "three", "four", "old-app")])
check("how far it is", until(lambda: jobs.read()["jobs"][0]["progress"] == 40))
add("three")
check("the same one twice: once", [p for p, _s in stand()].count("three"), 1)
for _i in range(5):
    jobs.start()
jobs.take_out(number("four"))
jobs.take_out(number("one"))
check("taken out, but not what is busy", [p for p, _s in stand()], ["one", "bad-two", "three", "old-app"])
add("three", "remove")
check("removing what waits to be installed takes it out", [p for p, _s in stand()], ["one", "bad-two", "old-app"])
add("three")
check("what is being done, in words", jobs.busy(), "Installing One")
slow.unlink()
check("it ends", ready())
check("nothing started twice, in this order", asked(), [f"start lychee-packages {a}" for a in
      ("install one", "install bad-two", "remove --tidy old-app", "install three")])
check("one at a time", [line.split()[0] for line in lines("asked") if not line.startswith("guard")], ["start", "end"] * 4)
check("the one that failed is kept, with the reason", [(j["package"], j["error"]) for j in jobs.read()["jobs"]],
      [("bad-two", "Unable to locate package bad-two")])
check("one notification, when all is done", lines("told"), ["Market is finished", "Installed: One, Three", "Removed: Old-App", "Did not work: Bad-Two"])
check("the Pi was kept on meanwhile", until(lambda: lines("asked")[-1] == "guard off") and len(asked("guard")), 2)
check("nothing is busy any more", jobs.busy(), "")
add("bad-two", "install")
check("trying again replaces the old one", ready() and stand(), [("bad-two", "failed")])
jobs.take_out(number("bad-two"))
check("clearing it", stand(), [])

print("-- another program is busy with apt")
clean()
lock = open(T / "aptlock", "w")
fcntl.lockf(lock, fcntl.LOCK_EX)
check("its lock is seen by another process", subprocess.run([sys.executable, "-B", "-c", "import sys; sys.path.insert(0, sys.argv[1]); import jobs; print(jobs.Packages.free({}))",
      str(code / "apps/market")], capture_output=True, text=True).stdout.strip(), "False")
add("five")
check("it waits and says so", until(lambda: jobs.read()["hold"]) and stand(), [("five", "waiting")])
time.sleep(1.5)
check("and starts nothing", asked(), [])
check("the Pi is not kept on for that", jobs.busy(), "")
lock.close()
check("after that it goes on", ready() and asked(), ["start lychee-packages install five"])
clean()
(T / "first-busy").touch()
add("six")
check("apt itself says that it is busy: once more", ready() and (asked(), stand()), (["start lychee-packages install six"] * 2, []))
check("without an error", lines("told"), ["Market is finished", "Installed: Six"])

print("-- Market itself is busy, with a file")
clean()
turn = jobs.hold_lock("turn")
add("seven")
time.sleep(1.2)
check("the queue waits its turn", (asked(), jobs.read()["hold"]), ([], True))
turn.close()
check("and then goes on", ready() and asked(), ["start lychee-packages install seven"])

print("-- lists of software, updates and a window that is watched")
clean()
jobs.add(kind="refresh", action="refresh", package="")
check("fetching the lists is no news", ready() and (asked(), lines("told"), asked("guard")), (["start lychee-packages refresh"], [], []))
add("*", "upgrade")
check("all updates", ready() and (asked()[1:], lines("told")), (["start lychee-packages upgrade"], ["Market is finished", "The updates are installed."]))
clean()
watching = jobs.hold_lock("watching", shared=True)
add("eight")
check("no notification while you look at Market", ready() and lines("told"), [])
watching.close()

print("-- broken off, and a newer Lychee")
slow.touch()
clean()
add("nine")
add("ten")
until(lambda: asked() != [])
job = subprocess.run(["pgrep", "-o", "-f", "lychee-packages install nine"], capture_output=True, text=True).stdout.strip()
runner = int(Path(f"/proc/{job}/stat").read_text().rsplit(")", 1)[1].split()[1])       # who started it
os.kill(runner, signal.SIGKILL)
subprocess.run(["pkill", "-f", "lychee-packages install nine"])
check("it is not there any more", until(lambda: not jobs.running()) and jobs.busy(), "")
jobs.start()
check("the job is done again", until(lambda: len(asked()) == 2) and stand(), [("nine", "running"), ("ten", "waiting")])
program = code / "apps/market/jobs.py"
new = program.with_suffix(".new")
new.write_text(program.read_text().replace('KINDS = {"apt": Packages', 'KINDS = {"new": Packages, "apt": Packages'))
os.replace(new, program)         # as dpkg does it
jobs.add(kind="new", action="install", package="eleven", name="Eleven")
slow.unlink()
check("an update replaces the program: the new one goes on", ready() and ([a.split()[-1] for a in asked()], stand()), (["nine", "nine", "ten", "eleven"], []))
check("and still tells it all at once", lines("told"), ["Market is finished", "Installed: Nine, Ten, Eleven"])

print("-- restarting meanwhile")
slow.touch()
clean()
add("twelve")
add("thirteen")
until(lambda: stand()[:1] == [("twelve", "running")])
then = lambda what: subprocess.run([sys.executable, "-B", str(program), "then", what], check=True)
then("reboot")
check("it says what it waits for", lines("told"), ["Installing Twelve", "The Pi restarts as soon as this is finished."])
check("and does not restart yet", asked("systemctl"), [])
go("twelve")
check("then it restarts", until(lambda: asked("systemctl") == ["systemctl reboot"]) and not jobs.running())
check("after letting go, and without the rest", (lines("asked")[-2:], asked()), (["guard off", "systemctl reboot"], ["start lychee-packages install twelve"]))
check("the queue is empty", stand(), [])
clean()
then("logout")
check("with nothing busy: at once", until(lambda: asked("labwc") == ["labwc --exit"]) and lines("told"), [])
turn = jobs.hold_lock("turn")
later = subprocess.Popen([sys.executable, "-B", str(program), "then", "poweroff"])
time.sleep(1.5)
check("Market is busy with a file: later", asked("systemctl"), [])
turn.close()
check("and then", later.wait(5) == 0 and until(lambda: asked("systemctl") == ["systemctl poweroff"]))

sys.exit(1 if failed else 0)
