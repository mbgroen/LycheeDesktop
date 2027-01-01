# Lychee Desktop: notes for Claude

A desktop for Raspberry Pi OS Lite: a Quickshell shell (`shell/`, QML), labwc
session files and root helpers (`session/`), and PySide6 + QML apps (`apps/`:
settings, music, market, backup, drives, camera, photos, pilab, setup, greeter, assistant (Pit Crew, item 20: being made); shared parts in `apps/common`).
The design is in `docs/technical-design.md`; read only the section you need.
"Backlog item N" is in `docs/backlog.md`. When merged, move the item to Done there.

## Working
- Follow `docs/workflow.md`: a `feature/…` or `fix/…` branch from `develop`,
  a pull request to `develop` (squash). `main` builds the package on push.
- Lychee is for the Raspberry Pi only. Code asks what the computer has (GPIO pins, a fan, a backlight, a touchpad), never
  which model: `apps/common/hardware.py` (`computer()` in Python, `Computer` in the
  shell, `computer.has` in Settings, `needs` for a page). Design: `docs/technical-design.md` §2.1.
- Every Lychee app, also one still to be made, supports all the languages of Lychee (the ones in
  `shell/i18n`, and English): its interface texts (`apps/<app>/i18n`), its help (`apps/<app>/help/<language>.md`)
  and its menu entry (`Name[..]`, `Comment[..]`, `Keywords[..]`). Add a new app to the folders in
  `tools/i18n-check.py`, so it checks them. An app is not finished while a language is missing.
- Interface text, help and docs say *Pi* for the device Lychee runs on, never *computer*; *computer* only for another one (a laptop with VNC, the computer that reads the SD card).
- Everything in the repository is in English (code, docs, commits). Chat with
  the user in their language.
- Each finished change raises `packaging/VERSION` and names it in the commit title,
  e.g. "Music: … (0.10.0)". A new feature raises the second number and sets the
  third to 0 (0.9.2 → 0.10.0); only fixes or documentation raise the third
  (0.9.0 → 0.9.1). 1.0.0, the first full release, is of 22 December 2026.
  A new first number (2.0.0) or a release candidate: only when the user says so (`docs/workflow.md`, Versions).

## Design language (the whole project)
The look set in backlog item 12 (0.15.0), renewed as Horizon (item 44, from 2.0.0-rc.9;
its 12 parts are in `docs/backlog.md`), is the design language of Lychee
Desktop. The measure is a Pi 5 with 8 GB: it stays fluid there. Use it for everything new or changed: shell, apps, themes, window
frames, login, lock and Setup. Do not give one part a style of its own; change
the design language only when the user asks, and then everywhere.
- Soft and calm: one theme's colours everywhere, light and dark. Take colours
  from `shell/Theme.qml` and `apps/common/themes.py`, never fixed ones in a page.
- One source: `themes/design.json` (neutral colours, letters, corners, heights, movement). A page uses
  the names (`textBody`, `radiusCard`, `heightControl`, `fast`, `danger`…), never a number of its own;
  `tools/design-test.py` checks that and the contrast (on this Mac, a second). Really needed: end the line with `// own`.
- Buttons are `Btn` and `SmallBtn` (shell: `Btn` with `small`, `quiet`), 40 or 32 high. Movement only with
  `fast`, `normal` and `slow`, which are 0 with *Less motion*.
- One landscape, `shell/Landscape.qml`, wherever a background is needed; plain
  gradients only, nothing dark or large in front.
- Soft shadows (`shell/Shadow.qml`) and coloured icons (`IconTile.qml`, the
  coloured file icons on the desktop).
- Calm windows: always `AppWindow` (`apps/common/qml`), with four round corners; the name of the app only in the title bar, never
  as a heading in the window; the title bar runs from the soft theme colour into the window;
  a list on the left lies on the window and only the page is a card.
- Every text field has `EditMenu {}` (`apps/common/qml`, `shell/`): the right-click menu and the keys for copying and pasting. `tools/copy-paste-test.sh fields` finds one that has not.
- Whatever scrolls has `Basic.ScrollBar.vertical: ScrollLine { flick: … }` (`apps/common/qml`; import Controls `as Basic`, or it hides our own `Switch`): always in sight while there is more.
- Details: `docs/technical-design.md` §3.6 Themes. Reuse the shared parts there
  and in `apps/common/qml` before drawing a new one.

## Documentation (part of every new or changed feature)
A feature is not finished until its documentation is, in the same pull request:
- `README.md` (what users see), `docs/technical-design.md` (how it works, the
  Settings table and helper list) and the state in `docs/backlog.md`, and, when it applies,
  `docs/getting-started.md`, `docs/airplay.md`, `docs/testing-on-the-pi.md`
  (new test scripts).
