# Lychee Desktop — technical design

*Version 0.5 · 16 December 2026 · status: desktop for Raspberry Pi OS, installable with apt, utilities in progress*

Lychee Desktop is a **desktop for Raspberry Pi OS**, for the Raspberry Pi 4 and newer. You install it next to the normal Raspberry Pi desktop and choose which of the two you use. It is meant for home users and beginners (ease of use) and for makers and hobbyists (tools like Pi Lab). This document describes how we build it: the base, the parts, the structure of the code and the order of the work.

Design and mock-ups: [concept and mock-ups](https://claude.ai/artifact/Sxy8yPUpuwjBitMoq8neu1) (made when the project was still called LycheeOS).

### What changed since version 0.2

The first plan was a distribution of its own, based on Debian. On 16 December 2026 we decided to take **Raspberry Pi OS itself as the base** and make a desktop for it. That is why the name became **Lychee Desktop**. As a result:

- The kernel, firmware, `raspi-config`, the Control Centre, updates and Raspberry Pi Connect simply come from Raspberry Pi OS. We do not have to maintain them.
- What we deliver is a Debian package (`lychee-desktop`) from our own package repository. A ready-made image can still come later, but it is no longer the core.
- Parts that needed a distribution of our own are dropped or moved to later: btrfs with restore points, our own `os-release`, our own boot screen.

---

## 1. Principles

1. **A desktop, not an operating system.** Raspberry Pi OS stays underneath and stays Raspberry Pi's. We only build the layer you see: shell, apps and themes.
2. **Next to the normal desktop, not over it.** Lychee Desktop is a session of its own. The Raspberry Pi desktop keeps working and you switch with one button.
3. **Break nothing in Raspberry Pi OS.** We do not change their files when we can avoid it. Where we cannot (like the desktop choice at login), we keep it as small as possible and make it reversible.
4. **Light enough for a Pi 4 with 4 GB.**
5. **Everything in Debian packages.** Installing, updating and removing works with `apt`, like the rest of Raspberry Pi OS.

---

## 2. Base

| Part | Choice | Notes |
|---|---|---|
| Operating system | **Raspberry Pi OS (trixie), 64-bit** | Debian 13 with Raspberry Pi's package repository. The Desktop version; maybe later also on top of Lite. |
| Compositor | **labwc** (Wayland) | Already in Raspberry Pi OS and tested by the Raspberry Pi team on the Pi 4 and 5. We start it with our own settings. |
| Shell toolkit | **[Quickshell](https://quickshell.org/about)** 0.3 | From Debian **trixie-backports** (official Debian), so we do not build it ourselves. |
| Login | **lightdm** with the Raspberry Pi OS login screen | Works, with one quirk: the login screen ignores the desktop choice per user (see §8). |
| Package repository | **signed apt repository on GitHub Pages** | `https://mbgroen.github.io/LycheeDesktop/apt`, built and signed by GitHub Actions on every push to `main` (§5.2). |
| Supported hardware | Pi 4, Pi 400, Pi 5, Pi 500, CM4, CM5 | What Raspberry Pi OS supports. **4 GB or more recommended.** |

### Why not KDE Plasma or GNOME?

- There are current reports of **graphics bugs with Plasma 6 under Wayland on the Pi 4 and 5**.
- Plasma and GNOME are heavy for a Pi 4 and hard to change far enough to look like the mock-ups.
- labwc is already in Raspberry Pi OS and is small and stable. We put our own shell on top of it.

---

## 3. Architecture

```
┌──────────────────────────────────────────────────────────────┐
│  Apps:   Pi Lab · Setup · Settings · Workshop                 │  ← our own (Qt 6 / QML)
│          Files · Browser · Terminal · Text editor …           │  ← Raspberry Pi OS apps, in our theme
├──────────────────────────────────────────────────────────────┤
│  Lychee Shell:  top bar pills · shelf · Compass ·            │  ← our own (QML on Quickshell)
│                 quick panel · notifications · lock screen     │
├──────────────────────────────────────────────────────────────┤
│  Themes: Lychee · Blueberry · Kiwi  (QML, GTK, Qt, labwc)    │  ← our own
├──────────────────────────────────────────────────────────────┤
│  Session "Lychee Desktop": labwc with our settings           │  ← our own
├──────────────────────────────────────────────────────────────┤
│  Raspberry Pi OS: kernel, firmware, labwc, lightdm, PipeWire, │  ← Raspberry Pi
│  NetworkManager, BlueZ, raspi-config, Control Centre, apt    │
└──────────────────────────────────────────────────────────────┘
```

### 3.1 Session

A desktop session of its own (`session/`) that starts labwc with our settings and the shell. It takes over the basics of the Raspberry Pi desktop: keyboard layout, mouse pointer, graphics settings, screens (kanshi) and the usual helpers like the password prompt. With the **switch button** (`lychee-switch`) you go back and forth between Lychee Desktop and the Raspberry Pi desktop.

### 3.2 Lychee Shell

The fixed parts of the desktop, in **QML** on **Quickshell**. Quickshell does the plumbing (panels, system tray, notifications, links to network and sound); we write the design. Quickshell reloads QML files as soon as they change, so changes show at once.

Frosted glass (blur) needs a protocol labwc does not support yet; we use a plain, semi-transparent background. That is also better for the Pi 4.

| Part | What it does | State |
|---|---|---|
| Top bar pills | Logo (opens Compass), date and time with a calendar, status (temperature, Wi-Fi, sound, notifications) | ✓ |
| Shelf | Pinned apps, a dot for open apps, search field | ✓ |
| Compass | Search and launch, sums, actions | ✓ |
| Quick panel | Wi-Fi, Do not disturb, volume, Pi status, remote access, notifications, switch, log out, power | ✓ |
| Notifications | Pop-ups and a list (our own notification service) | ✓ |
| Bluetooth, brightness, dark/light | In the quick panel | later |
| Lock screen | In the same style, with `ext-session-lock` | phase 3 |

### 3.3 Our own apps

**QML for the interface**; the logic in **Python (PySide6)** where that helps makers join in.

| App | Purpose | Backend |
|---|---|---|
| **Setup** | The first start: language, desktop (also add the Raspberry Pi desktop or not), theme; user and Wi-Fi when Raspberry Pi Imager did not set them | Pages shared with Settings; `apt` for the Raspberry Pi desktop |
| **Settings** | Our own version of Raspberry Pi's Control Centre: screen (resolution, scale, rotation), login (automatic login, which desktop starts), theme, language, and the Pi's interfaces and access | `wlr-randr`/kanshi, `raspi-config nonint`, NetworkManager, PipeWire, our helpers; a button to the Control Centre for what we do not rebuild |
| **Pi Lab** | GPIO pins, interfaces, sensors, starter projects | `gpiozero` + `lgpio`, `smbus2` (I²C scan), `raspi-config nonint` |
| **Workshop** | Installing apps from a small, checked selection | apt through PackageKit and Raspberry Pi's "Recommended Software" list; Flatpak optional |

**No double work.** Every setting lives in one place, with one helper behind it, and is shown wherever it is useful:

| Setting | Helper | Shown in |
|---|---|---|
| I²C, SPI, serial, 1-Wire | `lychee-interface` | Pi Lab → Interfaces, and the same page in Settings |
| SSH, VNC, Raspberry Pi Connect | `lychee-access` | Quick panel → Remote access, and the same page in Settings |
| Date, time, time zone | `lychee-time` | Calendar under the clock, and the same controls in Settings |
| Desktop that starts | `lychee-login-choice` | Quick panel (switch), Setup, Settings |
| Theme | `lychee-theme` | Quick panel, Compass, Setup, Settings |

A page that exists already is reused (one QML component), not built a second time.

### 3.4 Utilities for the Pi

This is where Lychee Desktop makes the difference: graphical utilities for what Raspberry Pi OS now does through the terminal, `raspi-config` or text files. What Raspberry Pi's Control Centre already does well, we do not rebuild; we link to it.

In the order we build them:

| # | Utility | What it does | Backend |
|---|---|---|---|
| 1 | **Pi health** | Warns in the quick panel about too little power, overheating or throttling. Overview with temperature, clock speed, fan and (Pi 5) power use. | `vcgencmd get_throttled`, `measure_clock`, `pmic_read_adc`; sysfs |
| 2 | **Remote access** | SSH, VNC and Raspberry Pi Connect with one switch each; IP address with a QR code; the Pi's name; sharing a folder with a Mac or PC. | `raspi-config nonint`, `rpi-connect`, NetworkManager, Samba |
| 3 | **Pi Lab** | Pin map with live on/off, input/output/PWM and gpiozero code; turning I²C, SPI, serial and 1-Wire on; I²C scan that recognises known sensors; HAT detection; starter projects; examples open in Geany or VS Code. | `gpiozero` + `lgpio`, `smbus2`, `raspi-config nonint`, `/proc/device-tree/hat` |
| 4 | **Boot and storage** | Boot order (SD, USB, NVMe); copying an SD card to an SSD; updating firmware; config.txt made visual: screen rotation, overclock profiles with a cooling warning, overlays with explanations. | `rpi-eeprom-config`, `rpi-eeprom-update`, `/boot/firmware/config.txt` |
| 5 | **Camera Studio** | Live view, photo, video and timelapse. | `picamera2` |
| 6 | **Smaller things** | Backing up your home folder to USB; one update button (apt, firmware, Lychee). | `rsync`, PackageKit |

Pi health and remote access live partly in the quick panel and partly in **Settings**; Pi Lab and Camera Studio are apps of their own.

### 3.5 Existing apps

We use the apps of Raspberry Pi OS and give them a friendly name and our own icon in the shelf and Compass:

| Task | App |
|---|---|
| Files | PCManFM |
| Browser | Chromium (Raspberry Pi build, with hardware-accelerated video) |
| Terminal | LXTerminal |
| Text editor | Mousepad |
| Code | Geany; Visual Studio Code when it is installed |
| Media | VLC |

### 3.6 Themes

Three colour themes, applied the same way everywhere:

| Theme | Accent | Dark accent | Soft |
|---|---|---|---|
| **Lychee** (default) | `#B8304F` | `#8E1F3B` | `#FBE4EA` |
| **Blueberry** | `#3559C7` | `#233C8C` | `#E1E8FA` |
| **Kiwi** | `#11806A` | `#0B5E4E` | `#DDEFEA` |

Each theme consists of a **QML theme** for the shell and our own apps (`shell/Theme.qml`), a **GTK 3/4 theme** for Chromium and other GTK apps, a **Qt Widgets style**, a **labwc theme** for window frames, a **wallpaper** and **fonts** (Inter, Space Grotesk, JetBrains Mono).

Goal: in the Lychee session everything is one whole. Window frames, title bars and the buttons to close, minimise and maximise (labwc theme), and the buttons, switches and menus in apps (GTK and Qt) have the same colours and shapes as the shell, and follow the chosen theme.

The GTK and Qt themes only apply in the Lychee session, so the Raspberry Pi desktop keeps looking the same. The GTK theme is a single system setting for both desktops, so Lychee Desktop remembers the Raspberry Pi theme and puts it back when you log out or switch (`lychee-gtk`); an autostart entry in the Raspberry Pi desktop catches the case where that did not happen. When you switch themes, open apps get the new colours at once.

**Later:** 5 or 6 themes, for example an orange one. That is why a theme is nothing more than a set of colours plus a wallpaper.

Our own apps read the colours of the chosen theme from `~/.config/lychee/colors` (written by `lychee-theme`) and follow it at once.

### 3.7 Languages

The shell and all our own apps support the same languages as Raspberry Pi OS and follow the system language. Texts that Raspberry Pi OS itself provides, like those in the Control Centre, are already translated.

**English is the source language**: every text in the code is English, and each part has its own translations in an `i18n` folder, one file per language:

| Part | Texts in the code | Translations |
|---|---|---|
| Shell | `I18n.tr("Do not disturb")`, `I18n.tr("%1 °C").arg(t)`, `I18n.trn("1 new notification", "%1 new notifications", n)` | `shell/i18n/<language>.json` |
| Pi Lab (and later apps) | `qsTr("…")` in QML, `_("…")` in Python | `apps/pilab/i18n/<language>.json` |
| Menu entries | `Name=` / `Comment=` | `Name[nl]=` / `Comment[nl]=` in the same `.desktop` file |
| Session scripts | English | a few lines that follow `LANG`, as in `lychee-switch` |

A translation file is a flat list of `"English": "translation"`; for a plural the value is `["singular", "plural"]`. The language comes from `LANGUAGE`, `LC_ALL`, `LC_MESSAGES` or `LANG`, as set in Raspberry Pi OS: for `nl_NL.UTF-8` Lychee tries `nl_NL.json`, then `nl.json`, and a text without a translation stays English. Dates, days, months and decimal commas follow the system language through Qt.

Adding a language means copying `nl.json` to, say, `de.json` in both `i18n` folders and translating the values. `tools/i18n-check.py` shows what is still missing or no longer used.

Dutch is the first translation.

The repository itself is English: code, comments, file names, commands and documentation.

---

## 4. Updates and maintenance

| Topic | Approach |
|---|---|
| System updates | From Raspberry Pi OS: their updater and `apt`. We only show a notification and a button. |
| Lychee updates | Through our package repository, along with `apt upgrade` |
| Firmware | `rpi-eeprom-update` from Raspberry Pi OS, visible in Settings |
| Performance profiles | Later, through `raspi-config nonint` where possible |
| Restore points | Dropped for now: Raspberry Pi OS uses ext4. Maybe later with `timeshift` or in an image of our own. |

---

## 5. Delivery

### 5.1 The package

One package, `lychee-desktop` (architecture `all`), built by `packaging/build.sh`:

| Where | What |
|---|---|
| `/usr/share/lychee` | Shell, session settings, themes, branding and apps |
| `/usr/bin` | `lychee-session` (started by the login screen) and `lychee-switch` |
| `/usr/libexec/lychee` | Helpers that run as root: `lychee-login-choice`, `lychee-access`, `lychee-time`, `lychee-interface` |
| `/etc/sudoers.d/lychee-desktop` | Lets the sudo group run exactly those helper commands without a password |
| `/usr/share/wayland-sessions/lychee.desktop` | The session `lychee` on the login screen |
| `/etc/apt/sources.list.d/lychee.sources` and `/usr/share/keyrings/lychee-archive-keyring.asc` | Our package repository and its key, so updates keep coming |
| `/etc/xdg/autostart/lychee-pi-theme.desktop` | Gives the Raspberry Pi desktop its own app theme back |

The package depends on Quickshell, labwc, PySide6, lgpio and the rest, and recommends Raspberry Pi Connect, the camera tools, Geany or VS Code. Splitting it into several packages (shell, session, themes, apps) can come later if it helps.

### 5.2 Installing

```bash
curl -fsSL https://mbgroen.github.io/LycheeDesktop/install.sh | sudo sh
```

`install.sh` turns on Debian trixie-backports (for Quickshell; Debian only installs from it what you explicitly ask for) and our own package repository, then installs `lychee-desktop`. With a `.deb` file as its argument it installs that file instead.

The package repository lives on the `gh-pages` branch and is published with GitHub Pages. On every push to `main`, GitHub Actions (`.github/workflows/package-repository.yml`) builds the package, adds it to the repository (the last 5 versions stay), and signs it with the `LYCHEE_APT_KEY` secret (`packaging/repository.sh`). The public key is in `packaging/lychee-archive-keyring.asc`; the private key is kept outside the repository.

### 5.3 Ways to install

End goal: Lychee Desktop works on **any** Raspberry Pi OS installation, and keeps working whatever you choose.

| You have | You choose | Result |
|---|---|---|
| Raspberry Pi OS **with** desktop | Add Lychee | Both desktops, switch button in both |
| Raspberry Pi OS **Lite** (no desktop) | Only Lychee | Only Lychee, with the basic apps it needs |
| Raspberry Pi OS **Lite** | Lychee and the Raspberry Pi desktop | Like the first row |
| Both desktops | Remove the Raspberry Pi desktop | Only Lychee; everything keeps working |

For that, these rules apply:

- `lychee-desktop` **never** depends on the Raspberry Pi desktop package itself (`rpd-…`). Everything Lychee needs, it asks for itself: labwc, the login screen, wayvnc, PipeWire, NetworkManager, a polkit agent, fonts.
- Basic apps (browser, files, terminal, text editor) go into a metapackage of their own, `lychee-apps`. For now the apps Raspberry Pi OS uses too; our own apps replace them later.
- The switch button and "Pi desktop" in the quick panel only show when that desktop is installed.
- If someone removes the Raspberry Pi desktop, Lychee makes itself the default session, so the login screen does not point to a session that is gone.
- Every way is tested on a fresh card before it goes into a release.

`install.sh` asks whether the Pi should start in Lychee Desktop from now on; `--default` or `--no-default` answers that beforehand, for example `curl -fsSL …/install.sh | sudo sh -s -- --default`.

### 5.4 Image

A ready-made image "Lychee Desktop for Raspberry Pi OS" made with **[rpi-image-gen](https://github.com/raspberrypi/rpi-image-gen)**, Raspberry Pi's own tool, **based on Raspberry Pi OS Lite**. Lychee Desktop is always on it and is the default desktop. On the first start the Setup app asks whether the normal Raspberry Pi desktop should be added (about 1 GB to download, so it needs internet); that can also be done or undone later in Settings. Raspberry Pi Imager cannot ask this itself: it only knows its fixed settings. Mind the name (see §8): the image must not be presented as Raspberry Pi OS itself.

Because Lite has no desktop, Lychee brings everything it needs itself (see §5.3): the login system and login screen, labwc, sound, network, VNC, fonts and, in `lychee-apps`, the basic apps.

The image keeps the first-start setup of Raspberry Pi OS (cloud-init), so Raspberry Pi Imager can set the user, password, Wi-Fi, SSH, time zone and keyboard. A small list for Imager on our GitHub Pages lets Imager show "Lychee Desktop" as a choice with those settings.

**Releases.** Making a tag and release on GitHub (for example `v0.2.0`) starts a build in GitHub Actions on an Arm runner: the package and the image are built and attached to the release as downloads, with checksums. A file may be 2 GB at most; a compressed image fits.

**Before the first test image:**

1. ✓ Session renamed to `lychee`, Lychee as the default desktop on request (0.1.2)
2. Lychee on Raspberry Pi OS Lite: everything it needs as dependencies, `lychee-apps` for the basic apps, tested on a fresh Lite card
3. Settings app: screen, login, theme, language, and the existing pages for interfaces, access and time (without double work)
4. Setup app for the first start, reusing pages from Settings; adding the Raspberry Pi desktop or not
5. A login screen and lock screen of our own
6. The Qt theme, so Qt apps match too
7. More languages
8. Image build with rpi-image-gen on Lite, the list for Raspberry Pi Imager, and the release workflow
9. Tests on a Pi 4 (4 GB) and a Pi 5, from a fresh card, with settings from Raspberry Pi Imager

---

## 6. Structure of the code

```
LycheeDesktop/
├── shell/                  Lychee Shell (QML on Quickshell)
├── session/                session, start script, labwc settings, switch, root helpers
├── themes/                 GTK, Qt and labwc themes
├── branding/               logo, wallpapers
├── apps/
│   ├── pilab/              Pi Lab (QML + Python)
│   ├── setup/              Setup (later)
│   ├── settings/           Settings (later)
│   └── workshop/           Workshop (later)
├── packaging/              the package, the package repository and the installer
├── tools/                  helper scripts for the test Pi
├── docs/                   this document and more
└── .github/workflows/      building and publishing the package
```

---

## 7. Roadmap

**How we work:** the owner does not program; Claude writes the code and the owner tests and decides. Small steps, each with a pull request and a test on the Pi.

| Phase | Goal | Result | State |
|---|---|---|---|
| **0a. Workshop on the Pi** | Something working, quickly | Shell with top bar, shelf, Compass, quick panel and notifications; a session of its own with a switch button; helper scripts for the test Pi | ✓ done |
| **1. Themes** | The Lychee look everywhere | Window frames and buttons (labwc), GTK and Qt themes, wallpapers, fonts, choosing and remembering a theme | in progress: labwc and GTK done, Qt still to do |
| **0b. Packages** | Installing with `apt` | Debian package, our own package repository, installer with the ways to install of §5.3 | in progress: `lychee-desktop` works on a clean Raspberry Pi OS and updates through our repository; ways to install still to do |
| **2. Pi health and access** | Useful quickly | Power and temperature warnings in the quick panel; SSH, VNC, Connect, IP with a QR code | ✓ done (sharing through Samba not yet) |
| **2b. Finishing the shell** | The desktop of the mock-ups | Bluetooth, brightness, pinning apps, windows in the shelf | |
| **3. First impression** | A pleasant start | Setup app for the first start, a login screen and lock screen of our own | next, before the first test image |
| **4. Maker** | Pi features | Pi Lab, Settings (our own Control Centre), boot and storage, Camera Studio | in progress: Pi Lab with pin map, PWM, interfaces and starter projects |
| **5. Workshop** | Installing apps | Workshop, update notifications | |
| **5b. Languages** | Lychee in every Raspberry Pi OS language | English source texts with translations for the shell and our own apps, following the system language | in progress: English and Dutch for the shell and Pi Lab; more languages welcome |
| **6. Beta** | Testing with others | Image based on Raspberry Pi OS Lite and releases built by GitHub Actions (§5.4), public beta, tests on Pi 4 and Pi 5, every way to install on a fresh card | |

---

## 8. Risks and open points

| # | Point | Approach |
|---|---|---|
| 1 | **Depending on Raspberry Pi OS.** An update of their labwc, login screen or settings can affect us. | Change as few of their files as possible; test after every big Raspberry Pi OS update. |
| 2 | **Desktop choice at login.** The Raspberry Pi OS login screen (`pi-greeter`) always starts lightdm's default desktop and ignores the choice per user. | The switch button sets that default (`user-session`) and restarts lightdm, through a small helper with a sudo rule for only these two choices. Maybe a login screen of our own later. |
| 3 | **Keyring with automatic login.** Chromium asks to unlock the keyring. | To look into in phase 3; known behaviour in the Raspberry Pi desktop too. |
| 4 | **Maintaining a shell of our own** | Keep it small: only what is in the mock-ups. No plugin system in version 1. |
| 5 | **Chromium theming** through GTK is limited | Accept it; maybe a Chromium theme of our own. |
| 6 | **Trademark and name.** "Raspberry Pi" is a trademark. | Write "Lychee Desktop for Raspberry Pi OS", never as if it comes from Raspberry Pi itself. Do not call an image "Raspberry Pi OS". Still check the name Lychee Desktop officially (EUIPO/BOIP). |
| 7 | **Licence** | Decided: code and images under **GPL-3.0-or-later** (`LICENSE`); a changed version is distributed under a name and logo of its own. |
| 8 | **Session name.** Until 0.1.2 the session was called `lycheeos`, from the LycheeOS days. | Done: renamed to `lychee` (`XDG_CURRENT_DESKTOP=Lychee`). The package moves the saved choice in `lightdm.conf`, the login screen, `~/.dmrc` and AccountsService on upgrade, and `lychee-switch` still accepts `lycheeos`. |

### Decisions

- [x] **labwc + our own shell on Quickshell (route A)** — 15 December 2026
- [x] **Test machine:** Raspberry Pi 5 (8 GB) with Raspberry Pi OS, over SSH — 15 December 2026
- [x] **Raspberry Pi OS as the base, a desktop instead of a distribution of our own** — 16 December 2026
- [x] **Name: Lychee Desktop** — 16 December 2026
- [x] **Repository and project folder are called LycheeDesktop** — 16 December 2026
- [x] **Installs on any Raspberry Pi OS (with or without desktop), Raspberry Pi desktop optional and removable; an image with a choice as the end goal** — 16 December 2026
- [x] **Themes before packages** (a visible result first; the packages then take the themes along at once) — 16 December 2026
- [x] **Our own apps and shell in all Raspberry Pi OS languages, following the system language** — 16 December 2026
- [x] **Package repository on GitHub Pages**, signed by GitHub Actions — 16 December 2026
- [x] **Licence: GPL-3.0-or-later** — 16 December 2026
- [x] **The repository is English; English is the source language of the interface** — 16 December 2026
- [x] **Code editor: Geany, or VS Code when it is installed** (instead of Thonny) — 16 December 2026
- [ ] A domain name for the package repository (optional)
- [ ] Extend the themes to 5–6 (later)
- [ ] Minimum: **2 GB** or **4 GB** of memory?

---

## Sources

- [Trixie, the new version of Raspberry Pi OS](https://www.raspberrypi.com/news/trixie-the-new-version-of-raspberry-pi-os/)
- [Raspberry Pi OS moves to Wayland and labwc](https://www.tomshardware.com/raspberry-pi/latest-raspberry-pi-os-moves-the-desktop-over-to-wayland)
- [Quickshell](https://quickshell.org/about) · [Debian package](https://tracker.debian.org/pkg/quickshell)
- [rpi-image-gen (GitHub)](https://github.com/raspberrypi/rpi-image-gen)
- [pi-greeter (source of the login screen)](https://github.com/raspberrypi-ui/pi-greeter)
- [Debian wiki: Plasma 6](https://wiki.debian.org/Plasma%206)
