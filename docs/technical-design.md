# Lychee Desktop — technical design

*Version 1.0 · 22 December 2026 · status: 1.0.0 released, the desktop of Raspberry Pi OS Lite, installable with apt or as an image*

Lychee Desktop is **the desktop for Raspberry Pi OS Lite**, for the Raspberry Pi 4 and newer. It is the only desktop on the Pi, with its own apps and its own settings; it does not sit next to the Raspberry Pi desktop. It is meant for home users and beginners (ease of use) and for makers and hobbyists (tools like Pi Lab). This document describes how we build it: the base, the parts, the structure of the code and the order of the work.

Design and mock-ups: [concept and mock-ups](https://claude.ai/artifact/Sxy8yPUpuwjBitMoq8neu1) (made when the project was still called LycheeOS).

### What changed since version 0.2

The first plan was a distribution of its own, based on Debian. On 16 December 2026 we decided to take **Raspberry Pi OS itself as the base** and make a desktop for it. That is why the name became **Lychee Desktop**. As a result:

- The kernel, firmware, `raspi-config`, updates and Raspberry Pi Connect simply come from Raspberry Pi OS. We do not have to maintain them.
- What we deliver is a Debian package (`lychee-desktop`) from our own package repository. A ready-made image can still come later, but it is no longer the core.
- Parts that needed a distribution of our own are dropped or moved to later: btrfs with restore points, our own `os-release`, our own boot screen.

---

## 1. Principles

1. **A desktop, not an operating system.** Raspberry Pi OS stays underneath and stays Raspberry Pi's. We only build the layer you see: shell, apps and themes.
2. **On Raspberry Pi OS Lite, as the only desktop.** Lychee Desktop is installed on Lite and asks for everything it needs as package dependencies, so we know it works on a clean system. There is no Raspberry Pi desktop next to it and no switching (decided 16 December 2026: two desktops made everything more complicated, like a shared app theme and two Control Centres).
3. **Break nothing in Raspberry Pi OS.** We do not change their files when we can avoid it. Where we must (like the login settings in `lightdm.conf`), we keep it small.
4. **Fluid on a Raspberry Pi 5 with 8 GB.** That is the computer we design and measure for; a Pi 4 may be a little slower.
5. **Everything in Debian packages.** Installing, updating and removing works with `apt`, like the rest of Raspberry Pi OS.

---

## 2. Base

| Part | Choice | Notes |
|---|---|---|
| Operating system | **Raspberry Pi OS Lite (trixie), 64-bit** | Debian 13 with Raspberry Pi's package repository. Lite only: no Raspberry Pi desktop underneath. |
| Compositor | **labwc** (Wayland) | Already in Raspberry Pi OS and tested by the Raspberry Pi team on the Pi 4 and 5. We start it with our own settings. |
| Shell toolkit | **[Quickshell](https://quickshell.org/about)** 0.3 | From Debian **trixie-backports** (official Debian), so we do not build it ourselves. |
| Login | **lightdm** with our own login screen (`apps/greeter`), the Raspberry Pi OS one as fallback | Works; LightDM stays, so raspi-config keeps handling automatic login. |
| Package repository | **signed apt repository on GitHub Pages** | `https://mbgroen.github.io/LycheeDesktop/apt`, built and signed by GitHub Actions on every push to `main` (§5.2). |
| Supported hardware | Pi 4, Pi 400, Pi 5, Pi 500, CM4, CM5 | What Raspberry Pi OS supports. **A Pi 5 with 8 GB is the measure**; a Pi 4 with 4 GB works, a little slower. |

### 2.1 What the computer has

**Ask what the computer has, not which model it is** (1.5.0). `apps/common/hardware.py` is the only place that finds this out, from `/proc/device-tree` and `/sys`; pages, tiles and helpers never look at the model themselves (`tools/hardware-test.py` checks that).

| Who | How it asks |
|---|---|
| The apps (Python) | `computer()["gpio"]` |
| Settings (QML) | `computer.has.gpio`; a page with `needs: "pi"` in `apps/settings/pages.json` is there only on such a computer |
| The shell | `Computer.gpio` (`shell/Computer.qml`), asked again when the quick panel opens and when a screen is plugged in |
| Root helpers | The same file, run or imported from the package. They check for themselves and refuse what cannot be done here |

It tells: the name, which Raspberry Pi and its generation, and whether there are GPIO pins, a bootloader chip, starting from NVMe, analogue video, a backlight, a touchpad, a touch screen and a fan.

What that hides: on a Pi 3 the boot order and bootloader; without a touchpad *Tap to click*; without a touch screen *Always with a touch screen*; without a backlight the brightness; without a fan or power meter those numbers in the quick panel. In a container of the tests, which is no Pi (kind `other`), also Pi Lab and the warnings of Pi health.

`LYCHEE_COMPUTER=pi4` (or `pi5`, `pi5-display`, `pi3`, `other`) pretends to be another computer, for tests. Root does not listen to it.

**Words** (3.2.2). Interface text, translations, help and documentation say *Pi* for the device Lychee runs on, since Lychee is for the Raspberry Pi only (before that, from 1.7.0, they said *computer*). *Computer* stays for another one: the laptop that connects over VNC, or the computer that reads the SD card. In the code the name stays `Computer` (`hardware.py`, `Computer.qml`): it answers what the device has.

---

### Why not KDE Plasma or GNOME?

- There are current reports of **graphics bugs with Plasma 6 under Wayland on the Pi 4 and 5**.
- Plasma and GNOME are heavy for a Pi 4 and hard to change far enough to look like the mock-ups.
- labwc is already in Raspberry Pi OS and is small and stable. We put our own shell on top of it.

---

## 3. Architecture

```
┌──────────────────────────────────────────────────────────────┐
│  Apps:   Settings · Market · Music · Pi Lab · Setup           │  ← our own (Qt 6 / QML)
│          Files · Browser · Terminal · Text editor …           │  ← Raspberry Pi OS apps, in our theme
├──────────────────────────────────────────────────────────────┤
│  Lychee Shell:  top bar pills · Dock · Compass ·             │  ← our own (QML on Quickshell)
│                 quick panel · notifications · lock screen     │
├──────────────────────────────────────────────────────────────┤
│  Themes: Lychee · Blueberry · Kiwi · Orange · Plum           │  ← our own
├──────────────────────────────────────────────────────────────┤
│  Session "Lychee Desktop": labwc with our settings           │  ← our own
├──────────────────────────────────────────────────────────────┤
│  Raspberry Pi OS: kernel, firmware, labwc, lightdm, PipeWire, │  ← Raspberry Pi
│  NetworkManager, BlueZ, raspi-config, wayvnc, apt            │
└──────────────────────────────────────────────────────────────┘
```

### 3.1 Session

A desktop session of its own (`session/`) that starts labwc with our settings and the shell. It does the basics a desktop needs: keyboard layout, mouse pointer, graphics settings, screens (kanshi and `apps/common/screens.py`, §3.6), a screen for VNC when no monitor is connected, and the usual helpers like the password prompt. The login screen runs in a small labwc of its own (`session/greeter`) and shows our own greeter (§3.2).

### 3.2 Lychee Shell

The fixed parts of the desktop, in **QML** on **Quickshell**. Quickshell does the plumbing (panels, system tray, notifications, links to network and sound); we write the design. Quickshell reloads QML files as soon as they change, so changes show at once.

Frosted glass (blur) needs a protocol labwc does not support yet; we use a plain, semi-transparent background. That is also lighter. Depth comes from soft shadows (`shell/Shadow.qml`): rings that get fainter around a panel, since the Pi has no Qt module for effects; a window with a shadow is larger than what it shows and takes the mouse only on the panel itself. High contrast has no shadows.

| Part | What it does | State |
|---|---|---|
| Top bar pills | Logo (opens Compass), date and time with a calendar (a click on a day opens Calendar on that day), status (updates when there are any, temperature, Wi-Fi, sound, notifications) | ✓ |
| Dock | Your apps (`~/.config/lychee/dock`, one app per line; `default` or no file: the standard apps), then the other open apps after a line; a dot for open apps, faint when minimised and wide for the window in front; click brings a window back or minimises it, middle click opens a new one; right click: keep in the Dock or take out, new window, close; drag to reorder; Compass can add an app too, and Settings → Appearance resets it. The Wastebasket can be at the end (`~/.config/lychee/dock-trash`): click opens it in Files, right click empties it, files dropped on it go into it; its picture shows when something is in it, with a badge for how many; the list on the left of Files always has it. At the start a round search button that opens Compass, where typing works at once; the Dock itself never takes the keyboard | ✓ |
| Compass | All apps over the whole screen, with category chips (the same groups as Market, from the apps' freedesktop.org categories, only those with apps). Typing finds apps, pages of Settings, actions, files and folders, and works out sums (§3.6, *Compass*). The keyboard is in its search field as soon as it opens | ✓ |
| Quick panel | The landscape with a greeting; Wi-Fi, Bluetooth, Do not disturb and Dark; the volume; one line about the Pi; notifications; Settings, Lock and Turn off…, and pages one step deeper (§3.6, *The Dock, the top bar and the quick panel*). The choice of output (`Pipewire.preferredDefaultAudioSink`; WirePlumber remembers it), AirPlay speakers (a switch in that list: while `~/.config/lychee/airplay` says `on`, the shell runs `session/lychee-airplay`, which runs a second, client-only `pipewire -c` with `session/pipewire-airplay.conf`; the helper reads its log, because PipeWire 1.4 tells a speaker to start (`RECORD`) only if sound already runs when the speaker is ready: a station that is still buffering stayed silent, so after 0.6 seconds without it the helper suspends that output, and what plays opens it again (with `stream.rules` in which every speaker matches exactly one rule, since two would add it twice: Apple devices get `stream.props = { lychee.airplay = "2" }` and are left out of the list, as in Music (`shell/Audio.qml` tracks the sinks, since a node's properties are only filled in then), each speaker in `~/.config/lychee/airplay-passwords` gets its `raop.password`, and a rule for the rest; it starts again when that file changes) that loads `libpipewire-module-raop-discover` (in `libpipewire-0.3-modules`, found through avahi-daemon), so the user's PipeWire never restarts) | ✓ |
| Notifications | Pop-ups and a list (our own notification service) | ✓ |
| Bluetooth | In the quick panel: on/off, the connected device, and on its page the paired and nearby devices (pair, connect, disconnect, forget). Quickshell talks to BlueZ; a small agent (`session/lychee-bluetooth-agent`) asks for a PIN, a code or a "yes" when a device needs one. A Bluetooth icon in the top bar while a device is connected | ✓ |
| Brightness | A slider in the quick panel, only for a screen with a backlight the Pi controls (the Raspberry Pi touch displays, `/sys/class/backlight`). The udev rule of `brightness-udev` lets the video group write it, so no root is needed. Not for HDMI screens (DDC/CI) | ✓ |
| Media keys | labwc binds the brightness, volume, mute, microphone, media and flight-mode keys (`session/labwc/rc.xml`, also while locked, and held keys repeat) to `qs ipc call keys …`; `shell/MediaKeys.qml` does the work and shows a short picture above the Dock. Brightness in steps of 5% (2% when dark, at least one level), only with a backlight; when the computer has changed it at the key itself (Linux does for an `acpi_video` backlight) the shell only shows it; volume in steps of 5%; media through MPRIS to the player that plays, else the last one (Music tells the desktop through `apps/music/mpris.py`). Flight mode: often the kernel (`rfkill-input`) switches the radios at the key itself, so the shell watches `rfkill event` and only switches Wi-Fi and Bluetooth when nothing changed | ✓ |
| Dark mode | A tile in the quick panel switches between light and dark; Settings → Appearance also has Automatic (dark from sunset to sunrise). Also an action in Compass | ✓ |
| Desktop icons | Simple filled icons in the colour of the theme (`FileIcon.qml`: a folder, the Wastebasket, a sheet with a sign for its kind); the Wastebasket has its lid on when empty and crumpled paper sticking out when something is in it; a long name takes two lines. What is in the desktop folder (`xdg-user-dir DESKTOP`, so `~/Bureaublad` on a Dutch Pi) shows on the background, only on the main screen, in columns from the top-left until an icon is dragged to another place; when they do not fit, the desktop scrolls sideways. From the first drag on, every icon stays where it is (`~/.config/lychee/desktop-icons.json`, by name): icons never cover each other (dropped onto one, it goes right next to it), a selection moves as a whole, a new file takes the first free place of the columns, or the spot where it was asked for (right click → new folder, or a file dropped from another app), and a renamed icon keeps its place. Each place is stored from the nearest edges of the screen, so on a screen of another size an icon keeps its corner; a smaller screen changes only what is shown, never the file (`desktop-layout.js`, `tools/desktop-icons-test.sh`). Right click → *Put the icons back in columns* forgets the places. Folders open in Files, app launchers (`.desktop`) start their app with `gio launch` and show its own icon, other files open with their default app (`xdg-open`) and get an icon after their kind (picture, video, sound, code, archive, other). One click selects, Ctrl+click adds or removes one, Shift+click selects a row, dragging over the empty desktop draws a box, Ctrl+A selects all; a double click or Enter opens, Escape deselects, F2 renames, Delete moves to the Wastebasket. The Wastebasket is an icon on the desktop too, unless `~/.config/lychee/desktop-trash` says `off` (Settings → Appearance): double-click opens it, right click empties it, files dropped on it go into it; its picture changes when it is not empty, also when Files or another app fills or empties it (`Trash.qml` counts `trash:///`, so other drives too, every 3 seconds, once for desktop and Dock); files dropped on a folder icon go into that folder. The mouse wheel scrolls the desktop sideways. Right click on the desktop: new folder, new text file (renamed in place at once), open the desktop folder; on an icon: open, rename, move to the Wastebasket. Files dropped on the desktop are moved there from the same disk and copied from another one (or with Ctrl); an icon dragged away takes its file along (to Files, or the Wastebasket in the Dock). A name that is taken gets a number; nothing is overwritten. The shell looks in the folder every 3 seconds (`Desktop.qml`) | ✓ |
| Login screen | Our own LightDM greeter in QML (`apps/greeter`): the landscape of the last theme, the time, the people of the Pi (one: a picture letter and name; more: a list of up to five rows that scrolls, chosen with a click, the arrow keys also from the password, or Tab to the list; who logged in last is chosen, kept in `~lightdm/.cache/lychee-greeter/last-user`, unless LightDM names someone), a choice of language, **Readability** (larger letters and high contrast), the on-screen keyboard, the name of the Pi on the network, restart and turn off (asked twice). An eye shows the password. Who still has a desktop open (Switch person) is marked *Logged in*. See *Start, login and lock on every screen* below | ✓ |
| Lock screen | In the style of the login screen (landscape, time, date, who is logged in, password with the eye), in your own text size and contrast, with `ext-session-lock`; the password is checked with PAM (`/etc/pam.d/lychee-lock`, which includes `login`). Locks from Compass ("Lock"), the quick panel, Super+L and on `loginctl lock-session`. Idle: `swayidle` turns the screens off with `wlopm` (not the virtual screen of a Pi without a monitor, see *A Pi without a monitor*) and locks, as chosen in Settings → Power and lock (default: off after 10 minutes, locked when the screen turns off, with an optional delay after that); the same page says what the power button does (ask, shut down, lock, screen off or nothing; the shell holds an inhibitor for the power key, and labwc binds `XF86PowerOff`). Settings → Notifications has do not disturb, off per app and whether app and title show on the lock screen (`~/.config/lychee/notifications.json`). Settings → People and login can also lock right after an automatic login. The choices are in `~/.config/lychee/lock.json`; the shell (`LockScreen.qml`) applies a change at once. The lock screen itself (`shell/lock.qml`) is a small Quickshell program of its own, drawn in software: labwc on the Pi shows lock surfaces drawn by the graphics chip garbled. If it ever stops without the password, the screens stay locked (black) and the shell starts it again; a reload of the shell never unlocks. raspi-config's "Screen blanking" writes to `~/.config/labwc/autostart`, which the Lychee session does not run, so the two never fight: in Lychee, Settings decides | ✓ |
| Switch person | A button on the lock screen, only when more than one person can log in: the login screen opens next to your desktop, which stays locked (below) | ✓ |

**Switch person** (3.11.0). The button asks LightDM for its login screen (`SwitchToGreeter` of its seat on the system bus, which LightDM allows everyone; no root and no sudo rule). That gets a virtual terminal of its own, next to the first desktop, and a second person gets a third. When someone who already has a desktop gives their password there, LightDM goes back to that desktop instead of starting a second one, also when it was started by an automatic login. `shell/Seat.qml` hears from logind whether this desktop is the one on the screen; it only listens when there is more than one person.

- *Never open for another.* The button works only once the compositor says the screens are locked. The shell also locks a desktop that leaves the screen in any other way (Ctrl+Alt+F1, another program that asks LightDM), and again if it finds itself unlocked while away. logind's *Unlock* signal, which LightDM sends after the right password, opens the lock only when that desktop was away and comes to the screen within five seconds; `loginctl unlock-session` from elsewhere does nothing. When the lock screen, the shell or the login screen crashes, the screen stays black or the login screen starts again.
- *Sound, Bluetooth, drives.* At the login screen nothing changes for the sound: the music goes on, also when the same person comes back. Only when someone else has logged in (`Seat.mine`: the last person who came to the screen is another one), the players pause (MPRIS) and WirePlumber and AirPlay of the first person stop, so the speaker and microphone are free for the other. Both happen at the same moment, and WirePlumber leaves out a speaker that is in use while it starts; so it first waits until the other person has let go, at most five seconds (`lychee-sound-wait`, through `lychee-sound.conf`). The login screen runs no WirePlumber, and that of a desktop keeps Bluetooth sound while it is not on the screen (`lychee-wireplumber.conf`) and stops at logging out (`session/labwc/shutdown`). The Bluetooth agent and the automatic opening of USB drives do stop at the login screen (`Seat.active`): nobody can answer them there. Coming back starts everything again, and turns the screens on. A program that goes on (a download, a long calculation) keeps running. A drive or USB camera that is in use stays in use.
- *VNC* shows only what belongs to whoever is watching. Raspberry Pi OS connects its server to a desktop only when it starts or a desktop ends, so it would go on showing the first person. `session/lychee-vnc-follow` (a service next to `wayvnc`, as its user `vnc`) watches the seat, lets the server go to the desktop on the screen, and disconnects a viewer who logged in as someone else; Raspberry Pi OS itself (`wayvnc-control.py`, `pam_allow_desktopuser`) also refuses them, so the connection of whoever switches over VNC cannot stay open. At the login screen everyone may watch, as before. It says there, while someone watches who is not the person chosen, that the connection ends and with which user name to connect again; the service writes the names of who watches to `/run/lychee-vnc/viewers` for that.
- *Restarting and turning off* end the desktops of everyone. The power window, the quick panel, Compass, Settings and the login screen name who is still logged in before they do it, in a yellow box with a sign and a bold line (`WarnBox.qml`, in `shell` and in `apps/common/qml`; `Seat.stillHere`, `apps/common/people.py`). The login screen holds an inhibitor for the power button while someone is logged in, since logind ignores the one of a desktop that is not on the screen.
- *Removing a person* (`lychee-users remove`) is refused while they have a desktop, console or SSH open. Someone who logged out has a session that logind calls *closing* for as long as helpers of the desktop (sound, accessibility, calendar) still run: that does not count, and the helper ends them first.
- *Memory.* A second desktop takes about 400 MB, and the login screen between the two another 260 MB (measured in a virtual machine, without programs open). In one with 1 GB and the packed memory of Raspberry Pi OS (`rpi-swap`) switching works; without that memory Linux stopped the shell of one of the two. So the button is there on every Pi; on a small one, close large programs first.

### 3.3 Our own apps

**QML for the interface**; the logic in **Python (PySide6)** where that helps makers join in.

| App | Purpose | Backend |
|---|---|---|
| **Setup** | The first start of the image, when Raspberry Pi Imager set no user: language, keyboard and time zone, the name of the Pi, filled in with the one the router gives over DHCP (`dhcp_name` in `apps/common/netname.py`), else the one it has, Wi-Fi (country, network, password), theme, and the first person (name, user name, password); **Readability** for larger letters and high contrast, which go along to the new account; then it logs you in | The lists and controls of Settings; the root helper `lychee-setup`, which uses `lychee-system`, `lychee-time` and Raspberry Pi's own `userconf` (see below) |
| **Settings** | Our own Control Centre, with everything Raspberry Pi's has (see below) | `wlr-randr`/kanshi, `raspi-config nonint`, NetworkManager, PipeWire, CUPS, our helpers |
| **Pi Lab** | GPIO pins, interfaces, sensors, starter projects, chosen above the cards; the rows of the pin map shrink with the window and scroll when it is very small, and the arrow keys go through the pins and projects | `gpiozero` + `lgpio`, `smbus2` (I²C scan), `raspi-config nonint` |
| **Market** | Finding, installing, removing and updating software: the apps of the AppStream catalogue (Debian), our picks (Raspberry Pi's own apps and favourites, `apps/market/picks.json`; one that is not in Debian's catalogue gives its own name, texts and `icon`, and shows only when apt knows the package), under *Recommended* with an app of the week (a pick you have not installed, another one every week, kept in `~/.cache/lychee/market-week.json`; its picture comes from Debian as in an app's details, everything else needs no network), **Install** or **Open** on every card, and under Advanced every package | apt through the root helper `lychee-packages`; the bootloader through `lychee-boot` (see §4); Updates lists *Applications* (in the AppStream catalogue, or built from the same source as an installed one) apart from *System* (everything else, Lychee and the bootloader). One button, *Update all*, does both. The catalogue takes seconds to read, so Market keeps what it read (`~/.cache/lychee/market-catalogue.json`): that list shows at once, and is read again in the background when the lists of software have changed. the Pi fetches the lists of software daily (apt-daily) and the top bar shows when updates are waiting. Versions are shown short (`0.6.3`, `3.0.4`); the full version shows on hover and in an app's details. *From a file* installs a package file, see below |
| **Music** | Internet radio (popular stations of your country, search, favourites), the music in your Music folder by album, and media servers on the network (DLNA). Apple Music and Spotify are left to the web browser | GStreamer (`playbin`, through PyGObject) to PipeWire's default output, always at full strength. It runs in a process of its own (`apps/music/engine.py`, lines of JSON both ways), so a hang there never takes the window with it (`pipewiresink` 1.4.2 did: it loses count of its lock, which is why it is no longer used); `player.py` ends it and starts a new one, at the same station or spot, when it says nothing for 5 seconds or the music does not move for 8 (20 while loading or waiting for the network), at most three times without music in between. The speaker button chooses that output and turns AirPlay speakers on, the same setting as the quick panel (`wpctl set-default`, `~/.config/lychee/airplay`); the volume slider is the speaker's own volume (`wpctl set-volume`), which PipeWire sends to an AirPlay device, so there is one volume, not two. The stream goes to `pulsesink` (PipeWire's PulseAudio side) with `device` set to the chosen speaker (`default.configured.audio.sink`, never PipeWire's stand-in) and `node.dont-reconnect`/`node.dont-fallback`, so when that speaker goes away or refuses the music stops and never moves to another one. Macs, Apple TVs and HomePods only accept AirPlay 2 (they answer RTSP 403, whatever "Allow AirPlay for" says): `session/lychee-airplay` marks them by the model they announce (`device.model` `Mac…`, `iMac…`, `AppleTV…`, `AudioAccessory…` → `lychee.airplay = 2`) and Music leaves them out; AirPlay 2 is on the roadmap (§7). What plays on the display of a receiver: PipeWire sends no titles, and AirPlay 1 takes them only in the connection of the sound. So for each speaker that announces them (`md` with 0, over UDP, not Apple) `lychee-airplay` gives PipeWire a relay on 127.0.0.1 as `raop.ip` and `raop.port` (`session/lychee_airplay_titles.py`, in the same process; `node.name` keeps the real address, which Music reads). The relay passes RTSP on message by message with its own `CSeq`, and sound, control and timing over UDP, and adds `SET_PARAMETER` with title, artist and album (`application/x-dmap-tagged`) and the progress. It finds the speakers through Avahi on D-Bus, and what plays through MPRIS: the player that plays and started last. The volume: PipeWire shows none (`channelVolumes` is empty) until such a speaker has played, everything then says 100%, and at `RECORD` it sends that maximum. So `Volumes` in `lychee-airplay` gives each speaker the volume it remembers (`~/.config/lychee/airplay-volumes`), else 30%, before it plays; Music and `Audio.qml` show an unknown volume as dimmed. While it plays the relay asks the speaker for its volume every 2 seconds (`GET_PARAMETER`), and gives PipeWire the answer when it differs: only a softer one, until the speaker was seen to follow two volumes, and none of a speaker that does not follow. A Yamaha (R-N602, tried) knows `GET_PARAMETER` but not its volume there; it tells it over MusicCast (`GET /YamahaExtendedControl/v1/main/getStatus`: `volume` of `max_volume`, linear, with 0 dB at 0.75 of it), asked every second while it plays. So every Yamaha (`am` in its announcement) goes through the relay, also without titles. The relay answers PipeWire's echo of such a volume itself, as it would work against the hand on the knob, and at the start keeps the volume of the Yamaha when that is softer. A speaker that refuses titles goes on without. One that turns up later gets the relay as soon as no AirPlay speaker plays (PipeWire then starts again). PipeWire forgets to begin when something plays before its goodbye (`TEARDOWN`) is answered; the relay answers that at once, and the helper tries again when the speaker is not made ready within 3 seconds. Only the chosen speaker is asked (`OPTIONS`); a 403 is shown with a message, and a 401 opens a password field that is checked (Digest, user `iTunes`) before it is kept. See [AirPlay speakers](airplay.md); [radio-browser.info](https://api.radio-browser.info) for stations (a click is counted when a station plays, as the service asks); mutagen for song tags and covers, kept in `~/.cache/lychee/music-library.json`; SSDP and the ContentDirectory `Browse` action for media servers, with Python's own library. Favourites in `~/.config/lychee/music.json`. Stations (two next to each other where there is room), albums, songs and folders are one stop for Tab, and the arrow keys choose in them (`qml/Roving.js`); Space presses what the keyboard is on, else plays and pauses |

**No double work.** Every setting lives in one place, with one helper behind it, and is shown wherever it is useful:

| Setting | Helper | Shown in |
|---|---|---|
| I²C, SPI, serial, 1-Wire | `lychee-interface` | Pi Lab → Interfaces (together with what is connected) |
| SSH, VNC, Raspberry Pi Connect | `lychee-access` | Quick panel → This Pi → Remote access, and Settings → Access from outside |
| Date, time, time zone | `lychee-time` | Calendar under the clock, and the same controls in Settings |
| The clock of the login screen (24 or 12 hours) | `lychee-system greeter-clock` | The shell, after a change in Settings → Language and time |
| Theme | `lychee-theme` (the shell watches `~/.config/lychee/theme`) | Settings, Compass, Setup |
| Name, login, start, splash, language, keyboard, Wi-Fi country, fan, USB current, forgetting changes at restart (overlay file system), saving power on Wi-Fi, an address of its own (link-local), the proxy server, keeping the logs, the light | `lychee-system` | Settings, Setup (through `lychee-setup`) |
| Boot order, bootloader updates and settings, completely off after shutting down | `lychee-boot` | Settings → Startup and speed, Power and lock, Advanced |
| Serial login, names of network adapters, two bootloaders, analogue video, test versions, administrator without a password | `lychee-advanced` | Settings → Advanced |
| Backup of the home folder | `lychee-backup` | Backup |
| Speed profiles and extra hardware (`config.txt`), rotation at startup (`cmdline.txt`) | `lychee-bootconfig` | Settings → Startup and speed |
| Copying the system to another disk | `lychee-copy` (asks for your password) | Backup |
| Printers: adding, removing, default | `lychee-printers` | Settings → Printers |
| People and groups | `lychee-users` | Settings → People and login |
| Slow keys | `lychee-keys` | Settings → Accessibility |
| Sharing folders with a Mac or PC | `lychee-share` | Settings → Access from outside |
| Connecting an ejected USB drive again | `lychee-usb` | Drives |
| Firewall | `lychee-firewall` | Settings → Access from outside |
| Certificates of OpenVPN | `lychee-vpn` | Settings → VPN |

A page that exists already is reused (one QML component), not built a second time.

**Settings has everything Raspberry Pi's Control Centre has**, which we leave out because it also sets themes and the panel of the Raspberry Pi desktop:

| Page | What | Instead of |
|---|---|---|
| Power and lock | When the screen turns off and locks, what the power button does | rc-gui (screen blanking) |
| Notifications | Do not disturb, off per app, on the lock screen or not | — |
| Sound | Speaker and microphone, volume per app, balance, alert sound, AirPlay speakers | — |
| Bluetooth | Pairing, connecting, renaming, forgetting, battery level | — |
| Wi-Fi and network | The Pi's name and address, joining a Wi-Fi network nearby, known and hidden networks, the Wi-Fi country, saving power on Wi-Fi, a fixed address, an address of its own without a router, a proxy server | rc-gui, rasputin, raspi-config |
| VPN | WireGuard and OpenVPN connections: adding from a file or by hand, connecting, removing | — |
| Online accounts | Accounts for Mail and Calendar (Google, iCloud, Nextcloud, IMAP and SMTP, CalDAV): adding, a new password, on or off per app, removing | GNOME Settings (its page Online Accounts) |
| People | *Login*: your password, automatic login, lock after an automatic login; people (standard or administrator), their passwords, groups | rc-gui |
| About this Pi | The model, the system and the versions, and a button to the updates in Market | — |
| Default apps | The app for web, mail, music, video, pictures, PDF and text, and for any single file type (`Gio.AppInfo`, kept in `~/.config/mimeapps.list`); what happens when a drive is plugged in | rc-gui (default browser) |
| Screens | Arrangement, mirroring, the main screen, resolution, scale, rotation; the size without a monitor (VNC); 4K at 60 Hz on a Pi 4 | raindrop, rc-gui |
| Access from outside | *Remote access*: SSH, VNC, Raspberry Pi Connect; sharing folders with a Mac or PC (I²C, SPI, serial and 1-Wire are in Pi Lab); *Firewall*: one switch, and what stays reachable | rc-gui (our existing pages) |
| Startup and speed | Desktop or console, splash screen, the light, keeping the logs; what the Pi starts from and the boot order; the bootloader version and its updates; *Performance*: speed profiles, temperature, fan, USB current limit, forgetting changes at restart (overlay file system); extra hardware and rotation while starting | rc-gui, raspi-config (Boot Order, Bootloader Version), `rpi-eeprom-update` |
| Advanced | Login over the serial port, names of network adapters, starting from the network, the network install screen, two copies of the bootloader, analogue video; *Can do harm*: resetting the bootloader, test versions, administrator without a password | raspi-config |
| Language and time | Language, a 24 or 12-hour clock, the first day of the week, time zone, keyboard, Wi-Fi country | rc-gui, rasputin |
| Appearance | Theme, your own themes (change colours, add, save, remove), light or dark, text size, background, the Dock, the Wastebasket | pipanel (our own themes) |
| Mouse and keyboard | Speed, double-click, natural scrolling, left-handed, tap to click, pointer size, key repeat; *Keyboard shortcuts*: those of Lychee (Compass, switching and placing windows) to change or turn off, and shortcuts that start an app | rasputin, pished |
| Accessibility | High contrast, text and pointer size, magnifier, screen reader, on-screen keyboard (also by itself with a touch screen), sticky and slow keys | — |
| Printers | Your printers with their queue; adding one that is found on the network (driverless, IPP Everywhere) or on USB, the default printer, a test page, removing | rpinters (CUPS) |

**Finding a page.** On the left Settings always shows a search field, *Overview* and 19 pages in nine groups (Display and appearance, Network and internet, Sound, Devices, Apps and notifications, People and login, Power and lock, Accessibility, This Pi), the open group with its pages; until 3.11.0 it started with a screen of its own with all pages on cards. `apps/settings/pages.json` is the one list of pages, for Settings and for Compass, with for each its name, file, icon and the words a search also finds it by (translated like the other texts); capitals and accents make no difference, and pages with the words in their name come first. A group with one page opens it at once. What a search finds takes the place of the list and stays there while you open one after another; Escape or the cross in the field brings the list back. `settings.py --<page>` (for example `--screens`) opens a page at once. Every list is one stop for the Tab key: the arrow keys move in it, Enter opens, Alt+Left goes to the overview and Ctrl+F searches. `tools/settings-nav-test.sh` tests all of this.

**The overview** (`apps/settings/qml/Overview.qml`, `overview.py`) is where Settings starts. It says what this Pi is; what needs attention, only when there is something; and how the network, Bluetooth, sound, appearance and access from outside are set now, where a click opens the page. It has no switches: those are in the quick panel. Attention is for updates (counted as the top bar does, again only when the lists of software or the installed packages changed), a disk with less than 10% and less than 5 GB free, and too little power or slowing down by heat (`vcgencmd get_throttled`, as Pi health). *Everything is up to date* only shows when that is really known: not without lists of software, and not with the overlay file system on. These commands run beside the window. The rest comes from the classes of the pages; while the window is in front it looks again every 5 seconds at Wi-Fi, Bluetooth and sound, and at everything when you come back to the window.

**Pieces of a page.** What was a page of its own and now is part of another (Firewall in Access from outside, Keyboard shortcuts in Mouse and keyboard, Login in People, Performance in Startup and speed) is under `parts` of that page in `pages.json`, with its own name, words, icon and, when needed, `needs`. So its old name still works everywhere: `settings.py --firewall`, a search in Settings and Compass (which shows the page under the name) open the page and scroll to the piece. In the page a `PartHeading` with the same `part` marks the place; `SettingsPage.aimAt()` keeps it in view while the page is still filling. A long page has such headings anyway, with what few people need (shortcuts, extra hardware) at the bottom.

**How the pages work.** Screens keeps its choices per set of screens in the kanshi settings. The theme is chosen in Appearance (and in Compass); Settings is two clicks away: it is one of the apps in Compass, and the bottom row of the quick panel starts with Settings, before Lock and Turn off…. (Until 3.2.3 Compass also had a Settings button next to its search field.) (The names below are those of the pieces, which were pages of their own until 2.0.0-rc.14.) Since 0.4.0 there are Mouse and keyboard (pointer speed, double-click, natural scrolling, left-handed, pointer size, key repeat, and for a touchpad its own speed and scrolling, tap to click and drag, how to right-click, the scrolling speed, ignoring it while typing and off while a mouse is plugged in), Performance (the USB current limit on a Pi 5, a GPIO case fan on a Pi 4), changing your password (through `passwd`, so it asks for the current one) and the background (the landscape of the theme, a picture from Pictures, or one of the Raspberry Pi wallpapers: the package depends on `rpd-wallpaper` and `rpd-wallpaper-trixie`, which hold only the pictures). Mouse and keyboard choices are kept in `~/.config/lychee/input.json`; `session/lychee-labwc` puts them into a copy of our labwc settings in `~/.config/lychee/labwc`, which the session starts with, and labwc applies a change at once. labwc's libinput profile `touchpad` holds the touchpad's choices (a touchpad takes only that one, not `default`); before 1.15.0 those of the mouse were also the touchpad's, which the first time are copied over. labwc has no gestures of its own for three or four fingers (it only passes pinch and swipe on to apps), and reading the touchpad ourselves would need the `input` group, with which any program could read what you type; so there are none. Printers uses CUPS, which the package recommends (with `avahi-daemon` to find network printers and `ipp-usb` for USB printers that print driverless); without it the page offers to install it. Listing printers and jobs and printing a test page work as you; adding, removing, the default printer, resuming and cancelling go through the root helper `lychee-printers`, so nobody needs the CUPS web page or the `lpadmin` group. A printer that cannot print driverless gets the driver CUPS suggests for it. Keyboard shortcuts lists Lychee's shortcuts from `session/labwc/shortcuts.json` (a new shortcut is one entry there, with its labwc actions); your changes and the shortcuts that start an app are kept in `~/.config/lychee/shortcuts.json`, and `lychee-labwc` writes them into the same copy of the labwc settings, with a default key you moved elsewhere switched off. Network (0.8.20) gathers the Pi's name (from `lychee-system`), its addresses with a QR code, the Wi-Fi networks it knows (order by `connection.autoconnect-priority`, forget, join a hidden network), the Wi-Fi country (also in Language and time) and a fixed IPv4 address per connection. It runs `nmcli` as you, as the quick panel does: polkit lets the person at the Pi change the network. Printers asks cupsd through its socket (`/run/cups/cups.sock`), not `localhost:631`: Raspberry Pi OS stops cupsd when it is idle and only the socket starts it again. CUPS learns ink and toner levels only while it prints, so for a printer that has none there yet Settings asks the printer itself (`ipp/supplies.test`, at most once a minute). Where `cups-browsed` runs it adds network printers by itself, with an `implicitclass://` address: for those Settings takes the real address from `lpoptions`. Users and groups (0.8.26) lists the people (uid 1000 to 59999 with a login shell) and the groups they can join (the system groups of the first Raspberry Pi OS user, each with what it lets you do, and groups made here). Adding a person (standard or administrator), a new password, a new name, removing someone (keeping or deleting their files), joining and leaving groups and making or removing groups go through the root helper `lychee-users`. It has no sudo rule without a password, as that would let anyone at an unlocked desktop make themselves an administrator: an administrator unlocks the page with their own password, checked with `sudo -k -S -v`, and every change runs `sudo -k -S` with that password first on stdin and a new password after it, so no password is on a command line. The page locks when you leave it and after five minutes. The helper keeps an administrator on the Pi and never lets you remove yourself or your own administrator rights. Sound and Bluetooth (0.8.27, `apps/settings/devices.py`): Sound uses `pactl`, so it agrees with the quick panel (AirPlay 2 speakers left out there too); the input level bar reads the microphone with `parec` while the page is open, and the alert sound (`~/.config/lychee/alert-sound`, off by default) is played by the shell with each notification. Bluetooth talks to BlueZ over D-Bus and looks for new devices only while the page is open; pairing questions are asked by the shell's agent, in the quick panel.

**Forgetting changes at restart.** Startup and speed can turn on the overlay file system of Raspberry Pi OS (0.13.0): the system disk is only read, everything written goes to memory (at most half of it), and a restart brings back the Pi as it was. That includes the home folders and anything else in `/etc/fstab`; a USB drive or a network folder that you open keeps its files. The page asks first, and installs the Debian package `overlayroot` (through `lychee-packages`) only after that yes; `lychee-system overlay on` refuses without it, because `raspi-config` would install it unasked.

- *State.* On now: `/` is an overlay (`forgets_changes` in `lychee_app.py`). On from the next restart: `raspi-config nonint get_overlay_conf` (`overlayroot=tmpfs` in `cmdline.txt`). When the Pi started with that word and `/` is still ordinary, the page says that it did not work.
- *The boot partition.* `raspi-config nonint do_overlayfs` also makes `/boot/firmware` read-only in `/etc/fstab`. That is what we want while it is on: a new kernel written there would lose its modules at the restart. But `raspi-config` cannot change `/etc/fstab` while the overlay is on, so after turning off the boot partition would stay read-only, and `config.txt` and kernel updates would fail. So `lychee-system overlay off` also corrects the real `/etc/fstab`, on the system disk that `overlayroot` keeps at `/media/root-ro` (writable for that moment). One restart is then enough. A Pi where `raspi-config` left it read-only gets a button on the page.
- *While it is on* the helpers refuse what would be lost or cannot be written, with the answer `overlay`, which `helper_problem` in `lychee_app.py` turns into words: all other settings of `lychee-system`, `lychee-interface`, the boot order and bootloader updates (`lychee-boot`), restoring a backup (`lychee-backup`), copying the system (`lychee-copy`), and updates (`lychee-packages`). `lychee-bootconfig` answers `read-only`. The daily automatic update does nothing, Market says why updates wait and the top bar does not count them. Installing an app to try it until the restart works. Every page of Settings says that changes are forgotten.
- *Disks.* `/media/root-ro` and `/media/root-rw` never count as a drive that was plugged in (`udisks.py`, `lychee-copy`, `lychee-backup`), so the system disk cannot be ejected, formatted or copied over.

**Help in every app** (0.14.0). Settings, Market, Music and Pi Lab each have a help of their own, with screenshots, that works offline. It is one Markdown file per language next to the app (`apps/<app>/help/en.md`, `nl.md`, pictures in `apps/<app>/help/images`, the Dutch ones ending in `-nl.png`); on GitHub the same file reads as it is, and the README links to it. A round **?** button in the app (and **F1**) opens it in a window of its own, so it can stay next to the app, at the topic about the page that is open. `apps/common` holds it all: `HelpButton.qml`, `HelpWindow.qml` and the reader in `lychee_app.py`; an app only adds its texts and `HelpButton { page: … }`. The topics lie on the window and the page is a card with its title on the landscape (`qml/Backdrop.qml`, also under the player bar of Music; not with high contrast).

- *The files.* `# ` is the title of the window, each `## ` a topic in the list on the left. A line `<!-- pages: network access -->` under a heading names the pages of the app the topic is about (hidden on GitHub). A picture stands on a line of its own and is shown no wider than the text. Everything else is shown with Qt's own Markdown support.
- *Language.* The first of the system's languages that has a file, else `en.md`.
- *Offline.* Only pictures inside the `help` folder are loaded, never one from the network.
- *Not on the login screen and in Setup:* they fill the screen before anyone is logged in, each step explains itself, and a second window there would only be in the way. [Getting started](getting-started.md) is their manual.

A new page in an app needs a topic in every language: `tools/help-test.sh` checks that, and the pictures.

**How Setup runs.** LightDM starts `session/lychee-greeter-start` for the login screen. When nobody can log in yet (every user from uid 1000 up has `nologin`, as the placeholder user of Raspberry Pi OS Lite has until Imager or `userconf` sets one up), it starts Setup instead, in a labwc of its own (`session/setup`), as the user lightdm. When Imager did set a user (cloud-init), the login screen starts as always. Setup may run `lychee-setup` through sudo (`lychee-setup.sudoers`), and that helper refuses everything once someone can log in. It makes the first person the way Raspberry Pi OS does: `userconf` renames the placeholder user and gives it a login shell, and `cancel-rename` removes the SSH notice, turns `userconfig.service` off and lets the Pi start to the desktop with a password. Setup applies the keyboard layout at once (labwc reads its environment again), turns Wi-Fi on once the Wi-Fi country is set, keeps the network as a system connection, and then logs you in through LightDM with the new password. In the step *Your apps* every app is on (`APPS` in `setup.py`, only what is installed); what is turned off is removed by `lychee-setup remove-apps`, which only knows those packages, just before the account is made. Passwords go to the helper on stdin, never on a command line. `lychee-setup wifi-connect` passes the Wi-Fi password on, also on stdin, to `lychee-wifi-join`, which gives it to NetworkManager over D-Bus (until 2.0.0-rc.17 it was on the command line of `nmcli`, where every program could read it). It takes a connection that fails away again and answers with one word (`password`, `length`, `address`, `reach`…), of which Setup makes a sentence. What a network needs for its kind of security is in `apps/common/nmwifi.py`, which Settings uses too. VNC needs no password during Setup (there is nobody to log in as yet); once the first person exists, the helper turns its password check (PAM) back on. `setup.py --demo` shows it in a window and runs the helper with `--dry-run`, so nothing changes.

**Pit Crew, the assistant** (`apps/assistant`; the engine since 3.20.0, the window since 3.24.0, extensions since 3.25.0; the rest follows, [backlog item 20](backlog.md#the-ai-assistant)). The work is done by [goose](https://github.com/aaif-goose/goose), from the optional package `lychee-goose` (§5.1). Only `assistant.py` and `qml` use Qt; the terminal version will share the rest.

| File | What |
|---|---|
| `assistant.py`, `qml` | The window: the conversation as a list of pieces (text, code, what it did), the question for permission, and the page with the key, model and folder. The choices are in `~/.config/lychee/assistant.json`, never the key |
| `words.py` | Makes text of a model safe to show, and cuts it into text and code |
| `engine.py` | Starts goose and speaks the Agent Client Protocol with it: conversations, the answer while it is made, asking permission, stopping. Conversations are in `~/.local/share/lychee/assistant` |
| `fence.py` | The `bubblewrap` command, and which folders may be chosen: not the home folder itself, a hidden folder, `~/bin`, or one of the system |
| `relay.py` | Runs inside the fence: brings goose's requests from the fence's own 127.0.0.1 to the socket of the gate |
| `gate.py` | Runs outside: adds the key and sends the request to the provider over HTTPS. Only the addresses for a conversation are let through, and redirects are not followed. With OpenRouter only free models (`:free`). It also asks which models a key can use, and puts faults of a provider into a few codes |
| `keys.py` | The keys in the keyring (`org.freedesktop.secrets`). Without a keyring it refuses; there is no file to fall back on |
| `extensions.py` | The extensions (MCP servers): understanding what the user pastes, the list in `~/.config/lychee/assistant-extensions.json` (names of keys, never a key), the fence of each one, trying one, and the sockets through which goose reaches them |
| `web.py` | An extension with a web address: passes the messages on over HTTPS (MCP "streamable HTTP"), with its key |
| `addons.py` | The page Extensions of the window |

- *Permission is not the fence.* goose always runs in its mode `approve`, so it asks before it writes a file or runs a command, and allowing is for one time. But an allowed command can do more than it says; what holds it is the fence.
- *Inside the fence* are the programs of the system (read-only), the chosen folder, goose's conversations and, read-only, its settings. There is no network, session bus, keyring, screen or other file of yours, and `sudo` refuses to work (`no new privileges`), also for the helpers that need no password.
- *Text of a model is not trusted.* A picture in an answer would be fetched from the internet and could carry your data in its address, so pictures and HTML are never shown. A link opens only after a question that shows the whole address. In the question for permission hidden characters are made visible, and the buttons work after 0.6 seconds, so a key meant for the text field allows nothing.
- *Always allow* is for one kind of action (writing files, or commands) in one conversation, as long as the window is open.
- *An extension runs next to goose, not in its fence.* goose starts `relay.py pipe` inside, which only passes lines of JSON over a socket to the extension outside. So the assistant keeps having no network, and cannot reach the files, keys or program of an extension.
- *Each extension has a fence of its own:* the programs of the system, an empty home folder (`~/.local/share/lychee/assistant/extensions/<id>`), and the folders the user chose, read-only or not. Its keys come from the keyring as variables, never on a command line. It starts with the conversation and stops with it.
- *Its network is a network of its own,* made by `pasta` (package `passt`, recommended by `lychee-desktop`): the internet and the home network, but no service of the Pi itself, nor the abstract sockets of other programs. Without `pasta` an extension gets no network at all.
- *With a web address* the key goes only to that address: a redirect is not followed, and plain `http` works only inside the home network. Signing in on a website (OAuth) and the older SSE are not supported.
- *The program of an extension may not be in the folder of the assistant,* which could then change what runs outside its fence. And each socket takes one connection, while the conversation opens, so a command cannot use an extension behind your back.
- *Permission* is asked for every use, whatever an extension says about itself; *always* is for one of its tools. Names and texts of an extension are shown as plain text with hidden characters visible.
- *What stays possible:* an extension with the network can send away what it may read. Everything in the chosen folder can be changed or lost once you allow it, what is read there goes to the provider, and the assistant can use up credit of the key by asking its model more.

The menu entry has `TryExec` on goose, so Pit Crew is in Compass only where `lychee-goose` is installed. `tools/assistant-window-test.sh` uses the window with the real goose and a pretend model. `tools/assistant-test.sh` lets a pretend model try to get out and to find the key, and checks for most attempts that the same command does work outside the fence; `tools/assistant/server.py` is its pretend extension.

**Photos** (`apps/photos`) is a library of all photos and videos of the person: no root, no sudo rule, no database.

- *What is in it*: every picture in Pictures, only the videos in Videos (a timelapse keeps its loose photos there), and both in folders the person adds. The files stay where they are. `scan.py` reads the date (EXIF, HEIC, MP4; otherwise the date of the file) and keeps what it read in `~/.cache/lychee/photos.json`, so looking again only reads what changed. A folder that is not there (a drive taken out) keeps its hearts and albums.
- *What the person chose* (folders, favourites, albums) is in `~/.config/lychee/photos.json`. An album is a list of files; one that was moved is found again by its date and size.
- *Staying fluid*: everything slow is a process of its own: `scan.py`, two of `thumbs.py` for the small pictures (`~/.cache/lychee/photos`, videos with GStreamer) and `bring.py`. The grid (`PhotoGrid.qml`) has only the rows that are in sight, used again and again. With 6000 photos on a Pi 5, drawn without the graphics chip: 24 ms for each picture while scrolling, 0.15 s for a search.
- *Editing* (`edit.py`, Pillow, the same code for the preview and the file): the original goes to a hidden folder beside the photo, `.originals/<name>/`, with what was changed in `edit.json`. Editing again starts from that original, and *Back to the original* puts it back. The new file is written beside the old one and then takes its place, and a failure puts everything back. HEIC, HEIF and AVIF are read through Qt and saved as JPEG; a GIF or video is never edited.
- *Importing* (`bring.py`): drives under `/media`, and cameras and phones through GVfs (gphoto2, MTP, AFC). It copies to `Pictures/<year>/<year-month>`, leaves out what is there already (the same size and the same first 64 KB) and never deletes anything from the device.
- Pictures open with Photos by default (`session/lychee-mimeapps.list`); a picture from outside the library then has the other ones of its folder beside it.

The apps share code in `apps/common`: the theme colours, languages and helpers (`lychee_app.py`), the controls (`qml/`), the drives (`udisks.py`) what the computer has (`hardware.py`, §2.1) and the interfaces (`interfaces.py`, `InterfaceSwitches.qml`), with shared translations in `apps/common/i18n`. Every app ends through `run_app`, which takes the window down before the application; the other way round Qt waits forever for the thread that loads pictures, and the closed app stays behind.

### 3.4 Utilities for the Pi

This is where Lychee Desktop makes the difference: graphical utilities for what Raspberry Pi OS now does through the terminal, `raspi-config` or text files. What Raspberry Pi's Control Centre already does well, we do not rebuild; we link to it.

In the order we build them:

| # | Utility | What it does | Backend |
|---|---|---|---|
| 1 | **Pi health** | Warns in the quick panel about too little power, overheating or throttling. Overview with temperature, clock speed, fan and (Pi 5) power use. | `vcgencmd get_throttled`, `measure_clock`, `pmic_read_adc`; sysfs |
| 2 | **Remote access** | SSH, VNC and Raspberry Pi Connect with one switch each; IP address with a QR code; the Pi's name in the network (`apps/common/netname.py`: with the domain that DHCP gives, `pi5.lan`, when the DNS server knows the Pi by it at its own cable or Wi-Fi address; otherwise `pi5.local`); sharing a folder with a Mac or PC. | `raspi-config nonint`, `rpi-connect`, NetworkManager, Samba |
| 3 | **Pi Lab** | Pin map with live on/off, input/output/PWM and gpiozero code; turning I²C, SPI, serial and 1-Wire on; I²C scan that recognises known sensors; HAT detection; starter projects; examples open in Geany or VS Code. | `gpiozero` + `lgpio`, `smbus2`, `raspi-config nonint`, `/proc/device-tree/hat` |
| 4 | **Boot and storage** | Boot order (SD, USB, NVMe); copying an SD card to an SSD; updating firmware; config.txt made visual: screen rotation, overclock profiles with a cooling warning, overlays with explanations. **Done** (Settings → Startup and speed, and the apps Backup and Drives). | `rpi-eeprom-config`, `rpi-eeprom-update`, `rsync`, `/boot/firmware/config.txt` |
| 5 | **Camera Studio** | Live view, photo, video and timelapse with a USB camera or a camera module of the Pi. **Done** (`apps/camera`). | Qt Multimedia, GStreamer, V4L2, libcamera |
| 6 | **Smaller things** | Backing up your home folder to USB (**done**, the app Backup); one update button (apt, firmware, Lychee; **done**, Market → Updates). | `rsync`, PackageKit |

Pi health is `shell/pi/PiHealth.qml`, which `Health.qml` loads only on a Raspberry Pi (elsewhere the file is not installed); the clock and fan speed are for every computer and in `Health.qml` itself.

Pi health and remote access live partly in the quick panel and partly in **Settings**; Pi Lab and Camera Studio are apps of their own.

**Drives** (`apps/drives`; a page in Settings until 1.22.0, and `settings.py --drives` still opens the app). `apps/common/udisks.py` asks UDisks2 over D-Bus as the logged-in user, so that needs no root helper and no sudo rule; polkit allows it for the person at the desktop. Only *Connect again* has a helper, `lychee-usb`.

- *What you see first*: a disk is called by the names on it (the disk of the system by its maker), with its free space. Device, file system, folder, partitions and health are under **Details**; a disk that may fail says so at the top. With one thing on a disk, Open and Rename stand with Eject and Format; with more, each part has a line of its own.
- *Two sources.* `lsblk` (`apps/common/disks.py`) gives every disk with its partitions; UDisks gives the drives that may be touched. Only those get an id and buttons, the others can only be looked at. A built-in disk that the system does not use is one of them ("internal", `HintSystem` of UDisks): it stays under *In this Pi*, cannot be ejected, and polkit asks for the password of an administrator (`lxpolkit`) to mount, rename or format it. The watcher of plugged-in drives leaves it alone. The window changes only when something is really different, so the keyboard keeps its place while a drive is busy.
- *What may be touched.* A drive that is mounted outside `/media`, holds swap, is in `fstab`, or is part of RAID or LVM is never listed as such, and every action looks the drive up again (the same one, still plugged in since) right before it changes something; when `lsblk` cannot tell, no drive may be touched.
- *Formatting* makes one partition (MBR, or GPT above 2 TB) with exFAT, FAT32 or ext4. The form shows the maker, the size and the names on the drive.
- *Renaming* (`SetLabel` of UDisks) keeps the files. The file system is unmounted for a moment, never by force, because its folder is called after its name. It works for exFAT, FAT32, NTFS, ext2/3/4, Btrfs and XFS, when the program UDisks needs for it is there. UDisks takes at most 11 characters for exFAT and FAT32; the name is checked before anything is changed or erased.
- *Checking and repairing* (`Check` and `Repair` of UDisks). **Check** goes along every file system of the drive, one at a time: unmount it (never by force), look it up again, check it, and mount it again when it was mounted. A check only reads. When the check itself stops, which great damage does too, the page says that it could not be finished, and offers the repair as well. Repairing is for one file system, after a question with its name, the maker and the size; afterwards it is checked again, and only then called repaired. exFAT, FAT32, ext2/3/4 and XFS can be checked and repaired, Btrfs only checked (its makers warn against repairing), and NTFS neither: `ntfsfix` looks only at the beginning, so "no errors" would say nothing. UDisks 2.10.1 crashes when it is asked to repair a mounted file system, so `udisks.py` never asks that: it looks right before, and refuses when another program opened the drive meanwhile. The window stays open while it is busy.
- *Encrypted drives* (LUKS2). *Encrypt with a password* in the form makes one partition with ext4 in it, always: only Linux opens LUKS, so exFAT would promise too much. The password, at least 8 characters and typed twice, is checked before anything is erased, and goes to UDisks over D-Bus only: never on a command line, in a file or in a log (`tools/drives-test.sh crypt` watches that). **Open…** asks for it and mounts what is in it, **Lock** unmounts (never by force) and closes it, and so does ejecting. An open encrypted volume is found by `CryptoBackingDevice`; what the system unlocked and mounted itself is not listed, like any other drive of the system. UDisks 2.10.1 cannot choose how much memory opening takes (argon2id: up to 1 GB, at most half of the memory of the Pi that made it), so a drive made on a big Pi may not open on a small one; the help says so.
- *Writing an image* (`apps/common/images.py` for the file, `write_image()` in `udisks.py` for the drive), only on a drive that can be taken out. .img and .iso, also packed as .xz, .zst (with the program `zstd`), .gz, .bz2 or .zip. The file is looked at first, a packed one completely: is it an image (a partition table, a starter or a CD), is it whole, does it fit, is it not on the drive itself; only then comes the question. UDisks hands over the opened drive (`OpenDevice`), for which polkit always asks the password of an administrator: no helper, no sudo rule. It is opened with `O_EXCL`, so the kernel refuses a drive that is in use, and right after the password it is checked again that this is the same drive (`find()`, and the device number). The beginning is written last and everything is read again and compared: a drive that was stopped halfway or that loses data never looks like one that starts. The name, password and Wi-Fi of a new system are left to Raspberry Pi Imager.
- *Partitions* (`DiskPage.qml`, `PieceForm.qml`; `_layout()`, `add_partition()`, `remove_partition()`, `limits()` and `resize_partition()` in `udisks.py`). Every disk has the same page, also one with a single partition or one that can only be looked at: the map (`blocks`), from its beginning to its end, with a block for every partition and for empty space (from 64 MB); a block has its name, size and how full it is, and is never narrower than a name needs. One block is chosen (the largest at first), and only what you can do with that one is under it; a form opens there too. Under *Whole drive* is what is for all of it. UDisks itself protects little here: it removes a partition that is open, and makes a partition smaller than the files in it. So everything is looked at again right before: each partition has a key (place, size and UUID) that is another one as soon as it is another partition, it is closed without force, and it must still be closed then. *Another size* only for ext2, ext3 and ext4: UDisks cannot do exFAT, and FAT32 needs a program that Lychee does not install. It is first checked; with errors it is refused. When it becomes smaller, the file system goes first, and the partition only follows when that really is smaller; bigger is the other way round, and only into the empty space right behind it (nothing is ever moved). The smallest size is what the files use, with a tenth and 32 MB to spare. No partitions inside another one (extended, MBR): those can only be looked at, and an MBR drive gets at most four. Encrypted partitions can be removed, not resized.
- *Health*: what UDisks already read from the disk itself (`Drive.Ata`, `NVMe.Controller`), without extra packages or rights. Lychee never starts a self-test. A stick, a card and some USB cases tell nothing, and then there is no such line.
- *Connect again*: ejecting ends with `PowerOff` of UDisks, which stops the disk and makes the kernel forget it until something changes at its port. So right before that `apps/common/ejected.py` writes down the port (`usb3-port1`) with the name of the drive, in `$XDG_RUNTIME_DIR/lychee-ejected.json` (gone after logging out). Drives keeps showing it as *Ejected*, until something is connected to that port or the drive is seen at another one. **Connect again** runs `lychee-usb again <port>`, which turns the port off and on in `/sys` (`disable`). It has a sudo rule without a password, so it only touches a port that is empty for the kernel (`not attached`): never one with a disk or keyboard in use. A USB 3 socket is two ports: the empty other half goes off too, and the fast one on first, so a fast drive does not come back slow. Whether somebody took the drive out meanwhile cannot be seen; then nothing comes back, Drives says so and forgets it. A drive ejected in Files is not in the list, because Files asks UDisks itself. Tested on a Pi 5 with a USB 2 disk; a USB hub that cannot turn off a port may not work.
- *Plugging in*: `session/lychee-drives` (started by `shell/Drives.qml`) does what `~/.config/lychee/drives.json` says: mount and notify with Open and Eject (the default), open it in Files, or nothing. That choice is a setting, so it is in Settings → Default apps, and a button in Drives opens it there (`settings.py --defaults --plugged`).
- *Finding it*: a search in Settings also finds the apps that were pages there, Drives and Backup (`apps` in `apps/settings/pages.json`), and opens them; the overview does not show them.
- *Tests*: `tools/backup-helper-test.sh` (the helper of the home folder backup), `tools/drives-test.sh` (the real UDisks, on a file that acts as a drive, also with real damage, encryption, images, partitions and everything that must be refused; `… disk <model> <GB>` on a real, empty USB disk) and `tools/drives-pages-test.sh` (the app, with pretend disks).

**Camera Studio** (`apps/camera`) makes photos, videos and timelapses with a USB camera or a camera module of the Pi, as the logged-in user (`/dev/video*` belongs to the person at the screen): no root helper.

- *Looking*: Qt Multimedia (`QCamera`, `VideoOutput`). Of `/dev/video*` only cameras on USB are shown: a Pi has more than ten `/dev/video*` that are parts of its graphics chip. For a size it takes the way of sending with the most pictures a second, up to 30; to begin with 1280 × 720. The camera is only on while the window is open.
- *Recording*: `recorder.py`, with GStreamer. The pictures of the camera go into it as they come, mostly JPEG, and become H.264 (`x264enc`, 4:2:0, which phones need) with AAC in MP4. Not Qt's own recorder: its fixed setting of x264 is too heavy. Measured on a Pi 5 with grainy pictures (`tools/camera-measure.sh`): Qt 11 pictures a second at 1280 × 720 and 14 seconds of waiting after stopping; ours 30 at 1920 × 1080, in about three cores, and no waiting. A Pi that cannot keep up leaves pictures out; they never pile up in memory.
- *When something goes wrong*: a microphone or camera that is taken out ends the video, and what there is stays a good file. Closing the window first saves. It does not start with less than 500 MB free and stops at 200 MB.
- *Timelapse*: photos in a folder in Videos, so a power cut loses nothing; at the end one video of them (25 pictures a second, fewer when there are few photos), and the folder goes away.
- *A camera module on the flat cable* (`pi_camera.py`, 3.14.0): sends raw pictures that libcamera has to make into a photo, so Qt cannot open it. GStreamer does (`libcamerasrc`, package `gstreamer1.0-libcamera`), and its pictures go into the session of Qt (`QVideoFrameInput`); photos, videos and timelapses are then the same as with USB. libcamera is only started when the kernel has something on the connector (`rp1-cfe` or `unicam`), and it looks once: such a cable is never connected while the Pi is on. Sizes up to 1920 × 1080 with 30 pictures a second, no larger than the sensor; full-size photos are for later. It can set brightness, contrast, colour and sharpness, and the focus when there is a lens motor; the app remembers those until it closes. Never read `af-mode` in Python: that crashes in PyGObject. **Tested with a test picture in the place of libcamera (`tools/camera-test.sh flat`), not yet with a real module.**
- *What a USB camera can set*: `controls.py` asks the camera through the kernel (V4L2) and shows only what it has: brightness, contrast, colour, sharpness, zoom and focus.
- *Choices* are in `~/.config/lychee/camera.json`; a camera is remembered by its name.
- *Tests*: `tools/camera-test.sh`, with a pretend camera (`tools/camera/pretend.py`), and `tools/camera-real-test.sh`, with the real one in the Pi (tried with a Microsoft LifeCam Studio). A real camera can be opened once: the old `QCamera` has to be gone before the next starts, else it is "in use". In little light it sends fewer pictures a second than it says (7 to 15 instead of 30); the video then simply has fewer.

**Sharing folders** (Settings → Access from outside; `apps/settings/sharing.py`). The root helper `lychee-share` installs Samba (without its recommended packages, which are for a Windows domain and change how people log in) and leaves it off until you turn it on. It keeps the shared folders in `/var/lib/lychee/shares.json`, which Settings reads, and makes `/etc/samba/lychee.conf` from it; `smb.conf` only gets a line that includes that file. While `smb.conf` is still Debian's own, its shares of every home folder and the printers are turned off. Samba makes itself known through Avahi, so the Pi shows in the Finder; on Windows you type its address. You choose a folder in the folder window that other apps use too (the file chooser portal, `xdg-desktop-portal-gtk`).

The helper has a sudo rule without a password, so it has to be harmless in the hands of any program you run: it only shares folders of the person who asks that they can open themselves (inside the home folder, or on a drive in `/media`, `/mnt` or `/srv`, and not hidden), only that person can log in, and Samba opens the files as that person. The password for sharing is Samba's own. `unix password sync` is off: with Debian's setting, changing the Samba password over the network would change the login password too, and with that give administrator rights. Removing a person in People also removes their shares and password (`lychee-share prune`). A drive with a shared folder that is open on another computer is in use, so it cannot be ejected until that computer disconnects. `tools/share-test.sh` tests all of this with the real Samba and a person made for the test.

**Firewall** (Settings → Access from outside, 1.17.0; a page of its own from 1.23.0 to 2.0.0-rc.13; `apps/settings/firewall.py`). One switch: on, another computer cannot start a connection to this one, except to SSH, VNC and shared folders when those are on. Off is the default. The root helper `lychee-firewall` does it with **nftables**, directly:

- *Why nftables:* it is what Debian 13 and Raspberry Pi OS use themselves (`iptables` there only translates to it), it does IPv4 and IPv6 in one set of rules, and it replaces rules in one step. ufw and firewalld are layers on top that want to own the whole firewall, and firewalld also changes how NetworkManager works; we need one switch and a dozen rules.
- *A table of our own*, `inet lychee`. Everything the helper does stays in that table, so rules of Docker, NetworkManager, fail2ban or of the user are never changed. It only looks at what comes in; what is passed on (containers, virtual machines) is left alone, so a port that Docker publishes stays reachable.
- *A firewall of somebody else* (ufw or firewalld that is on, or rules that drop or reject incoming traffic in nftables or iptables): `on` refuses and Settings says so. Does it come later, then both work and Settings says that too.

What may come in, besides answers to what the computer itself started:

| What | Why |
|---|---|
| SSH, VNC, sharing (445), each only when it is on | The port is read from the settings of sshd (`sshd -G`) and wayvnc, so another port works too |
| Packets without SYN | Only SYN starts a TCP connection. Connections from before the firewall was turned on are not known to the kernel as such; without this rule a quiet one would break |
| ICMP, ICMPv6, IGMP | IPv6 does not work without it, and ping helps to find problems |
| DHCP answers | The address from the router |
| mDNS (UDP 5353) | `name.local`, finding printers and AirPlay speakers, being found in the Finder |
| UDP 6001 to 6010 | An AirPlay speaker asks PipeWire, or the relay for titles, for the time on these ports before it plays |
| UDP ports that just asked the whole network something (10 seconds) | The answer comes from another address than the question went to, so it does not count as an answer: media servers (SSDP), printers (SNMP), Windows computers. The rules in `output` remember the port |

The rules follow the switches in three ways. `lychee-access` and `lychee-share` renew them themselves, before they say they are ready. A start of SSH, VNC or Samba in any other way (`raspi-config`, `systemctl`) starts `lychee-firewall-changed.service`, which is tied to those services only while the firewall is on. And `lychee-firewall-changed.path` watches the files with the ports. Watching `/etc/systemd/system` instead did not work: `systemctl enable` makes systemd reload, and it then misses the change. A service that is turned off outside Settings leaves its port open, with nobody listening, until the next change or restart.

At the start `lychee-firewall.service` loads the rules before `network-pre.target`, so before NetworkManager. An update renews them, and removing Lychee Desktop takes them away. The sudo rule only allows `on`, `off` and `status`; the helper takes no other values. Not covered: servers people install themselves (there is no list of extra ports yet), and sharing the internet connection with NetworkManager, whose DHCP and DNS are closed off. `tools/firewall-test.sh` tests all of this in Docker, with a second container that tries the ports over IPv4 and IPv6.

**Wi-Fi in Settings** (Settings → Wi-Fi and network, 2.0.0-rc.13; `apps/settings/wifi.py` and `qml/WifiNearby.qml`). The networks nearby, with their strength and a lock, and joining one, over D-Bus with NetworkManager as the logged-in user. It is the same list as in the quick panel, which uses Quickshell for it.

- *Looking* happens only while the page is open: at once, and then every 15 seconds. NetworkManager says when there is something new. A network with several access points is in the list once. The order is by the three steps of the icon, not by the exact strength, so the list stands still; while the keyboard is in it or a password is being typed, nothing changes its place. Six show at first, the others after *More networks*.
- *The password* goes to NetworkManager over D-Bus, never on a command line, also for a hidden network. It fills in the rest of the settings itself, from the access point. When joining does not work, the new network is removed again, so no wrong password stays behind. A network that is known joins without a question; when its password was changed, the page asks for the new one and keeps the other settings (a fixed address, the order).
- *What went wrong* comes from the reason of the device: a wrong password, not let in, no address, out of reach. A network that also asks for a user name (802.1X) is in the list, but Settings cannot join it.
- A computer without a Wi-Fi card has no list and no hidden network. When Wi-Fi is off, there is a button to turn it on.

The known networks, their order and the fixed address are in the class `Network` of `settings.py`, with `nmcli`. `tools/wifi-test.sh` tests it all with a pretend NetworkManager.

**VPN** (Settings → VPN, 1.18.0; a page of its own since 1.23.0; `apps/settings/vpn.py` and `vpnfile.py`). Adds, connects, disconnects and removes WireGuard and OpenVPN connections, from the provider's file or, for WireGuard, by hand. NetworkManager does the work, asked over D-Bus as the logged-in user (polkit allows an administrator at the screen to add one, and everybody at the screen to connect). WireGuard is part of the kernel and NetworkManager; OpenVPN needs `network-manager-openvpn`, which Settings installs with the first OpenVPN file. We only *suggest* it: most people do not need it, and for a new recommendation a plain `apt-get upgrade` would hold Lychee Desktop back.

- *The file is not trusted.* `vpnfile.py` reads it as the user and never gives it to a VPN program. Only options it knows are taken over, each value checked; a value that starts with `-` is refused, since NetworkManager passes values to `openvpn` as arguments. Commands (`PostUp`, `up`, `plugin`, `script-security`…) are left out and named on the page. An option without which the connection would be less safe or not work (`verify-hash`, a proxy, `dev tap`, a code for every login) refuses the file. Certificates it mentions are only looked for in its own folder, and a file with a password that it names is never read.
- *Keys and passwords* are stored by NetworkManager in `/etc/NetworkManager/system-connections`, for root only. Certificates and keys of OpenVPN it wants as files: the root helper `lychee-vpn` puts them in `/var/lib/lychee/vpn/<uuid>/`, for root only. It reads everything from stdin, writes only PEM parts of the right kind under fixed names, replaces nothing, and deletes only those of a connection that is gone. Nothing secret is on a command line, in a message or in the log.
- *All traffic means all.* DNS priority -50: only the DNS servers of the VPN are asked. A VPN without IPv6 makes IPv6 to the internet unreachable instead of letting it go around: for WireGuard with two routing rules (which leave the own network and the VPN's own packets alone), for OpenVPN with a route that only counts when the server gives no IPv6. A list like `0.0.0.0/1, 128.0.0.0/1` becomes `0.0.0.0/0`, because only then NetworkManager keeps the VPN's own packets out of the tunnel. If the VPN has no DNS server, the page says that names are looked up outside it.
- *Only a part:* for WireGuard the file decides (`AllowedIPs`). With OpenVPN NetworkManager sends everything through the VPN whatever the server says, so there is a switch for each connection.
- *Connected* means that the server answered. NetworkManager calls WireGuard connected as soon as it is set up; we send an empty packet and wait 15 seconds for the first bytes back, and otherwise turn it off again. One VPN at a time.
- *The top bar* shows a shield while NetworkManager has a VPN on (`shell/Vpn.qml`, which listens to `nmcli monitor`; `setpriv --pdeathsig` ends that with the shell, also when the shell is killed).
- *The firewall* treats the VPN as any other network: nobody comes in through it, except to SSH, VNC and shared folders when those are on.

Not there: blocking all traffic when a VPN drops (a "kill switch"), connecting by itself at the start, changing a password (remove it and add it again), OpenVPN by hand, and one-time codes. `tools/vpn-test.sh` tests all of this in Docker with a WireGuard and an OpenVPN server of its own, which count what goes around the VPN.

**Online accounts** (Settings → Online accounts, 3.10.0; `apps/settings/accounts.py`, `accountcheck.py` and `googlesignin.py`). Sign in once, and Mail (Geary) and Calendar (GNOME Calendar) use the account. Both already read their accounts from GNOME Online Accounts (GOA), a service on the session bus that also works without GNOME, so Settings adds and changes accounts there instead of keeping any of its own. Mail reads GOA itself; Calendar gets its calendars through Evolution Data Server, which reads GOA.
- *Passwords and sign-ins* are in the keyring, put there by GOA. Settings writes them nowhere, not in a log and not on a command line. GOA does not say so when the keyring refuses, so Settings asks the password back after adding and removes the account again if it is not there. The names of the accounts are in `~/.config/goa-1.0/accounts.conf`. No root helper and no sudo rule.
- *Trying first.* Before anything is stored, `accountcheck.py` signs in with IMAP, SMTP or CalDAV, only over TLS with a valid certificate; without that the password is not sent. The servers come from the provider's own autoconfig, the list of Thunderbird (which gets only the domain, not the address), the MX record, and the usual names.
- *Google* only lets known programs in. The sign-in is GOA's own window and the browser, with the registration of GNOME (`googlesignin.py`, a process of its own that calls `libgoa-backend`).
- *iCloud* is two accounts in GOA (mail, and CalDAV), which the page shows as one. It needs an app-specific password.
- *Mail and Calendar ask for GNOME Settings* (`org.gnome.Settings` on D-Bus) with their buttons for online accounts, and GOA with its notice that you must sign in again. `session/lychee-gnome-settings` answers in its place and opens our page. The autostart registers it for this session only (in `$XDG_RUNTIME_DIR/dbus-1/services`).
- *Packages:* `lychee-desktop` recommends `gnome-online-accounts`: with Mail and Calendar there it brings three packages, about 1 MB; its service uses 35 MB of memory. It recommends the settings of GNOME and support for Exchange, which `Provides:` keeps out. As with every new recommendation, a plain `apt-get upgrade` waits with Lychee Desktop; Market and `apt upgrade` do not. Without the package the page has a button that installs it.

Not there: Microsoft (Outlook, Hotmail, Microsoft 365), since GOA gives Mail no IMAP for one kind of its Microsoft accounts and the other is reported unreliable; contacts and files of an account; and accounts that you added in Mail itself, which stay only there. `tools/accounts-test.sh` tests all of this in Docker with the real Mail, Calendar, GOA and keyring and pretend providers.

**Startup and speed** (a page in Settings) and the app **Backup** (`apps/backup`; a page in Settings until 1.21.0, and `settings.py --backup` still opens the app). Reading needs no root: `rpi-eeprom-config` and `rpi-eeprom-update` (the user is in the `video` group), `lsblk`, and what the Pi started from (`/proc/device-tree/chosen/bootloader/boot-mode`). Changes go through the root helpers `lychee-boot` (boot order and bootloader) and `lychee-backup` (one helper, `lychee-boot`, until 1.6.0):

- *Boot order*: two choices, as in raspi-config — SD card first (`0xf461`, or `0xf41` without NVMe) or SSD/USB first (`0xf146`, `0xf14`), through `raspi-config nonint do_boot_order B1|B2`. The other drives stay a fallback; it works from the next restart. A change to the bootloader waits in the boot partition (`pieeprom.upd`) until then; a new boot order and a bootloader update each keep what the other one is waiting with.
- *Bootloader*: the version and whether a newer one is ready (`rpi-eeprom-update`); *Install at next restart* runs `rpi-eeprom-update -a`, *Cancel* `-r`. The settings in the EEPROM are kept.
- *Completely off* (Power and lock, 3.1.0): `lychee-boot halt full|standby` is *Shutdown Behaviour* of raspi-config (`POWER_OFF_ON_HALT`, `WAKE_ON_GPIO`). A Pi 5 writes its bootloader at once, while the running one keeps telling the old settings until the restart, so `raspi-config` would undo the change before it. The helper therefore notes all the settings it wrote (`/run/lychee-boot-config`) and adds the next change to those; the same for a bootloader update.
- *Pages*: **My files** and **The whole Pi**, one step at a time: without a disk `ConnectCard.qml` says what to connect and why, then the disks are cards to click (`DiskRow.qml`), then comes the chosen one with its free space and **Back up now**.
- *Backup*: `rsync` copies the home folder (without `.cache` and the Trash) to the folder `Lychee backup/<user>` on another drive, and `Lychee backup/<user>.json` notes when. That is a USB drive, a memory card or another built-in disk, never a disk the system runs from or uses (mounted outside `/media`, swap, `fstab`, RAID, LVM); a built-in one is marked as such, with a warning that the backup is lost with the computer. the helper mounts it for a moment when it is not mounted. On ext4 and other Linux file systems it keeps owners and links; on FAT, exFAT and NTFS only files and times. *Restore* copies back without removing anything and keeps files that are newer on the Pi. The chosen drive (by its UUID) is kept in `~/.config/lychee/backup.json`.
- *The whole Pi* (`lychee-copy`, like SD Card Copier or `rpi-clone`): makes new partitions on another disk, copies `/` with `rsync -aHAXx` twice (the second round takes what changed meanwhile), then the boot partition, gives the copy its own numbers and checks both file systems. The old and the new disk can stay connected together. The app shows what `lychee-copy check` (without root) says: a reason why this system cannot be copied, or the space it needs.
  - *Safety.* It erases a disk and the copy holds everybody's files, so it has no sudo rule without a password. It refuses a disk that the system uses in any way (mounted outside `/media`, in `fstab`, swap, RAID, LVM), one that is too small, and one whose `DISK-SEQ` is not the one you chose: that number changes when a disk is taken out or another one takes its place. Nothing is erased before all of that is checked. It stops when its stdin closes (Stop, or the app goes away), waits until every program it started has ended, and wipes the partitions of a copy that is not finished, so no computer starts from half a system.
  - *Where to*: to a USB or NVMe disk or a memory card, so also the built-in card reader when the Pi runs from another disk. MBR, so at most 2 TB is used; new `PARTUUID`s in `fstab` and `cmdline.txt`.
  - *For this Pi or a second one.* For the same Pi everything stays as it is. For a second one the copy gets a new `machine-id`, new SSH host keys and a new secret of NetworkManager, and VPN connections no longer start by themselves (a WireGuard key works in one place at a time). The firewall is the same in both. While changes are forgotten (overlay) nothing can be copied.
  - *Left out*: temporary files, the swap file, the random seed and a bootloader update that is waiting.
  - *Tests*: `tools/copy-test.sh` (files that act as disks).
- *config.txt* (`lychee-bootconfig`): one block between two marks at the end of the file; the rest is never changed, and is kept once as `config.txt.before-lychee`. It only writes lines from its own list, so the sudo rule without a password cannot be used to load anything else. The speed profiles are for a Pi 5 (2.6 and 2.8 GHz) and a Pi 4 or 400 (2.0 GHz), stand under a `[pi5]` or `[pi4]` filter so they do nothing in another model, and never use `force_turbo`. Two extras that need the same GPIO pins are refused. Lines you wrote yourself are shown but left alone. `tools/bootconfig-test.py` tests it, without a Pi.
- *More of raspi-config* (3.1.0, `apps/settings/tweaks.py`, on the pages where they belong): the helper `lychee-system` calls `raspi-config nonint`, so its menu and Settings show the same. Three things are added. *Saving power on Wi-Fi* also works at once with NetworkManager. *Logs* that are kept take at most 200 MB (`/etc/systemd/journald.conf.d/85-lychee-size.conf`); normally Raspberry Pi OS keeps them only in memory. *The proxy server* goes in `/etc/profile.d/proxy.sh`, a script that every login runs, and which `lychee-session` reads too: so the helper takes only the characters of an address, and no name and password, which everybody on the computer could read there. The light shows only where raspi-config can change it. `tools/raspi-settings-test.sh` tests all this with the real raspi-config.
- *Advanced* (3.2.0, `AdvancedPage.qml`, `apps/settings/advanced.py`): the rest of raspi-config. Above what is rarely needed, below *Can do harm* (a part of its own in `pages.json`), where every change says what can go wrong and asks once more. `lychee-advanced` calls `raspi-config nonint`; `lychee-boot` does the bootloader.
  - *Start from the network* is not raspi-config's `0xf21`, which forgets the SSD and USB drives: here the network is added after the other drives (`0xf2146`), and another boot order keeps it.
  - *Reset the bootloader* is raspi-config's *Factory default* with its standard settings.
  - *Test versions* off also puts the bootloader back on the normal versions, which raspi-config does not do.
  - *Administrator without a password* is the one deliberate exception to our rule that nothing makes someone root without a password; the owner asked for it. It is raspi-config's own file (`/etc/sudoers.d/010_<user>-nopasswd`). `lychee-advanced admin-password never` has no sudo rule without a password, so Settings asks for yours and gives it to `sudo` only; no program can turn it on by itself. Turning it off is free, but refused for who has no password, since they could never be an administrator again.
  - Tests: `tools/raspi-settings-test.sh` (the helper and the sudo rules), `tools/boot-pages-test.sh` (the page).
- *Rotation while starting*: `config.txt` cannot do this with the KMS graphics driver, so it is `video=<screen>:panel_orientation=…` in `cmdline.txt`, which the text console and Plymouth both follow. labwc does not, so the login screen and the desktop keep the rotation of Screens.
- `tools/boot-pages-test.sh` clicks through both pages with a pretend `sudo`.

### 3.5 Existing apps

Raspberry Pi OS ships menu entries for its whole menu in `/usr/share/raspi-ui-overrides`, also for apps that are not installed (with `TryExec`); Quickshell does not look at `TryExec`, so `session/lychee-missing-apps` lists the apps whose program is missing and Compass and the Dock leave them out. Quickshell's `execute()` also ignores `Terminal=true`, so `Apps.launch()` starts such apps (htop, alsamixer, Midnight Commander) in LXTerminal, or `x-terminal-emulator` when that is missing. An app's icon comes from the icon theme (`shell/AppIcon.qml`). Qt remembers the icon folders as they were when the shell started, so for an app installed later the file comes from `session/lychee-app-icons`, which `Apps.qml` runs again when apps change (`tools/app-icons-test.sh`). An app without any icon gets a tile with its first letter, in a colour that stays the same for that app. Programs without a menu entry (a `.desktop` file), such as daemons and command-line tools, do not show in Compass at all: run them from the Terminal.

We use the apps of Raspberry Pi OS and give them a friendly name and our own icon in the Dock and Compass:

| Task | App |
|---|---|
| Files | Nemo (below) |
| Browser | Chromium (Raspberry Pi build, with hardware-accelerated video) |
| Terminal | LXTerminal, in the colours of the theme (§3.6) |
| Text editor | Mousepad |
| Code | Geany; Visual Studio Code when it is installed |
| Media | VLC |
| Mail | Geary |
| Calendar | GNOME Calendar |

**Files is Nemo** (2.0.0; PCManFM before). It has two folders next to each other, tabs, a tree and actions of your own, and as a GTK 3 app it follows the whole theme, also in open windows. Nautilus was not chosen: it keeps its own title bar, takes only the accent and folder colours, and needs a file index.

- *Defaults:* `session/lychee-files.gschema.override`, installed in `/usr/share/glib-2.0/schemas`: no menu bar (Alt shows it), a wider list on the left, *New folder* in the bar, the terminal of the system. The groups end in `:Lychee`, so they only count in a session with that name (`XDG_CURRENT_DESKTOP`), and what someone chooses in Files wins. Nothing is written in anyone's settings.
- *Look:* the part *Files* of `themes/lychee/gtk-3.0/gtk.css`: the list on the left lies on the window, only the folder is a card, as in our own apps.
- *Opening folders:* the shell, Drives and Music start `nemo`; other apps find it through `session/lychee-mimeapps.list` (installed as `/usr/share/applications/lychee-mimeapps.list`, for this session only) or D-Bus (`org.freedesktop.FileManager1`).
- *PCManFM* stays on a Pi, because `rpd-common` needs it, but `Apps.qml` hides it, and shows Nemo in a Dock that has it.
- *Packages:* `lychee-desktop` depends on `nemo`, `nemo-fileroller` (packing and unpacking) and `cinnamon-l10n` (the languages). Nemo recommends `gnome-disk-utility`, which has the same name as Drives in some languages; `Provides: gnome-disk-utility` keeps it out, and it can still be installed by name. The archive manager recommends `yelp`, an app *Help* that only has the help of GNOME apps; a library of Nemo recommends `inxi`, which tells about the computer in a terminal and brings ten more packages. Both are kept out in the same way. The small readers that come along (`catdoc`, `html2text`, `exif` …) stay: Nemo searches inside files with them.
- *The Wastebasket* is always in the list of Nemo, which has no setting for it, so the switch *In Files* in Settings → Appearance is gone.
- `tools/files-test.sh` tests it off-screen.

### 3.6 Themes

Five colour themes, applied the same way everywhere:

| Theme | Accent | Dark accent | Soft |
|---|---|---|---|
| **Lychee** (default) | `#B8304F` | `#8E1F3B` | `#FBE4EA` |
| **Blueberry** | `#3559C7` | `#233C8C` | `#E1E8FA` |
| **Kiwi** | `#11806A` | `#0B5E4E` | `#DDEFEA` |
| **Orange** | `#C45410` | `#9A3F0A` | `#FCE8D8` |
| **Plum** | `#7B3FA0` | `#582A75` | `#EEE3F5` |

Each theme consists of a **QML theme** for the shell and our own apps (`shell/Theme.qml`), a **GTK 3/4 theme** for Chromium and other GTK apps, a **Qt Widgets style**, a **labwc theme** for window frames, a **wallpaper** and **fonts** (Inter, Space Grotesk, JetBrains Mono).

Goal: in the Lychee session everything is one whole. Window frames, title bars and the buttons to close, minimise and maximise (labwc theme), and the buttons, switches and menus in apps (GTK and Qt) have the same colours and shapes as the shell, and follow the chosen theme.

Apps get the theme through the system settings for the GTK and icon theme (`lychee-gtk`). The icon theme `Lychee` is Adwaita (which apps on Raspberry Pi OS Lite use) with its folders recoloured in soft shades of the accent colour by `lychee-theme`; window title bars have an icon theme of their own, `Lychee-apps`: the icons in `session/labwc/icons` (Files, Terminal, the text editor, Geany, VLC, the archive manager and the task manager: the same as in the Dock and Compass, so change them together with `shell/Apps.qml`) on top of the colourful Raspberry Pi app icons (PiXtrix). `lychee-labwc` makes it. When you switch themes, open apps get the new colours at once.

**The landscape** is one drawing, `shell/Landscape.qml`: a sky, a sun with a soft glow, thin clouds, four rows of hills that fade into the mist and three small trees in the colour of the hills. Kept simple on purpose: nothing dark or large stands in front. The background, the lock screen, the login screen, Setup and the small pictures of the themes in Settings all use it (the apps import it from `shell/`), so it uses only plain gradients: the lock screen is drawn in software. The colours come from the theme (see below).

**One source for the design** (2.0.0-rc.9, the first part of [Horizon](backlog.md#the-redesign-horizon)). What is the same in every theme is in `themes/design.json`: the neutral colours for light, dark and both with high contrast, the sizes of letters, corners and controls, and the times of movements. `shell/Theme.qml` reads it for the shell, `apps/common/themes.py` (`palette()`) for the apps, the login screen, Setup and `lychee-theme`. A page never has a colour, letter size, corner or time of its own; it uses the names (`Theme.` in the shell, `theme.` in the apps):

| What | Names |
|---|---|
| Letters | `textTiny` 12, `textSmall` 13, `textHint` 14, `textBody` 15, `textLarge` 17, `textTitle` 22, `textDisplay` 30, times the text size of Settings |
| Corners | `radiusSmall` 10, `radiusControl` 14, `radiusCard` 18, `radiusPanel` 24, `radiusWindow` 18; a button is round at its ends |
| Height | `heightCompact` 32 in a list, `heightControl` 40 for buttons, choices and fields, `heightField` 44 |
| Movement | `fast` 120, `normal` 200, `slow` 320 milliseconds; all 0 with *Less motion* |
| Colours | `ink`, `muted`, `faint` for text; `window`, `card`, `subtle`, `field`, `hover`, `line` for surfaces; `accent`, `deep`, `dark`, `soft` of the theme; `ok`, `warn`, `danger` (and `…Soft`) and `alarm` for what is good or wrong (in the shell `inkMuted`, `inkFaint`, `accentDeep`, `accentDark`, `accentSoft`) |

A neutral colour takes a little of the theme along: `["#FFFFFF", 0.4]` is white with 40 % of the soft accent (in dark mode: of the accent). `tools/design-test.py` checks that every text can be read (4.5 : 1) in each theme, light, dark and with high contrast, and that no page has sizes of its own; a line that really needs one ends with `// own`. Buttons, small buttons and switches are the shared parts `Btn.qml`, `SmallBtn.qml` and `Switch.qml` (in the shell `Btn.qml` with `small` and `quiet`).

**One list of themes.** The built-in themes are in `themes/themes.json`. The shell (`shell/Theme.qml`), the apps, the login screen and Setup (`apps/common/themes.py`) and the scripts (`themes.py` as a command) all read that file, so a new built-in theme is one entry there.

**Your own themes.** Settings → Appearance has a colour editor (`apps/settings/themeeditor.py`, `qml/ThemeEditor.qml`). It starts from the theme in use; when the theme colour changes, every colour turns its hue as far and scales its strength along, and the dark accent gets dark enough to read. A colour changed by hand stays as it is. The result is kept as a theme of your own. The page also saves the colours of now as a theme file (`Mango.lychee-theme`, JSON with a name and colours) and adds a theme from such a file; [Making your own theme](themes.md) describes the file. Because it can come from anyone:

- `themes.check()` keeps only the parts we know. Every colour has to be `#` and six hexadecimal digits, and a name has only letters, digits, spaces and hyphens (it also goes into CSS and the settings of other programs) and cannot be that of a built-in theme. A file is at most 64 kB.
- Settings keeps the added themes in `~/.config/lychee/themes.json` (at most 50), a list like the built-in one. The shell watches it and checks the colours again. Adding a theme with a name you already have updates it; when the theme in use is removed, the desktop goes back to Lychee.
- The login screen runs as another user and cannot read your files. `lychee-theme` sends an own theme to `lychee-system greeter-theme -` on stdin; that root helper runs the same check and writes a copy to `/var/lib/lychee/greeter`, and the login screen checks it once more when it reads it. With `LYCHEE_TEST=1` nothing is sent, so a test never changes the real login screen.
- Settings warns when text would be hard to read (white on the accent below 3 : 1, white on the dark accent or dark on soft below 4.5 : 1), but adds the theme.

The file windows are those of the system (the file chooser portal, `apps/common/filewindow.py`). `tools/themes-test.sh` tests all of it.

**Windows** (2.0.0-rc.10). The title bar runs from the soft theme colour into the colour of the window (a gradient in the labwc theme), with the icon and the name on the left. That is the only place with the name of the app: a page starts with its own heading, and the help button is at its top right.

A window of a Lychee app has four round corners. labwc rounds only the two of the title bar; the two at the bottom are drawn by the app. Every app and the help use `apps/common/qml/AppWindow.qml` for that: a see-through window that paints its own background, with `corner` as its radius. What covers a whole window, such as a dimmed background, uses `corner` too. The corners are square when the window fills the screen. Three things in labwc belong to it:

- There is no line around a window (`border.width` 0 in `themerc`), since that would be square at the bottom. With high contrast there is one of 2, in the text colour, and the corners at the bottom are square.
- labwc draws no shadow in the open corners at the bottom, so `AppWindow` adds a little, which fades towards the tip. A window in the background has a shadow as large as the active one, only lighter: with a small one labwc leaves gaps in the corners at the top.
- A window on a half or a quarter of the screen keeps its round corners, because there is space around it. `notifyClient` is `never` in `rc.xml`; otherwise labwc makes the ones at the top square.

Windows of other programs (Files, Terminal, Chromium) have the same title bar and stay square at the bottom.

**Making a window larger or smaller** (3.15.1). Pull at an edge or a corner; the pointer turns into a double arrow there. As there is no line to aim at, two strips do this together: labwc has an invisible one of 12 just outside every window (`<resize>` in `rc.xml`; by itself it is 8), and `AppWindow` adds one of 5 inside the window and one of 16 in the round corners at the bottom (`Grip`, which hands the pull to labwc). At the top only the strip outside does it, because the title bar moves the window. Other programs only have the strip outside. Where the Dock or top bar is, the strip stops. `tools/windows-test.sh resize` and `resize-app` test it.

**Programs of others** (2.0.0-rc.19, part 11 of Horizon):

- *Files* follows the GTK theme (`themes/lychee/gtk-3.0`); its corners are those of `themes/design.json`. With high contrast GTK takes its own `HighContrast` theme for GTK 3 apps.
- *The Terminal* (LXTerminal) cannot take colours from the GTK theme: they are in `~/.config/lxterminal/lxterminal.conf`. `session/lychee-terminal`, run by `lychee-theme`, puts there the background and text of a card and the text of the theme, the 16 terminal colours and the letter (`terminal` and `mono` in `design.json`; `tools/design-test.py` checks the contrast). It only replaces colours that are still the standard ones or ones it wrote before (remembered in `~/.config/lychee/terminal.json`), and the letter only when it is the standard one. LXTerminal reads that file when it starts, and a new window of a running LXTerminal is made by that same process, so the shell starts every terminal with `--no-remote`. Open windows keep their colours; so does one opened from a window that was started another way, such as with *Open in Terminal* in Files.
- *Chromium* on a Raspberry Pi already uses the GTK theme and the system title bar, set by Raspberry Pi OS for new profiles. Elsewhere `session/lychee-chromium` sets the same, only when the user has no Chromium profile yet. Chromium writes its own first settings over a profile without the file `First Run`, so the helper makes that file too and puts the settings of `/etc/chromium/master_preferences` in the profile itself; the bookmarks Debian would import are left out. A profile that exists is not touched: *Settings → Appearance → Use GTK* and *Use system title bar and borders* do it by hand.

Test: `tools/terminal-test.py` (on any computer).

**The Dock, the top bar and the quick panel** (2.0.0-rc.11). The Dock (`shell/Shelf.qml`) has round ends, like the pills of the top bar (`Pill.qml`), and starts with one round button: search, which opens Compass. It never takes the keyboard, so the window you work in keeps it.

The quick panel (`shell/QuickPanel.qml`) has three parts:

- *The head*: the sky of `Landscape.qml` (without the hills) in round corners, with a greeting by the time of day and one line about the Pi. The first name comes from the account (`getent passwd`), or it is the user name; the account `pi` gets a greeting without a name. With high contrast there is no landscape.
- *The middle*, which scrolls when there is no room: four switches (`Tile.qml`), the volume and brightness (`BigSlider.qml`, a click on the icon mutes), one line about the Pi (`PanelRow.qml`: what is wrong with advice, else that the Raspberry Pi is fine) and the notifications.
- *The foot*: Settings, Lock and Turn off….

What is behind these is a page in the same panel, with a button back: `QuickWifi`, `QuickBluetooth`, `QuickSound`, `QuickComputer` (problems, the measurements, Remote access), `QuickRemote` and `QuickPower` (log out, restart, turn off). `ShellState.quickPage` says which one shows; it is loaded when it opens and gone when it closes, so looking for networks and devices stops too. A new page is a line in `pages` in `QuickPanel.qml` and a file; it may have `canSwitch`, `on` and `toggle()` for a switch in the head.

The panel stays above the Dock (`ShellState.shelfHeight`). Where that leaves little room (a screen of 1024 × 600, or large letters) everything is a bit lower (`low`), and the head and foot stay in place while the middle scrolls. The panel takes the keyboard when it opens: Tab goes along everything and brings it into view, Escape goes one step back and then closes it. Only when a Bluetooth device that pairs opens the panel by itself, it leaves the keyboard where it was. Test: `tools/panel-test.sh`.

**Compass** (2.0.0-rc.12). `shell/Compass.qml` is one window over the whole screen, on `Landscape.qml` with a light veil (one plain colour with high contrast). `shell/Search.qml` does the searching.

- *Browsing*: at most six apps in a row, with smaller icons on a low screen (under 760) and wider places with large letters. A click opens an app. The button with three dots, a right-click, a long press, the Menu key or Shift+F10 shows a card with what the app is, *Open* and *Keep in the Dock*. A click beside the apps or Escape goes back.
- *Keyboard*: the search field keeps it, so typing always searches. The arrow keys choose, Enter opens, and Tab goes along the categories. The shell itself says what is chosen, for people with a screen reader.
- *Settings*: the names and search words come from `apps/settings/pages.json` and the translations of Settings, so a new page is found without doing anything in the shell. Pages that need hardware the computer does not have are left out (`needs`, through `Computer`).
- *Files and folders*: `session/lychee-find-files` runs only while you search. It looks at names, not into files, in the home folder; hidden files, other disks, links and folders such as `node_modules` are skipped, and it stops at 60,000 names or after four seconds. Nothing is kept, so there is no index and no work in the background. Capitals and accents make no difference and every word must be in the name; the best eight show. They come last in the list, because they arrive last: what you were about to open does not move.
- *Not opaque*: labwc sends no frame signals to windows under an opaque one, and Qt then waits a tenth of a second for each of them, with the whole shell. So the window is transparent and the landscape is drawn in it. `tools/measure.sh` shows it when this goes wrong.

Test: `tools/panel-test.sh`.

In Settings, Market and Music the list on the left lies on the window and only the page is a card. Settings gives every group a colour of its own, shown as small tiles (`IconTile.qml`, the `tint` in `pages.json`); Market gives an app without a picture a coloured tile with its first letter.

A sixth theme is easy to add, because a theme is nothing more than a set of colours plus a wallpaper.

Our own apps read the colours of the chosen theme from `~/.config/lychee/colors` (written by `lychee-theme`) and follow it at once.

**Qt apps** (VLC, qt5ct …) use the **Fusion** style with a colour scheme in the theme's colours, through **qt5ct and qt6ct**. Raspberry Pi OS already has both (`rpd-common` needs them), and its qt6ct also answers to `QT_QPA_PLATFORMTHEME=qt5ct`, which the session sets; so Qt 5 and Qt 6 apps are covered without Kvantum or a theme engine. `lychee-theme` writes the colour scheme (`~/.local/share/themes/Lychee/qt/Lychee.conf`) and `~/.config/qt5ct/qt5ct.conf` and `qt6ct/qt6ct.conf` (style, Inter font, icon theme), unless you picked a colour scheme of your own there. Open Qt apps pick up the change.

**Start, login and lock on every screen** (2.0.0-rc.18, part 10 of Horizon). The three screens before the desktop are one family:
- The login and lock screens share one layout, `shell/LoginLayout.qml`: the time above the card. When that does not fit (a low screen, large letters, or the on-screen keyboard is open) the time goes to the left and the card to the right, and only when there is no room for that either the time goes away. The card, with the password, never does; a long list of people scrolls.
- Setup shows the step, its title and the explanation on the landscape and the choices on a card next to it. On a small screen, with large letters or in high contrast they are together on the card. The card scrolls between its title and the buttons, so *Next* is always there.
- Shared parts in `apps/common/qml`: `LoginField` (a field, with the eye for a password), `Pill` (the round buttons at the bottom), `PowerPills` (restart and turn off) and `Readability`. The colours and sizes come from `greeter.Look`, the `theme` of these two programs, which can change its text size and contrast without a settings file.
- Everything works with Tab, the arrow keys, Enter and Esc, shows a ring where the keyboard is, and has a name for a screen reader; a wrong password or a missing answer is also spoken.

**Text size.** Settings → Appearance offers Small, Normal, Large, Extra large and Largest (0.9, 1, 1.15, 1.3 and 1.5; also in Settings → Accessibility), kept in `~/.config/lychee/text-size`. The shell and our apps multiply every font size by it and change at once; the quick panel, the calendar and the sidebars of Settings and Market grow with it. `lychee-theme` passes it on: GTK apps through the `text-scaling-factor`, Qt apps through the font size in qt5ct and qt6ct, and window titles through `lychee-labwc`. Setup and the login screen have Normal, Large and Largest under **Readability**: Setup gives the choice to the new account (`lychee-setup user … <size> high`), the login screen remembers its own in `~lightdm/.cache/lychee-greeter/reading`. The lock screen follows your own size. To make everything larger, buttons too, Screens has the size per screen.

**A Pi without a monitor.** labwc then makes one virtual screen, which you see over VNC. `session/lychee-screen-size` gives it 1600 × 900 at the start of the session and of Setup (labwc's own 1920 × 1080 looks small in a VNC window), unless a size was chosen in Settings → Screens. Setup asks "How big is the window you use?" on the theme step, changes the size at once and keeps it in `/etc/lychee/screen-size` (through `lychee-setup screen-size`). This screen is never turned off, only locked: it has no panel to save, and `wayvnc` takes over the power of a screen (`wlr-output-power-management`) while a viewer is connected, so that `wlopm` can turn it neither off nor on; a screen that was off could stay black. When the shell starts it turns every screen on, because a new `swayidle` does not wake what an earlier one turned off.

**Several screens.** With two or more screens, Settings → Screens shows them as boxes to drag to where they stand on the desk; a box let go snaps against the nearest side of another (lining up edges or middles when close), and all positions are set in one `wlr-randr` call and kept in the kanshi profile. *Mirror the screens* puts every screen at 0,0, so they show the same place. The *main screen* (`~/.config/lychee/main-screen`, the top-left screen when none is chosen) gets the top bar, the Dock and the panels; other screens get only the background, except screens of the same size that mirror it (one of another size shows the bars of the main screen itself).

**Screens that come and go** (1.16.0). `apps/common/screens.py` chooses, keeps and restores the arrangement; Settings, the shell, the login screen and Setup all use it. There is one mechanism: it writes the settings of kanshi (`~/.config/kanshi/config`) from its own list (`~/.config/lychee/screens.json`), and kanshi puts a known arrangement back within a moment. What kanshi cannot do is choose one for screens it does not know, so the shell (`shell/Screens.qml`) runs `screens.py settle` 0.7 seconds after the screens change.

- *One arrangement per set of screens.* A screen is known by maker, model and serial number, as kanshi knows it, so it is the same one on another connector or through a dock; without those, or with two exactly the same, by its connector. The list keeps resolution, scale, rotation, place, whether it is used, and the main screen. Lists of before 1.16.0, by connector, are taken over when those screens are connected again; at most 40 sets are kept. A kanshi file somebody wrote by hand is left alone until something is changed in Settings.
- *A new set:* side by side at the best resolution, the computer's own screen (`eDP`, `LVDS`, `DSI`) on the left and the main one, else the order labwc gave them. A screen that was arranged before in another set keeps its resolution, scale and rotation.
- *Scale:* from the size in millimetres that the screen tells. On a desk 1.25 from 130 dots per inch, 1.5 from 150 and 2 from 180; close by (built in, or under 20 inch) 1.25 from 170, 1.5 from 200 and 2 from 225; a 4K television 1.5, from 48 inch 2. Unknown size: 1.5 from 2000 lines. Never so large that less than 1280 × 720 is left, so a small touch display stays at 1. The steps that Settings offers mark it with ★. This holds on a Raspberry Pi too: a 4K monitor without a choice of your own now starts larger than before.
- *Never without a screen:* screens are switched on before others go off, in one call; an arrangement with none is refused; and when the only screen in use is unplugged, `settle` turns the others on. Settings asks *Is the picture good?* after a change that could make it unreadable and goes back after 15 seconds, and also when its window closes (`$XDG_RUNTIME_DIR/lychee-screens-trial` tells the shell not to interfere). Only what you keep is written, so a restart is a way back as well.
- *Super+P and the screen key* (`XF86Display`, also while locked) go through side by side, mirrored, only the others and only the own screen (`screens.py next`), and show what it became. Mirroring gives every screen the scale at which the whole main screen fits.
- *Windows* of a screen that is gone are moved by labwc.
- *Login screen and Setup:* `screens.py login` does the same at the start and when a screen comes or goes, without keeping anything.
- *A bug of wlroots* (0.18 and 0.20): labwc stops when a screen that uses a size not in its own list is turned off and on while a program like kanshi listens. Only virtual screens do, so these are never turned off.

Test: `tools/screens-test.py` (choosing and keeping, on this Mac) and `tools/screens-test.sh` (labwc plugging pretend screens in and out).

**Accessibility** (a page in Settings). The choices are in `~/.config/lychee/accessibility.json`; `shell/Accessibility.qml` watches that file and runs what is on, so Settings, the shortcuts and the buttons on the lock and login screens all change the same thing.

- *High contrast*: black on white, or white on black in dark mode, with a line around everything. It replaces the neutral colours of the theme in the shell, our apps, GTK, Qt and the window titles (`lychee-theme`), and tells other apps through GNOME's `high-contrast` setting.
- *Less motion*: panels, switches and colours change at once. `Theme.fast`, `normal` and `slow` become 0 in the shell, our apps and the lock screen, and GNOME's `enable-animations` tells it to other apps and to web pages in Chromium. Windows have no movement: labwc cannot do that.
- *Magnifier*: labwc's own, as a lens at the pointer or for the whole screen. labwc only switches it from a key or the scroll wheel, so there is no on/off switch: Super + scroll, Super + = and Super + -, and Super + 0.
- *Screen reader*: Orca, installed through `lychee-packages` when it is first turned on. Our apps give every control a name and a role, can be used with Tab, Space and the arrow keys, and `tell_focus` in `lychee_app.py` reports the focus (Qt Quick does not do that for controls we made ourselves). Quickshell shows none of its windows to screen readers, so the shell speaks for itself with `spd-say` (`shell/Speech.qml`): the choice in Compass, the control that has the focus, notifications and the lock screen. The login screen does not speak yet; its list of people has names, roles and the chosen one for when it does.
- *On-screen keyboard*: `wvkbd`, opened from the shortcut or the page. The lock and login screens cannot show another program, so they have a keyboard of their own (`shell/ScreenKeys.qml`).
- *Sticky keys*: an xkb option of our own, `lychee:sticky`, which `lychee-labwc` writes and labwc finds through `XKB_CONFIG_EXTRA_PATH`. Super is left out, because tapping it opens Compass.
- *Slow keys*: nothing in Wayland offers this, so `lychee-keys` reads the keyboards and passes a key on only when it was held long enough. It is a service for the whole Pi (`/etc/lychee/slow-keys` holds the time) with access to input devices only, no network and no home folders.

**Light and dark.** Every theme has a light and a dark mode: *Light*, *Dark* or *Automatic* (dark from sunset to sunrise), chosen in Settings → Appearance, with the quick panel tile or in Compass, and kept in `~/.config/lychee/mode`. The shell decides which one applies now, with the clock of the top bar (`SystemClock`) and the times of `apps/common/sun.py`, and passes it to `lychee-theme`. The login screen is told *Automatic* itself and looks at the clock on its own, so it is right at the time you log in (`tools/daynight-test.sh`). `sun.py` works out sunrise and sunset from the date and the place of the time zone in `/usr/share/zoneinfo/zone.tab`: no location service, no internet. In a wide time zone the real sun can differ, in Spain or China by an hour or more. A time zone without a place (UTC) keeps 20:00 to 7:00. The shell reads the theme, the mode and the sun times of the last time (`~/.cache/lychee/sun`) before its first picture, so nobody sees another theme for a moment after logging in. In dark mode:

- the neutral colours (text, panels, cards, lines) turn dark, the same in every theme; the soft accent becomes a deep tint of the accent and the dark accent a light tint, so "dark accent on soft accent" reads well in both modes (from `themes/design.json`: soft = accent with 68 % of `#1C1B2B`, dark = accent with 58 % white);
- the landscape becomes a night: a dark sky in the theme's colours with stars and a smaller moon, the same hills in darker shades;
- GTK 3 apps get the dark version of our GTK theme (built on PiXonyx, the dark sister of PiXtrix), GTK 4 and libadwaita apps get `color-scheme` `prefer-dark`, Qt apps a dark colour scheme, and labwc dark window frames;
- the login screen shows the night landscape and a dark card (`lychee-system greeter-theme <theme> dark`).

**Controls that fit their texts** (2.0.0-rc.2). A choice (`apps/common/qml/Seg.qml`) is as wide as its longest text needs. A setting (`Setting.qml`) whose control leaves too little room for the explanation puts the control underneath. Where a choice still cannot get its width, its text gets smaller instead of running into the next one. A page does not give a choice a fixed width: it uses `Math.max(…, implicitWidth)`.

**The scroll bar** (3.0.0, `ScrollLine.qml` in `apps/common/qml`). Every page and list of every app has the same one, in the margin beside what scrolls, never over a control. It is always there while not everything fits, so you see that there is more and where you are; drag it or click beside it. The mouse on it makes it wider and darker, and with high contrast it is always dark.

### 3.7 Languages

The shell and all our own apps support the same languages as Raspberry Pi OS and follow the system language. The login screen shows the language of the person logging in and lets you choose another one for that session (LightDM keeps it per person in AccountsService; Settings changes it together with the system language). Raspberry Pi OS makes only the chosen language usable, so `lychee-system languages` also makes the languages Lychee is translated into usable. Texts that Raspberry Pi OS itself provides, like those of the login screen, are already translated.

**English is the source language**: every text in the code is English, and each part has its own translations in an `i18n` folder, one file per language:

| Part | Texts in the code | Translations |
|---|---|---|
| Shell | `I18n.tr("Do not disturb")`, `I18n.tr("%1 °C").arg(t)`, `I18n.trn("1 new notification", "%1 new notifications", n)` | `shell/i18n/<language>.json` |
| Pi Lab, Settings (and later apps) | `qsTr("…")` in QML, `_("…")` in Python | `apps/<app>/i18n/<language>.json`, shared texts in `apps/common/i18n` |
| Menu entries | `Name=` / `Comment=` | `Name[nl]=` / `Comment[nl]=` in the same `.desktop` file |
| Session scripts | English | a few lines that follow `LANG` where needed |

A translation file is a flat list of `"English": "translation"`; for a plural the value is `["singular", "plural"]`, with three forms for Polish, Czech, Slovak, Russian and Ukrainian (one, a few, many; in Russian and Ukrainian "one" is also 21 or 31, so that form keeps the number; the rules are in `plural_index()` of `lychee_app.py` and `pluralIndex()` of `shell/I18n.qml`). The language comes from `LANGUAGE`, `LC_ALL`, `LC_MESSAGES` or `LANG`, as set in Raspberry Pi OS: for `nl_NL.UTF-8` Lychee tries `nl_NL.json`, then `nl.json`, and a text without a translation stays English. Dates, days, months and decimal commas follow the system language through Qt.

**A package file in Market** (3.4.0). The page *From a file*, or a double click on a `.deb` in Files (`session/lychee-mimeapps.list` makes Market the default for it), first only looks, as yourself: `apps/market/debfile.py` reads the control file with `dpkg-deb`, compares versions, checks the processor and lets `apt-get -s` say what else is installed or removed, or what is missing. The name in the menu and the icon come from the menu entry in the package; screenshots are never in a package. All its texts are shown as plain text, and the website only when it is an ordinary web address.

A package runs its own scripts as root, so whoever may install any file is root. That is why `lychee-packages file` has no sudo rule without a password (the names of packages do: those come from the signed lists of apt). Market gives sudo your password and then streams the file itself to the helper, with the checksum of what it showed. The helper never opens a path of yours (a file on a network folder works too), keeps a copy that only root can change, and refuses it when the checksum differs. It also installs the same or an older version, since you chose the file, and never one that would remove Lychee Desktop. `tools/market-file-test.sh` tests all of it.

*Installed* and searching show such packages too, although no catalogue has them: `own_packages` in `debfile.py` takes the packages you chose yourself (`apt-mark showmanual`) of which apt has no other source than what is installed (`apt-cache policy`), so also one put there with `dpkg -i`. Name and icon come from its menu entry; without one it shows under the name of the package. Lychee's own packages are left out. Once removed it is not offered again, since only the file can bring it back.

*Where it came from* shows on the cards under *Installed*, in an app's details and under *All packages*: the maker's own name of the source that has the installed version (`Origin` in `apt-cache policy`, the site when it gives none), so *From Debian*, *From Raspberry Pi*, *From Lychee Desktop*, or *From a file*. When the source only has a newer version by now, it is still that source. The last is worked out as above: apt does not keep it, so a package whose source is gone also says so. When it is not known at all, nothing shows. The details of an app that is not installed say where it would come from.

**Software sources in Market** (3.7.0). Under *Advanced*, next to *All packages*, since hardly anyone needs it and a source can change everything. `apps/market/sources.py` reads the files in `/etc/apt/sources.list.d` (both kinds, and `sources.list`), one row for each file, with the maker's name of the source. Those of Debian (also backports, where Quickshell comes from), Raspberry Pi and Lychee cannot be turned off (`BASE`, also checked by the helper).

- *Adding.* You paste what the maker's website says for the terminal. `understand` only looks in it for a `deb` line (or `URIs:`, `Suites:`, `Components:`) and the address of the key, fills in the name of the Debian version, and runs nothing. The key is fetched over https only. `check` then lets apt itself try the source, as yourself and in a folder of its own: the signature, the address and whether it has packages for this processor. Only what passed can be added.
- *Options* (3.8.0) at Debian, its backports and Raspberry Pi: `contrib`, `non-free`, `trixie-updates`, `trixie-proposed-updates`, `beta` of Raspberry Pi, and the source code (`deb-src`). Each is one word in a field of the file (`OPTIONS`, the same in the helper); `lychee-packages source set FILE OPTION on|off` puts it in or takes it out and leaves the rest of the file as it is, comments too. `main`, `non-free-firmware`, the version of Debian itself and its security updates have no switch. Another version of Debian (testing, unstable) is not offered: that is an upgrade of the whole system.
- *Changing.* `lychee-packages source add|on|off|remove` has no sudo rule, for the same reason as `file`: it asks for your password. It checks every value again, writes `market-<address>.sources` with the key inside (`Signed-By`), so one file is all there is and the key counts for this source only, and fetches the lists of only that source. When apt cannot use it, for instance because two sources disagree about a key, it is taken away again. Off means that the file is called `….disabled`, which apt skips. Only what Market added can be removed.

`tools/market-sources-test.sh` tests it with a signed source of its own.

**Turkish.** In Turkish and Azerbaijani the capital of `i` is `İ`, and PySide then no longer finds its own `setInterval`: most apps did not start. `keep_latin_i()` in `make_app` lets letters (`LC_CTYPE`) follow C.UTF-8 there; texts, dates and numbers stay in the language. An app has to make its application with `make_app`.

**Clock and first day of the week.** Settings → Language and time keeps a 24 or 12-hour clock and the first day of the week (Monday, Saturday or Sunday) per person in `~/.config/lychee/formats.json`; *Automatic*, also without the file, does what the language does. The shell reads it in `shell/Formats.qml` and applies a change at once: the top bar, the calendar (the week's number is that of its Thursday, so it is right with any first day), setting the time by hand, notifications and the lock screen. It passes the clock on to GTK apps (`clock-format` of GNOME and the GTK file windows, so GNOME Calendar follows it; `clock-use-24h` of Cinnamon for Files) and, through `lychee-system greeter-clock`, to the login screen, which has one clock for everybody: the one chosen last. Python apps use `time_format()` in `apps/common/lychee_app.py` (Market's time of the last automatic update). Not covered: the first day of the week in GNOME Calendar and the dates in Files, which follow the language.

**Languages so far:** Dutch (the first, and the example), German, Spanish, French, Italian, Portuguese of Portugal and of Brazil, Norwegian Bokmål, Swedish, Danish, Finnish, Polish, Czech, Slovak, Hungarian, Greek, Turkish, Russian and Ukrainian. Each has the texts, the menu entries and the help of every app (`apps/<app>/help/<language>.md`, with the English pictures). `lychee-system languages` makes their locales usable. It generates all of them when Lychee is installed, so each can be chosen on the login screen without internet; together they take about 30 MB (3 MB for English and Dutch alone), and each adds some time to the installation.

Adding a language: copy `nl.json` in every `i18n` folder to, say, `ja.json` and translate the values; translate the help files and the menu entries; add the locale to `LYCHEE_LOCALES` in `session/lychee-system` and `tools/docker/Dockerfile`, and, if its plurals need more than two forms, its rule in both places above and in `tools/i18n-check.py`. Still missing from what Raspberry Pi's own programs are translated into (Raspberry Pi Imager 2.1.0 and the `po` folders of `raspberrypi-ui`), among others: Catalan and Romanian; Chinese, Japanese and Korean, which need a font package of their own (Inter and DejaVu have no such letters); Hebrew and Arabic, which need the whole interface mirrored. `tools/i18n-check.py` shows per language what is missing or no longer used, placeholders and tags that differ from the English, and help with other topics or pictures (`--same <language>`: texts left as in English).

The repository itself is English: code, comments, file names, commands and documentation.

---

## 4. Updates and maintenance

| Topic | Approach |
|---|---|
| System updates | From Raspberry Pi OS with `apt`. Market → Updates is the one place for them; the top bar counts them (`shell/SoftwareUpdates.qml`). |
| Lychee updates | Through our package repository, along with `apt upgrade` |
| Firmware | The kernel and boot firmware come with `apt`. The bootloader: `rpi-eeprom-update` from Raspberry Pi OS, shown in Market → Updates (where *Update all* runs `lychee-boot firmware update` after apt) and in Settings → Startup and speed |
| Automatic updates | Off until you turn them on in Market → Updates: `lychee-packages auto on` enables `lychee-update.timer` (daily, up to an hour later; a Pi that was off catches up). The service runs `lychee-packages auto-run`: fetch the lists, then the same upgrade as *Update all*, which never removes software. It notes date, number and result in `/var/lib/lychee/auto-update.json`, which Market shows. The bootloader is not updated automatically (Raspberry Pi OS itself still applies critical ones) |
| Restart | Market says when a restart finishes the update: a waiting bootloader, `/run/reboot-required`, or a newer kernel in `/lib/modules` than the running one |
| Performance profiles | Later, through `raspi-config nonint` where possible |
| Restore points | Dropped for now: Raspberry Pi OS uses ext4. Maybe later with `timeshift` or in an image of our own. |

---

## 5. Delivery

### 5.1 The package

Eight packages (architecture `all`), all built by `packaging/build.sh` with the same version: `lychee-desktop`, the desktop, `lychee-pi`, the parts for the hardware of the Raspberry Pi, `lychee-apps`, the basic apps, and one for each of our own apps that can be removed (all below). `lychee-desktop` holds:

| Where | What |
|---|---|
| `/usr/share/lychee` | Shell, session settings, themes, branding and apps |
| `/usr/bin` | `lychee-session` (started by the login system) |
| `/usr/libexec/lychee` | Helpers that run as root: `lychee-access`, `lychee-time`, `lychee-system`, `lychee-packages` (Market: install, remove, update, automatic updates, and a package file, the only one of these without a sudo rule, so it asks for a password; never removes Lychee Desktop, which Market marks as *Required*), `lychee-backup` (the home folder to a USB drive), `lychee-copy` (the system to another disk; no sudo rule, so it asks for a password; in `lychee-pi` until 1.21.0), `lychee-printers`, `lychee-users`, `lychee-share` (shared folders, Samba), `lychee-firewall` (the firewall, loaded at the start by `lychee-firewall.service`), `lychee-vpn` (the certificates of OpenVPN connections), `lychee-keys` (slow keys, run by `lychee-slowkeys.service`), `lychee-firstnet` (the network for Setup, run by its service), `lychee-setup` (only on the first start, for Setup), `lychee-wifi-join` (joins a Wi-Fi network for `lychee-setup`; no sudo rule of its own) |
| `lychee-vnc-follow.service` | Runs `/usr/libexec/lychee/lychee-vnc-follow` as the user `vnc` together with `wayvnc`: VNC follows the desktop on the screen (§3.2, *Switch person*) |
| `wireplumber.service.d/lychee-sound.conf` (user units), `/usr/share/wireplumber/wireplumber.conf.d/60-lychee.conf` | Sound with several people: `/usr/libexec/lychee/lychee-sound-wait` before WirePlumber starts, none at the login screen, and Bluetooth sound that goes on there (§3.2, *Switch person*) |
| `/etc/apt/apt.conf.d/60lychee-app-icons` | Fetches the icons of the software catalogue, and the lists of software once a day |
| `/etc/sudoers.d/lychee-desktop` | Lets the sudo group run exactly those helper commands without a password |
| `/usr/share/wayland-sessions/lychee.desktop` | The session `lychee`, which the login system starts |
| `/usr/share/xgreeters/lychee-greeter.desktop` | The login screen, in a labwc of its own. It runs `apps/greeter/greeter.py` as the user lightdm (through python3-gi and gir1.2-lightdm-1); if that does not start, pi-greeter takes over. On the first start of an image it runs Setup instead (§3.3) |
| `/var/lib/lychee/greeter` | The theme the login screen shows: the last one chosen, by name, or with all its colours when it is one of your own, and `light`, `dark` or `auto` (written by `lychee-system greeter-theme`) |
| `/etc/apt/sources.list.d/lychee.sources` and `/usr/share/keyrings/lychee-archive-keyring.asc` | Our package repository and its key, so updates keep coming |

The package depends on Quickshell, labwc, the login system, wayvnc, PySide6 and the rest, and on `lychee-pi`; it recommends `lychee-apps` and our own apps. On install it makes Lychee the session in `lightdm.conf` (also for automatic login), sets its own login screen and lets the computer start to the desktop.

**`lychee-pi`** (1.6.0) holds what only a Raspberry Pi needs. The list is `packaging/pi.files`; `build.sh` puts those files in this package instead of in `lychee-desktop`, in the same places:

| What | Where |
|---|---|
| Pi health (warnings about power and heat, power use) | `/usr/share/lychee/shell/pi` |
| `lychee-boot` (boot order, bootloader updates), `lychee-advanced` (Settings → Advanced), `lychee-bootconfig` (`config.txt`, rotation at startup), `lychee-interface` (I²C, SPI, serial, 1-Wire) | `/usr/libexec/lychee` |
| The sudo rules of those helpers | `/etc/sudoers.d/lychee-pi` |

It depends on `raspi-config-core`, `raspi-utils-core`, `bluez-firmware` and `python3-lgpio`, and since 1.9.0 on the packages of Raspberry Pi OS that the desktop uses (`rpd-common`, the PiXtrix theme and icons, the wallpapers), and recommends Raspberry Pi Connect, `pi-bluetooth`, the camera tools and what Pi Lab's examples use. Three things of `lychee-system` that only a Pi has (the case fan, the current for USB, the overlay file system) are still in `lychee-desktop`; that helper refuses them elsewhere.

`lychee-desktop` *depends* on `lychee-pi` of exactly its own version and that on `lychee-desktop` of the same version, so the two never get out of step. Depends and not Recommends, because `apt-get upgrade` never installs a new package: with a recommendation it could take the helpers away. Market never removes `lychee-pi`.

Since 1.21.0 `lychee-copy` is in `lychee-desktop`: `Breaks` and `Replaces` let it take the file over from an older `lychee-pi`.

**Our own apps that can be removed** (3.27.0) are packages of their own: `lychee-photos`, `lychee-music`, `lychee-camera`, `lychee-pilab` and `lychee-assistant` (Pit Crew). `build.sh` makes one for every folder in `apps/` with a control file `packaging/app-<folder>.control.in`; another app only needs such a file, a line in the *Recommends* of `lychee-desktop`, in `OWN` of `market.py`, in `APPS` of `setup.py` and in `lychee-setup`. Settings, Market, Backup and Drives stay in `lychee-desktop`.

- Each *depends* on `lychee-desktop` of exactly its own version, since they share `apps/common`. `lychee-desktop` *recommends* them, also with the version, so an update brings them along. apt does not install a recommendation again that was already there before the update: a removed app stays away.
- Updating from before 3.27.0 brings all five, as new recommendations (`Breaks` and `Replaces` move the files). `apt-get upgrade`, which never installs anything new, leaves Lychee Desktop as it was. apt holds an update back while something newly recommended cannot be found; that is why there is an empty `lychee-goose` for 32-bit.
- `lychee-packages remove --tidy` also removes what only these apps needed: the difference between what `apt autoremove` would take before and after. What was already left over stays. Market uses it for our own apps (goose is almost 200 MB), Setup for everything.
- Market shows them under *From Lychee* with texts and icons of its own (`own_apps()`), because nothing on the Pi tells about an app that is gone.
- Without Photos, `lychee-mimeapps.list` lets Chromium open pictures.

`tools/own-apps-test.sh` checks all of this.

**`lychee-apps`** is a metapackage: it holds no files of its own and only *recommends* Chromium (with `rpi-chromium-mods`), Mousepad, VLC and Geany or VS Code. Recommends rather than depends, so removing one app does not remove `lychee-apps` and leave the others to `apt autoremove`. Files (Nemo) is a dependency of `lychee-desktop`; the terminal (LXTerminal) comes with `rpd-common`. Who does not want the apps installs `lychee-desktop` with `--no-install-recommends` (which leaves out the other recommendations too) or removes `lychee-apps`.

**`lychee-goose`** (3.20.0, only `arm64`) holds goose, the engine of the assistant, as its makers release it: `/usr/lib/lychee-goose/goose`, with no command of its own. `packaging/goose.json` names the version, address and SHA-256; `packaging/goose.sh` fetches, checks and packs it. It has goose's version number, so an update of Lychee does not download it again, and the package repository keeps one. `lychee-assistant` recommends it. For `armhf` there is a package of that name that holds nothing (`goose.sh empty`): Pit Crew is then not in the menu.

**Upgrading** from a version that recommended the apps itself: `apt upgrade`, `apt full-upgrade` and Market install the new recommendation `lychee-apps`, which then holds the apps. The old `apt-get upgrade` and `dpkg -i` do not install it, so `lychee-desktop` also *suggests* the apps: `apt autoremove` keeps what is suggested, and no app disappears.

**Upgrading** from a version without `lychee-pi` (before 1.6.0; `tools/apps-test.sh` checks all of this):

| Way | What happens |
|---|---|
| `apt upgrade`, `apt full-upgrade`, `apt-get dist-upgrade`, Market, automatic updates | `lychee-pi` comes along by itself and takes over its files (`Breaks` and `Replaces`); nothing is removed |
| `apt-get upgrade` | Keeps Lychee Desktop back as a whole, at the old version that still has everything, until one of the other ways runs |

Because `lychee-pi` is new to such a Pi, its recommendations are installed too: someone who had removed Raspberry Pi Connect, for example, gets it back once.

### 5.2 Installing

```bash
curl -fsSL https://mbgroen.github.io/LycheeDesktop/install.sh | sudo sh
```

`install.sh` turns on Debian trixie-backports (for Quickshell; Debian only installs from it what you explicitly ask for) and our own package repository, then installs `lychee-desktop` with `lychee-pi`, which bring `lychee-apps`. With a `.deb` file as its argument it installs that file instead, together with the `lychee-pi` of the same version, which must lie next to it, and `lychee-apps`, our own apps and `lychee-goose` when they are there.

It looks at the system, not the model, since the image is made on a computer that is no Pi: only Raspberry Pi OS (`/etc/rpi-issue`), 64-bit, without the Raspberry Pi desktop (`rpd-wayland-core` or `rpd-x-core`). It refuses anything else, before it changes anything.

The package repository lives on the `gh-pages` branch and is published with GitHub Pages. On every push to `main`, GitHub Actions (`.github/workflows/package-repository.yml`) builds the packages, adds them to the repository (the last 5 versions of each stay), and signs it with the `LYCHEE_APT_KEY` secret (`packaging/repository.sh`). The public key is in `packaging/lychee-archive-keyring.asc`; the private key is kept outside the repository.

### 5.3 Only on Raspberry Pi OS Lite

Lychee Desktop is installed on Raspberry Pi OS Lite, or comes as a complete image (§5.4). Lite has nothing of a desktop, so every part Lychee needs is a dependency of the package: the login system and login screen, labwc, sound, network, VNC, fonts. We test on a fresh Lite card, so nothing works by accident because it happened to be installed.

- The basic apps of Raspberry Pi OS (browser, files, terminal, text editor, VLC, Geany) come with the metapackage `lychee-apps` (§5.1), except files and terminal, which the desktop itself needs. Thonny and OpenHantek are left out.
- The optional apps come through Market. Mail (Geary) and Calendar (GNOME Calendar) are recommended by the package and in the Dock; Their accounts are in Settings → Online accounts (§3.4). GTK 4 apps get the accent colour of the theme (`~/.config/gtk-4.0/gtk.css` and the `accent-color` setting).
- Mail keeps its passwords in the keyring (`gnome-keyring`). Version 48 does not offer apps a keyring that is made while it runs, as at someone's first login, and Mail then stops at once. `session/lychee-keyring.conf`, installed as `/usr/lib/systemd/user/gnome-keyring-daemon.service.d/lychee.conf`, lets the service start without its `secrets` part; D-Bus starts that when the first app asks. `tools/keyring-test.sh` tests it.
- Restarting, turning off and logging out sometimes took a minute and a half (1.15.1). Three programs can hang when they are told to stop: the Bluetooth media keys (`mpris-proxy`, BlueZ 5.82), the portal for documents (`xdg-document-portal` 1.20.3) and the search for network printers (`cups-browsed` 1.28.17). Their signal handlers call `g_main_loop_quit()`, which waits for a lock the program itself can hold at that moment. systemd ends such a program only after 90 seconds. `session/lychee-stop.conf` makes that 3 seconds for the first two, and `session/lychee-stop-printers.conf` 10 for the third, which still takes away the printers it found; both are drop-ins of these services (`…service.d/lychee-stop.conf`). The other services of the stick that catch signals themselves were looked at and do it safely. `tools/restart-test.py` found this (§5.5). A drop-in can go when its program is repaired.
- Raspberry Pi's Control Centre, panel and appearance settings are not installed; Settings takes their place.

### 5.4 Image

A ready-made image "Lychee Desktop for Raspberry Pi OS", **based on Raspberry Pi OS Lite**, with Lychee Desktop as the only desktop. Mind the name (see §8): the image must not be presented as Raspberry Pi OS itself.

**Now:** `tools/build-image.sh` builds a test image on a Pi. It downloads the newest Lite image, makes it 5 GB larger, installs all our packages and `lychee-goose` (with what they recommend, like Mail and Calendar; it stops when one of our apps is missing, since Setup has to work without the internet) in it with chroot, shrinks it again to what it holds plus 256 MB (the Pi grows it to the whole card on its first start, as Raspberry Pi OS always does), gives the free space back as zeros, turns on SSH and VNC (wayvnc) so a Pi without a screen can be set up from another computer, and packs it as `.img.zst` (zstd level 9; `--xz` makes a smaller `.img.xz`). On a Pi 5 zstd packs a gigabyte in about 25 seconds where `xz -6` takes about 160, for an image about 15% larger. Raspberry Pi Imager writes `.zst` images (since version 1.7). The first image (0.6.0, 17 December 2026) starts into Lychee Desktop, and Market updated it to the next version.

**What the first test taught us.** Raspberry Pi Imager offers its settings (user, password, Wi-Fi, SSH) only for the images it lists itself, not for "Use custom". Without them the image has a placeholder user with no login shell, Wi-Fi switched off (`WirelessEnabled=false` in NetworkManager, the Wi-Fi radio blocked), and an SSH notice that no user is set up yet. So the image has a first start of its own: **Setup** (§3.3) asks for the language, keyboard, time zone, Wi-Fi, theme, apps and the first person on the screen, and then logs in. With Imager's settings (through our list, below) Setup does not start. The first build also showed that 3 GB more room was too little (the build ran out of space), and that the package `rpd-common` turned on automatic login for the person who ran the build; the image now runs its commands with a clean environment and turns automatic login off. Later the image may move to **[rpi-image-gen](https://github.com/raspberrypi/rpi-image-gen)**, Raspberry Pi's own tool.

Because Lite has no desktop, Lychee brings everything it needs itself (see §5.3). Mind VNC: `raspi-config nonint do_vnc 0` only chooses wayvnc while labwc is running; before that it installs RealVNC for X11. So the image turns on `wayvnc.service` directly instead of through `raspi-config`.

The image keeps the first-start setup of Raspberry Pi OS (cloud-init), so Raspberry Pi Imager can set the user, password, Wi-Fi, SSH, time zone, keyboard and computer name.

**The list for Imager** (1.20.0). Imager offers those settings only for an image it knows from a list. Ours is `imager.json` on GitHub Pages (`https://mbgroen.github.io/LycheeDesktop/imager.json`), added in Imager with *App Options → Content Repository*. `tools/imager-list.py` makes it, in the [format of Imager](https://github.com/raspberrypi/rpi-imager/tree/main/doc/json-schema):

- `build-image.sh` writes `<image>.img.zst.imager.json` next to the image: the size and SHA-256 of the packed and unpacked image, the date, the models (Pi 4 and 5, 64-bit) and `init_format` `cloudinit-rpi`, the way of Raspberry Pi OS. It does so only when the image has cloud-init, `userconf` and the seed on the boot partition; a release goes into the list only with this file, so images up to 1.19.0 are never listed.
- `imager-list.py build` takes the newest full release with such a file (never a release candidate) and checks its size and checksum against GitHub's. The list also holds the two models, because Imager shows no model to choose without them. No interface settings (I²C, SPI …) or Raspberry Pi Connect are offered: not tried.
- `.github/workflows/imager-list.yml` publishes it on `gh-pages`, after the image of a release is built (`image.yml`), when a candidate becomes a full release or a release is deleted, and by hand. The package repository is on the same branch; both workflows pull and push again when the other was first.

What the first start does with the settings (checked by `tools/imager-test.sh`, which starts the image in a container with the files Imager writes): cloud-init renames the placeholder user with `userconf` in its early stage, before the login screen starts, turns `userconfig.service` off and sets the rest. So Setup does not start. Imager asks no language, so the system stays English until someone chooses one in Settings. Setup normally asks for the password of VNC again; without Setup, `lychee-firstnet` does that before `wayvnc` starts, once, using the mark `/var/lib/lychee/vnc-open` that only the image has.

**Releases.** Publishing a release on GitHub (for example `v0.8.0`) starts `.github/workflows/image.yml` on a GitHub Arm runner (`ubuntu-24.04-arm`, free for public projects): it builds the package and runs `tools/build-image.sh`, and attaches the `.img.zst` and its `.sha256` to the release as downloads. A file may be 2 GB at most; the packed image is about 1.5 GB. Started by hand (Actions → Image → Run workflow), it keeps the image as a download of the run for a week, for a test image without a release. Building on the test Pi still works for trying a change quickly.

**Wi-Fi without a cable.** Setup is reachable over VNC, but only once the Pi is on a network, and a freshly written card knows no Wi-Fi. `session/lychee-firstnet` (a root service, `lychee-firstnet.service`, turned on in the image only, and only at work while Setup is needed) gives two ways in. First, a file on the boot partition: `lychee-wifi.txt` with `country`, `name` and `password` lines (the image has `lychee-wifi-example.txt` to copy); the Pi joins that network and removes the file. Second, with no network after a minute, the Pi's own Wi-Fi network: NetworkManager's hotspot, "Lychee-Setup", password `lychee-setup`, the Pi at 10.42.0.1. Setup's Wi-Fi step says so; the networks it lists are those seen just before the hotspot opened (the chip cannot look while it is a network itself). Joining a network closes the hotspot first; when that fails, the hotspot opens again after a minute. Once Setup has made the first person, the service closes the hotspot and stops. The password is public, so anyone nearby could reach Setup in that time, as anyone with a cable could; it lasts only until Setup is done. *Planned: a captive portal.* A phone or computer that joins the hotspot asks whether the network has a sign-in page. When every name resolves to the Pi (NetworkManager's dnsmasq, `address=/#/10.42.0.1` in `dnsmasq-shared.d`), and a small web server on the Pi answers on port 80, the device opens that page by itself. The page explains the next step, and can show Setup right there: wayvnc can speak WebSocket, and noVNC (in Debian) shows it in the browser. Then no VNC app is needed at all. Captive portal windows on phones are limited, so the page also offers to open in the normal browser.

**Before the first test image:**

1. ✓ Session renamed to `lychee`, Lychee as the default desktop on request (0.1.2)
2. ✓ Lychee on Raspberry Pi OS Lite only, without the Raspberry Pi desktop or a switch, tested on a fresh Lite card (0.2.0)
3. ✓ Settings app: our own Control Centre (§3.3). What is still missing is in the [backlog](backlog.md)
4. ✓ Setup app for the first start, reusing the lists and controls of Settings: language, keyboard, time zone, Wi-Fi, theme, the apps to keep (3.27.0) and the first person, then it logs in; tested from start to finish on a freshly written card, with the Wi-Fi file (1.0.0-rc.1)
5. ✓ A login screen of our own (0.5.0): the last theme, the language of the person or a choice, the Pi's name, restart and turn off. A lock screen of our own (§3.2)
6. ◐ Market for the optional apps and updates (0.6.0), with readable versions (0.6.3); `lychee-apps` with the basic apps (1.3.0)
7. ✓ The Qt theme, so Qt apps match too, and a dark mode for every theme
8. More languages
9. ✓ Image build: a first test image with `tools/build-image.sh` (0.6.0) starts and updates; a first start of its own (Setup) and faster packing (zstd, a shrunk image), GitHub builds the image for every release, and the list for Raspberry Pi Imager (1.20.0)
10. Tests on a Pi 5 (8 GB), and on a Pi 4 as the slowest one, from a fresh card, with settings from Raspberry Pi Imager

## 6. Structure of the code

```
LycheeDesktop/
├── shell/                  Lychee Shell (QML on Quickshell)
├── session/                session, start script, labwc and login-screen settings, root helpers
├── themes/                 the built-in themes (themes.json); GTK, Qt and labwc themes
├── branding/               logo, wallpapers
├── apps/
│   ├── common/             shared by the apps: theme, languages, helpers, controls
│   ├── pilab/              Pi Lab (QML + Python)
│   ├── settings/           Settings (QML + Python)
│   ├── setup/              Setup, the first start of the image
│   ├── greeter/            the login screen
│   ├── market/             Market (QML + Python)
│   ├── backup/             Backup: the home folder, the whole system
│   ├── drives/             Drives: disks and cards
│   ├── assistant/          Pit Crew, the assistant (goose behind a fence)
│   ├── photos/             Photos: the photo library, editing and importing
│   ├── camera/             Camera Studio: photos, videos and timelapses
│   └── music/              Music: radio, your own music, media servers
├── packaging/              the packages (pi.files: what goes in lychee-pi), the package repository and the installer
├── tools/                  helper scripts for the test Pi
├── docs/                   this document and more
└── .github/workflows/      building and publishing the package
```

---

## 7. Roadmap and backlog

What is still to do and what is done is in the [backlog](backlog.md). How a change is made, tested and released is in the [workflow](workflow.md).

---

## 8. Risks and open points

| # | Point | Approach |
|---|---|---|
| 1 | **Depending on Raspberry Pi OS.** An update of their labwc, login screen or settings can affect us. | Change as few of their files as possible; test after every big Raspberry Pi OS update. |
| 2 | **Desktop choice at login.** Until 0.2.0 Lychee sat next to the Raspberry Pi desktop, with a switch button. | Done: Lychee is the only desktop, on Lite; the switch is gone. |
| 3 | **Keyring with automatic login.** Chromium asks to unlock the keyring. | Still to look into; known behaviour in the Raspberry Pi desktop too. |
| 4 | **Maintaining a shell of our own** | Keep it small: only what is in the mock-ups. No plugin system in version 1. |
| 5 | **Chromium theming** through GTK is limited | Accept it; maybe a Chromium theme of our own. |
| 6 | **Trademark and name.** "Raspberry Pi" is a trademark. | Write "Lychee Desktop for Raspberry Pi OS", never as if it comes from Raspberry Pi itself. Do not call an image "Raspberry Pi OS". Still check the name Lychee Desktop officially (EUIPO/BOIP). |
| 7 | **Licence** | Decided: code and images under **GPL-3.0-or-later** (`LICENSE`); a changed version is distributed under a name and logo of its own. |
| 8 | **Session name.** Until 0.1.2 the session was called `lycheeos`, from the LycheeOS days. | Done: renamed to `lychee` (`XDG_CURRENT_DESKTOP=Lychee`). The package moves the saved choice in `lightdm.conf`, the login screen, `~/.dmrc` and AccountsService on upgrade. |

### Decisions

- [x] **labwc + our own shell on Quickshell (route A)** — 15 December 2026
- [x] **Test machine:** Raspberry Pi 5 (8 GB) with Raspberry Pi OS, over SSH — 15 December 2026
- [x] **Raspberry Pi OS as the base, a desktop instead of a distribution of our own** — 16 December 2026
- [x] **Name: Lychee Desktop** — 16 December 2026
- [x] **Repository and project folder are called LycheeDesktop** — 16 December 2026
- [x] ~~Installs on any Raspberry Pi OS (with or without desktop)~~ → **Only on Raspberry Pi OS Lite, as the only desktop; our own Control Centre; no Raspberry Pi desktop and no switch** — 16 December 2026
- [x] **Themes before packages** (a visible result first; the packages then take the themes along at once) — 16 December 2026
- [x] **Our own apps and shell in all Raspberry Pi OS languages, following the system language** — 16 December 2026
- [x] **Package repository on GitHub Pages**, signed by GitHub Actions — 16 December 2026
- [x] **Licence: GPL-3.0-or-later** — 16 December 2026
- [x] **The repository is English; English is the source language of the interface** — 16 December 2026
- [x] **Code editor: Geany, or VS Code when it is installed** (instead of Thonny) — 16 December 2026
- [x] **Every app of our own gets a help with screenshots, built into the app so it works offline, from Markdown files that are also readable on GitHub** — 17 December 2026
- [ ] A domain name for the package repository (optional)
- [x] ~~Extend the themes to 5–6~~ → five built-in themes, and everyone can add their own — 22 December 2026
- [x] ~~Minimum: 2 GB or 4 GB of memory?~~ → the measure is a Pi 5 with 8 GB; less works, a Pi 4 with 4 GB a little slower — 25 December 2026
- [x] **AI assistant: goose as the engine, with a window and a terminal version of our own** ([plan](backlog.md#the-ai-assistant)) — 31 December 2026

---

## Sources

- [Trixie, the new version of Raspberry Pi OS](https://www.raspberrypi.com/news/trixie-the-new-version-of-raspberry-pi-os/)
- [Raspberry Pi OS moves to Wayland and labwc](https://www.tomshardware.com/raspberry-pi/latest-raspberry-pi-os-moves-the-desktop-over-to-wayland)
- [Debian wiki: NVIDIA](https://wiki.debian.org/NvidiaGraphicsDrivers) and [firmware](https://wiki.debian.org/Firmware)
- [labwc crashing with nouveau (Kicksecure forum)](https://forums.kicksecure.com/t/black-login-screen-crash-due-to-nouveau-gsp-killing-labwc/1556)
- [How wlroots 0.18 chooses how to draw](https://sources.debian.org/src/wlroots/0.18.2-3/render/wlr_renderer.c)
- [Quickshell](https://quickshell.org/about) · [Debian package](https://tracker.debian.org/pkg/quickshell)
- [rpi-image-gen (GitHub)](https://github.com/raspberrypi/rpi-image-gen)
- [pi-greeter (source of the login screen)](https://github.com/raspberrypi-ui/pi-greeter)
- [Debian wiki: Plasma 6](https://wiki.debian.org/Plasma%206)