- Pictures: run `tools/docs-shots.sh` (all of them, or the names that changed).
  Changes to the top bar, Dock or themes change almost every picture: retake all.
  A new page or screen gets its own picture: add its name to `ALL` in the script,
  pretend data to `tools/docs-settings.py`, and the picture to the README.
- Pictures of Market (`market…`, `help-market-…`): with `ON=docker`, never on the Pi; the others on the Pi.
- Look at every new picture before committing: no real Wi-Fi, server or device
  names, addresses or user name. Run it only with a clean working folder, since
  it copies the code that is there.

## Where things are
- Root helpers: `session/lychee-*` (Python or sh), installed to
  `/usr/libexec/lychee`; a new helper goes in the list in `packaging/build.sh`.
  Their sudo rules are `session/<helper>.sudoers` (all joined into one file).
  What only a Pi needs is listed in `packaging/pi.files` and goes in the package `lychee-pi`.
  An app that people may remove is a package of its own: `packaging/app-<folder>.control.in` (what else it needs: technical design §5.1).
  A helper checks every value itself. Never add a password-free sudo rule
  that lets someone become root or an administrator (see `lychee-users`). The one exception the user chose:
  Settings → Advanced can turn sudo's password off, and asks for that password first; so never a rule for `lychee-advanced admin-password never`.
- Apps run a helper through `run_helper` in `apps/common/lychee_app.py`.
- Settings: one class per page in `apps/settings/settings.py`, registered in
  `main()`; the page is `apps/settings/qml/<Page>.qml`, listed with its category, icon and search words in
  `apps/settings/pages.json`, which Compass reads too (texts: `apps/settings/i18n`).
  A piece of a page with a name of its own (Firewall) is under `parts` there, with a `PartHeading { part: "…" }` in the page; `--firewall` and searches go to it.
- Themes: the built-in ones are only in `themes/themes.json`; `apps/common/themes.py` reads and checks
  them (also as a command, as root for the login screen). The theme file is described in `docs/themes.md`.
- Translations: `<part>/i18n/<language>.json` (19 languages, `nl` is the example). Every new text goes into all of them:
  add it at the end, keep the order, and translate the help of the app too (`apps/<app>/help/<language>.md`).
  Check with `python3 tools/i18n-check.py` (must say 0 missing, unused and wrong).

## Testing on the Pi (pi5.lan, user michiel, key ~/.ssh/rsa_michiel)
- `tools/to-pi.sh` copies the repo to `~/lychee` on the Pi; while that folder
  exists the Pi runs it instead of the installed package.
- `tools/settings-nav-test.sh` checks that every Settings page and piece can be reached by mouse,
  keyboard, name and search (15 seconds).
- `tools/hardware-test.py` tests what is found out about the computer (on this Mac); `tools/hardware-shell-test.sh`
  the Dock and quick panel on a pretend Pi 4. `LYCHEE_COMPUTER=pi4` (pi5, pi5-display, pi3, other) pretends, in the shell and apps.
- `tools/settings-shot.sh <page>` screenshots a Settings page off-screen and
  prints only errors and the picture's path (in `shots/`, not committed).
- `tools/look.sh [part…]` pictures almost every screen at once off-screen (light, dark, large letters, German, small screen; `shots/look/sheet.png`)
  and prints the QML warnings; `tools/measure.sh [commit]` compares fluidity, rest and memory with `develop` on the graphics chip of the Pi.
- `tools/drives-test.sh [test|check|crypt|image|parts]` tests ejecting, renaming, formatting, checking, repairing, encrypting, writing images and partitions with the real UDisks on a file that acts as a drive, in a container on this
  Mac (Docker must run; `… real` on the Pi, `… disk <model> <GB>` erases a real, empty USB disk there; sudo: Terminal tab); `tools/drives-pages-test.sh` uses the app Drives with pretend disks, off-screen.
- `tools/usb-test.py` tests *Connect again* of an ejected drive (`session/lychee-usb`, `apps/common/ejected.py`) with a pretend `/sys` on this Mac (half a minute); `tools/usb-again-test.sh` on the Pi with a really ejected drive (sudo: Terminal tab).
- `tools/copy-test.sh` tests copying the system on files that act as disks, in a container on this Mac (Docker must run); `… real` on the Pi, `… disk <model>` really copies the Pi to a USB disk and erases that (sudo: Terminal tab). `tools/boot-pages-test.sh` clicks through the app Backup
  and Settings → Startup and speed and Advanced with a pretend sudo; `tools/bootconfig-test.py` tests config.txt on this Mac.
- `tools/raspi-settings-test.sh` tests what `lychee-system`, `lychee-boot` and `lychee-advanced` change with the real raspi-config (read from the Pi), in a container on this Mac (Docker must run; seconds, no password).
- `tools/panel-test.sh` uses the Dock and the quick panel with a pretend mouse and keyboard, off-screen, on a normal and a small screen (under a minute).
- `tools/accessibility-test.sh [part…]` tests Accessibility off-screen (`motion`: *Less motion*); `… slow` tests slow keys
  (asks for the sudo password: run it in a Terminal tab).
- `tools/update-test.sh` tests updates with pretend commands; `tools/auto-update-test.sh`
  runs a real automatic update (asks for the sudo password).
- `tools/apps-test.sh` checks with apt dry runs that `lychee-desktop`, `lychee-pi` and `lychee-apps` install
  and upgrade with every way to update, without losing anything (under a minute); `… real` updates the Pi for real (sudo: Terminal tab).
- `tools/own-apps-test.sh [case…]` tests that our own apps are packages of their own (updating from 3.26.0, removing, coming back, also on a fresh image, Setup without the internet) and the version of the packages (`packaging/version.sh`) with the real apt,
  in containers on this Mac (Docker must run; half a minute, no password).
- `tools/backup-helper-test.sh` tests the helper of the home folder backup on a file that acts as a disk, in a container on this Mac (Docker must run; no password).
- `tools/share-test.sh` tests sharing folders with the real Samba and a test person
  (asks for the sudo password: run it in a Terminal tab).
- `tools/firewall-test.sh [basic|switches|outside|others]` tests the firewall in containers of its own on this Mac (Docker must run; half a minute, no password).
- `tools/firewall-real.sh` tests the installed firewall on the Pi from this Mac, with SSH and VNC connected, and leaves it as it was; `… look` only looks (after a restart).
- `tools/wifi-test.sh` tests choosing a Wi-Fi network in Settings off-screen with a pretend NetworkManager (`tools/wifi/nm.py`), so the Pi stays connected, and `session/lychee-wifi-join` of the first start (a minute).
- `tools/vpn-test.sh [files|keys|wireguard|openvpn|page|install]` tests VPN connections in containers of its own on this Mac, with a WireGuard
  and an OpenVPN server (Docker must run; a minute, no password). `LYCHEE_VPN=Name` pretends one in the top bar.
- `tools/accounts-test.sh [servers|page|apps|google|look]` tests Online accounts in containers of its own on this Mac, with the real Mail, Calendar, GNOME Online Accounts and keyring
  and pretend providers (Docker must run; a minute, no password). Never with a real account: the user tries those. `SHOT=1 … look`: pictures of Mail with read and unread mails in every theme.
- `tools/imager-list.py` makes and checks the list for Raspberry Pi Imager; `tools/imager-test.sh <image.img.zst>` starts an image in Docker with
  Imager's settings and checks the first start (this Mac, five minutes, 20 GB free; `docker rmi lychee-imager-root` for a new image).
- `tools/airplay-titles-test.sh [part]` tests the titles on an AirPlay receiver (`session/lychee_airplay_titles.py`) and `lychee-airplay` in containers on this Mac
  with pretend receivers, and that their volume is never louder than chosen (`volume`, `stubborn`, `yamaha`); `switch` and `switch-late`: choosing another of two speakers in Music (Docker must run; three minutes); `… long 3600`: an hour. A gap at a moment that Docker stood still (it says so) is not ours.
- `tools/airplay-real-test.sh <name.local>` tests the volume with a real Yamaha, in silence and never above 27 of 161 (the user's limit: below 30); it stops what plays, so ask first.
- `tools/assistant-test.sh [chat|escape|folders|words|addon|address|file|files|options|terminal|network|keys]` tests the engine of the assistant (`apps/assistant`) and its extensions on the Pi with the real goose and a pretend model (half a minute, no key or password); `ON=docker` (Docker must run) also the network of an extension and of a conversation (needs `passt`), Node and `uv`; `terminal` uses `pitcrew` with pretend keys, also beside the window and over a broken connection; `OWN="a.mcpb b.mcpb" … own` starts real extension files without the network. `escape` must stay good: goose only runs behind `fence.py`, and the key only passes `gate.py`.
  Another goose: `packaging/goose.json`, then this test. `~/.cache/lychee-test` on the Pi holds goose and Textual for it.
- `tools/assistant-window-test.sh [talk|faults|flow|options|extensions|file|start|look-…]` uses the window of Pit Crew with the real goose, a pretend model and pretend keys (half a minute; `tools/look.sh pc…`: pictures). Never with a real key: the user tries those.
- `tools/camera-test.sh [part…]` uses Camera Studio off-screen with a pretend camera (`flat`: a camera module, `pi_camera.py`; 20 seconds; `ON=docker`: all but `sound`); `tools/camera-measure.sh` measures recording on the Pi
  (a minute, one after another: run nothing else there). `tools/camera-real-test.sh` uses the real USB camera in the Pi (a minute, only numbers; close the app there first). Videos are written by GStreamer, never by Qt's recorder (too heavy for a Pi).
- `tools/photos-test.sh [part…]` uses Photos off-screen with pretend photos, videos and devices (20 seconds with `ON=docker`; `many`: 6000 photos, how fluid). Never with the user's real photos: `tools/photos/pretend.py` only starts with a HOME in /tmp.
- `tools/market-queue-test.sh [program|window]` tests the queue of Market (`apps/market/jobs.py`) with pretend commands, off-screen (half a minute; also `ON=docker`); `… apt` with the real apt in a container on this Mac (Docker must run; half a minute, no password).
  Every test that starts Market sets `LYCHEE_TEST=1`: then the queue never uses the real sudo (a test once removed Photos from the Pi).
- `tools/market-test.sh` uses Market with the keyboard and a screen reader, off-screen; installing is only noted (half a minute).
- `tools/market-file-test.sh` tests installing a .deb with the real apt and sudo in a container on this Mac (Docker must run; seconds, no password); `… page` uses the page *From a file*
  off-screen with a pretend sudo (half a minute; also `ON=docker`). `lychee-packages file` must never get a sudo rule without a password.
- `tools/market-sources-test.sh` tests the sources of software (`lychee-packages source`, `sources.py`) with a signed source of its own in a container on this Mac (Docker must run; seconds, no password); `… page` uses the page
  off-screen with a pretend sudo (also `ON=docker`). `lychee-packages source` must never get a sudo rule without a password.
- `tools/flathub-test.sh [window|real]` tests the apps from Flathub in a container on this Mac (`window`: Market with a choice between two sources, `ON=docker`; half a minute); `tools/twins-test.py` which apps of apt and Flathub are the same one (this Mac, a second).
- `tools/market-start.sh [commit]` measures the start of Market (window and apps) off-screen on the Pi, also of that commit.
- `tools/copy-paste-test.sh [part…]` tests copying and pasting by menu and keys in every app and the shell, between programs and over VNC, with a pretend mouse and keyboard, each part with a clipboard of its own (a minute, also `ON=docker`; `office`: Chromium and LibreOffice, on the Pi; `CODE=<folder>`: older code).
- `tools/keyboard-test.sh` uses Music, Pi Lab and the calendar with the keyboard only, off-screen.
- `tools/music-test.sh [part…]` tests the player of Music with a PipeWire of its own and a pretend speaker, also when it hangs, and playing again after a pause on a pretend AirPlay speaker (`again`) and its volume in Music and the bar (`volume`; a minute, no sound).
- `tools/close-test.sh` checks that every app really ends when its window closes;
  `… load` measures how busy Music is. New apps end with `run_app` (`lychee_app.py`).
- `tools/overlay-test.sh` tests the overlay file system (Performance) without a restart or password;
  `tools/overlay-restart-test.sh on` and then `off` does it for real (restarts the Pi, asks for the
  sudo password: ask the user first, run it in a Terminal tab).
- `tools/docs-shots.sh` retakes every picture of the documentation (`DOCS_LANGUAGE=de_DE`: in that language, to check it, into `shots/de_DE/`), off-screen
  with pretend data (see Documentation above).
- `tools/help-test.sh` tests the help of every app; a new page in an app needs a
  topic in `apps/<app>/help/*.md` (pictures: `tools/docs-shots.sh help-pictures`).
- `tools/gtk-test.sh [all]` measures whether texts can be read in GTK 3 apps (message bars, Mail's list) in every theme, off-screen (half a minute, also `ON=docker`; `CODE=<folder>`: older code).
  The GTK 3 of Raspberry Pi OS leaves out `font-weight`: ask for `Inter SemiBold` in `gtk.css`.
- `tools/open-with-test.sh` tests which app opens a text and an RTF file, with and without LibreOffice (seconds, also `ON=docker`).
- `tools/themes-test.sh` tests own themes (half a minute; `files`: only the theme files, on this Mac).
- `tools/netname-test.py` tests by which name others find the Pi (`apps/common/netname.py`: `pi5.lan` or `pi5.local`; this Mac, a second). Show that name, never a fixed `.local`.
- `tools/sun-test.py` tests the times of sunrise and sunset (`apps/common/sun.py`; this Mac, a second).
- `tools/daynight-test.sh [part…]` tests that *Automatic* changes the desktop, apps and login screen by itself at sunset and sunrise, with a pretend clock
  (`tools/daynight/clock.c`) in the container on this Mac (`tools/docker.sh start` first; under a minute).
- `tools/dock-numbers-test.sh [notes|own|mail|look]` tests the numbers in the Dock (`shell/Badges.qml`) off-screen with pretend apps and mailboxes (a minute, also `ON=docker`);
  `tools/accounts-test.sh look` with the real Geary. Never read the user's mail.
- `tools/wastebasket-test.sh` checks off-screen that the Wastebasket shows when it is full.
- `tools/keyring-test.sh` checks off-screen that Mail starts at a first and a later login (half a minute).
- `tools/desktop-icons-test.sh` tests placing the desktop icons: the places on this Mac
  (`desktop-layout-test.js`), then dragging with a pretend mouse off-screen on the Pi.
- `tools/files-test.sh` tests Files (Nemo) off-screen (half a minute); where Nemo is not installed it is unpacked for the test. Keys in it with `wtype` are untested: let the user try them.
- `tools/app-icons-test.sh` installs a pretend app while the shell runs, off-screen on the Pi: its icon must show at once.
- `tools/terminal-test.py` tests the colours of the Terminal and the Chromium look of a new profile (this Mac); `tools/look.sh fc…` pictures Files, Chromium and the Terminal.
- `tools/keys-test.sh` tests the media keys and touchpad settings off-screen (`ON=docker`: also the key bindings, with `wtype`).
- `tools/windows-test.sh [snap|desktop|resize|resize-app]` tests the shortcuts for windows (halves, quarters, Show the desktop) and pulling at their edges off-screen, the same on labwc 0.8.3 (`ON=docker`) and 0.20 (the Pi, which borrows `wtype` from the container: Docker must run).
- `tools/formats-test.sh` pictures the clock (24/12 hours) and first day of the week everywhere, off-screen.
- `tools/login-test.sh [setup]` uses the login screen (one, three and many people, light and dark) and Setup off-screen, with pretend
  keys and clicks (a minute; pictures in `shots/login/`). Both and the lock screen in `tools/look.sh`: `setup-small`, `de-login-small-big`, `lock-hc`…
- `tools/switch-test.sh [there|sound|safe|asked|automatic|vnc|remove|name]` tests Switch person (`shell/Seat.qml`) with two people and the real LightDM, logind and VNC in virtual machines on this Mac
  (Docker must run, QEMU installed; a minute and a half, no password; `build` after a change in `packaging/`); `tools/people-test.py` who counts as logged in. Restart or turn off in an app: `restart_pi()` of `apps/common/people.py`, which warns first.
- `tools/screens-test.py` tests choosing and keeping the arrangement of screens (`apps/common/screens.py`) on this Mac; `ON=docker tools/screens-test.sh [part…]`
  plugs pretend screens in and out of labwc. Docker's default 64 MB of shared memory crashes labwc with several screens; `tools/docker.sh` gives 1 GB.
- `ON=docker tools/<test>` runs an off-screen test in a container on this Mac (`tools/docker.sh start` first), when the Pi is in use; `DOCKER_PORT=2223` before both: a container of your own.
- `tools/power-test.sh` checks notifications, lock, idle and the power button
  off-screen; `tools/blank-test.sh` that a screen turned off comes back (never run
  `wlr-randr --output NOOP-1 --off` on the desktop: it ends the session).
- Headless tests run in their own `dbus-run-session`, HOME and runtime folder,
  never on the user's real session bus (a test once emptied the real Wastebasket).
- `sudo` on the Pi asks for a password. Claude never types it: run a script in
  a Terminal tab with `run_in_terminal` and let the user type it there.
- A new SSH host key usually means a fresh install; ask before accepting it.
- Check QML with `qmllint <file>` (exit 0) and Python with `python3 -m py_compile`.

## Saving tokens
- Send command output through `tail`, `grep` or `head`; send noisy logs
  (dbus, portals, labwc) to /dev/null. Read files in parts, not whole.
- `.claude/worktrees` holds copies of the repo: leave it out of searches.
- Repeated test steps become a script in `tools/`, not a one-off.
