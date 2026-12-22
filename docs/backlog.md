# Backlog

What is still to do and what is done, for the Raspberry Pi and for PCs (AMD64). "§" means a section of the [technical design](technical-design.md); how a change is made is in the [workflow](workflow.md).

**How we work:** the owner does not program; Claude writes the code and the owner tests and decides. Small steps, each with a pull request and a test on the computers it is for.

## The three lists

| List | What belongs there | Numbers | Tested on |
|---|---|---|---|
| [Shared](#shared) | Useful on both kinds of computer. Built once | 13, 14, 32 … | Pi and PC (see below) |
| [Raspberry Pi](#raspberry-pi) | Only for the Pi's own hardware or image | 22, 25 … | Pi |
| [PC](#pc) | Only for PCs and laptops, or for Debian underneath | PC1, PC2 … | PC; also a quick check on the Pi when it touches shared code |

- **Choosing a list:** when an item is useful on both, it is Shared, also when one of the two needs a little extra. When most of the work differs, it becomes two items.
- **Shared items** have the columns *Pi* and *PC*, with the version in which it was checked there. Until step 1 of the PC list is finished, a check on the Pi is enough; what is then still unchecked on a PC is tested in one round.
- **One item per session and per branch, built one after another:** there is one test Pi (`tools/to-pi.sh` overwrites `~/lychee`), and almost every item touches `packaging/VERSION`, the end of the `i18n/nl.json` files and `apps/settings/qml/Main.qml`. Start a session with "build backlog item N" or "build backlog item PC3"; it needs only the item and the sections it names.
- **The model column is a hint:** Sonnet for ordinary pages, Opus for root helpers, security and anything that writes to disks.
- **An item keeps its number.** A new Shared or Raspberry Pi item gets the next free number (they share one series), a new PC item the next PC number. When it is merged, move it to [Done](#done) with its version.

**Order:** 32, 33 and 34 (they make room for the PC and are tested on the Pi), then PC1. What PC1 finds decides where the packages come from and may change the rest of the PC list. After that, Shared, Raspberry Pi and PC items can take turns.

## To do

### Shared

| # | Item | What | Where | Model | State | Pi | PC |
|---|---|---|---|---|---|---|---|
| 13 | **VPN** | Add, connect and remove WireGuard and OpenVPN connections, also by importing the provider's file | Settings → Network (NetworkManager) | Opus (keys and a root helper) | planned | | |
| 14 | **Firewall** | A switch that turns a firewall on and off, keeping what you switched on (SSH, VNC, sharing) reachable | Settings → Network, a root helper | Opus (security) | planned | | |
| 16 | **Online accounts** | Accounts for mail and calendar: sign in once, the apps use it (research first) | Settings, a new page | Opus (stores passwords and sign-ins) | planned | | |
| 17 | **Family controls** | Limits for a child's account (research first) | Settings → Users and groups | Opus (security) | planned | | |
| 20 | **AI assistant** | An AI harness (an assistant that can also carry out tasks: read and change files, run commands, use tools) as an app, with a window and a command in the terminal. Proposal: [goose](https://github.com/aaif-goose/goose) (Apache-2.0, Linux Foundation's Agentic AI Foundation), which has an app and a CLI for any model provider, as `.deb` for arm64 and amd64 (about 125 MB; the CLI is a separate download). Alternative: [OpenCode](https://github.com/anomalyco/opencode) (MIT), more aimed at programming. First research and test on the Pi 5: whether it starts with the Pi's 16 KB memory pages, memory use, and how to install and update it (it is not in Debian's apt). Optional, installed through Market, never a dependency. The user chooses the model: an online service with their own key, or Ollama on a stronger computer in the network (models on the Pi itself are slow). It asks before it changes or runs something, and never gets password-free root. Also for PCs | Market; a Dock and Compass entry; `apps/` only if it needs a setup page | Opus (research first; it runs commands and holds keys) | planned | | |
| 24 | **More languages** | Lychee in every Raspberry Pi OS language, following the system language. English and Dutch are done for the shell and all our apps | the `i18n` folders (§3.7) | Sonnet | in progress | | |
| 28 | **AirPlay 2** | Playing on Macs, Apple TVs and HomePods. These only accept AirPlay 2 with a one-time pairing (they answer 403 to the AirPlay 1 that PipeWire's `module-raop-sink` speaks, whatever "Allow AirPlay for" says). To look into: [OwnTone](https://owntone.github.io/owntone-server/), which pairs with them, as the way the Pi's sound reaches them; its packaging for trixie; and showing them in Music and the quick panel again. For now Music and the quick panel hide them (§3.3, [AirPlay speakers](airplay.md)) | Music, the quick panel (§3.3) | Opus (research first) | planned | | |
| 32 | **Know the hardware** | One shared piece of code that says what this computer has (a Pi and which one, GPIO pins, battery, lid, backlight, touchpad, fan), read by the shell, the apps and the root helpers. Pages, tiles and apps that do not apply are hidden. Replaces the separate checks of `/proc/device-tree/model` and `IS_PI5`; a pretend computer can be chosen for tests | `apps/common`, `shell/`, `session/` | Opus (touches everything) | planned, first | | |
| 33 | **The `lychee-pi` package** | What only a Pi needs moves out of `lychee-desktop`: Pi Lab, Pi health, the boot and `config.txt` helpers with their sudo rules, and the Raspberry Pi packages. A Pi that updates must get `lychee-pi` by itself and lose nothing, with every way to update (`apt`, `apt-get`, Market, automatic updates) | `packaging/`, §5.1; extend `tools/apps-test.sh` | Opus (upgrades) | planned, after 32 | | |
| 34 | **Neutral wording** | About 100 lines of interface text say "Pi" ("Turn the Raspberry Pi off?", "About this Pi"). Words that are right on every computer, or the name of the kind of computer from item 32; the Dutch translations and the help too | `shell/`, `apps/`, the `i18n` folders | Sonnet | planned, after 32 | | |

**Still to decide.** The labels above the Dock icons and under the top bar icons are glass with dark text (like the top bar pills) for now. The other candidate is the theme colour (`accentDeep`) with white text, which stands out more; the choice is in `Theme.labelInk` and the label backgrounds in `AppButton.qml` and `TopBar.qml`.

### Raspberry Pi

| # | Item | What | Where | Model | State |
|---|---|---|---|---|---|
| 22 | **Camera Studio** | An app for the Pi camera: live view, photo, video and timelapse | `apps/`, `picamera2` (§3.4) | Opus | planned |
| 25 | **Setup in the browser** | A captive portal: a phone or laptop that joins the Pi's own hotspot opens Setup in the browser by itself | `session/lychee-firstnet` (§5.4) | Opus | planned |
| 26 | **Lychee in Raspberry Pi Imager** | A small list on our GitHub Pages, so Imager shows Lychee Desktop as a choice and offers its settings | §5.4 | Sonnet | planned |
| 27 | **Public beta** | Testing with others, on a Pi 4 and a Pi 5, with every way to install on a fresh card | §5.2 to §5.4 | Sonnet | in progress: GitHub builds an image for every release, and a first test image started on a Pi 5 |

### PC

Debian 13 (trixie) for amd64, on PCs and laptops (§2.1). This list replaces item 29 (x86-64). The steps: **1** it starts and works, **2** it is good on a laptop, **3** it is ready for others. Step 1 is tested in a virtual machine with Debian 13, except PC4; step 2 needs a real laptop.

| # | Item | What | Where | Model | Step | State |
|---|---|---|---|---|---|---|
| PC1 | **A trial on a bare Debian** | Does Lychee start on Debian 13 (trixie) without a desktop, in a virtual machine? Try both routes of §2.1: first with Raspberry Pi's package source added (the same versions as on the Pi; see what it brings along, whether it leaves Debian's own packages alone, and whether `raspi-config` does harm on a PC), then with Debian only (labwc 0.8.3, and a replacement for each missing package). The owner then chooses. The result is that decision and `docs/testing-on-the-pc.md`; the tools in `tools/` learn to reach a PC | `packaging/control.in`, `session/lychee-session`, `tools/lib.sh` | Opus (research first) | 1 | planned, after 32 to 34; the owner makes the virtual machine |
| PC2 | **The `lychee-pc` package and the installer** | What only a PC needs, in a package of its own; `install.sh` recognises Debian on a PC and refuses one with another desktop; `amd64` in our package repository | `packaging/`, §5.1, §5.2 | Opus | 1 | planned |
| PC3 | **Settings without `raspi-config`** | How much of this is needed follows from PC1. Name, language, keyboard, Wi-Fi country, automatic login, start to desktop or console, startup picture, SSH and VNC, the Debian way. On a Pi, `raspi-config` stays | `session/lychee-system`, `lychee-access`, `lychee-setup`, `settings.py` | Opus (root helpers) | 1 | planned |
| PC4 | **Common PC hardware** | On real computers, not the virtual machine: graphics of Intel and AMD, Wi-Fi and Bluetooth firmware, sound; what to do with NVIDIA (research first) | `lychee-pc`, `session/lychee-session` | Opus | 1 | planned |
| PC5 | **Battery** | Charge and time left in the top bar and quick panel, warnings when it is low, power profiles (UPower, power-profiles-daemon). Shown wherever there is a battery | `shell/`, Settings → Power and lock | Sonnet | 2 | planned |
| PC6 | **Sleep and the lid** | Sleep by the menu, the idle time and the power button; what closing the lid does, also with an external screen; locked before it sleeps | `shell/LockScreen.qml`, Settings → Power and lock | Opus | 2 | planned |
| PC7 | **Laptop keys and touchpad** | Keys for brightness, sound, media and flight mode, with a picture on the screen; tapping, scrolling and gestures of the touchpad | `session/labwc`, `shell/`, Settings → Mouse and keyboard | Sonnet | 2 | planned |
| PC8 | **External screens** | Plugging in and removing a screen or dock: a sensible arrangement at once, remembered per set of screens; sharp on high-resolution screens | Settings → Screens, kanshi | Opus | 2 | planned |
| PC9 | **Hibernation** | Saving to the disk and turning off, and sleep that becomes hibernation. Needs enough swap space, and Debian normally blocks it while Secure Boot is on: offer it only where it works, and say why not | a root helper, Settings → Power and lock | Opus (writes to disks) | 2 | planned, after PC6 |
| PC10 | **Startup and firmware** | The Startup page for a PC: the start menu (GRUB) and which system starts; firmware updates (fwupd) in Market → Updates | Settings → Startup, Market | Opus (root helper) | 3 | planned |
| PC11 | **Copying the whole system** | Backup → Whole system for a PC: UEFI, GRUB, and disks above 2 TB | `session/lychee-copy` | Opus (erases disks) | 3 | planned |
| PC12 | **Installer on a USB stick** | An image that starts from USB, installs Debian with Lychee, and continues in Setup. Look into `live-build` with Calamares, and Debian's own installer; built by GitHub for every release | `tools/`, `.github/workflows/`, §5.4 | Opus (research first; erases disks) | 3 | planned |
| PC13 | **Public beta on PCs** | Testing with others on several laptops and PCs; a list of what works. After this the PC version is no longer called beta | `docs/` | Sonnet | 3 | planned |

## Done

Everything up to 1.3.1 was made for and tested on the Raspberry Pi.

The first steps, from before the numbered list:

- **Workshop on the Pi:** the shell with top bar, Dock, Compass, quick panel and notifications, a session of its own, and helper scripts for the test Pi.
- **Themes:** window frames, GTK 3/4 and Qt, wallpapers, fonts, light and dark mode.
- **Package:** `lychee-desktop` installs with `apt` on a clean Raspberry Pi OS Lite and updates through our own repository.
- **Pi health and access:** power and temperature warnings in the quick panel; SSH, VNC, Connect, and the IP address with a QR code.
- **Finishing the shell:** Bluetooth, brightness, pinning apps, windows in the Dock, the Wastebasket, icons on the desktop.
- **First impression:** a login screen and lock screen of our own; Setup for the first start.
- **Maker:** Pi Lab with pin map, PWM, interfaces and starter projects; Settings; boot order and bootloader.
- **Market:** installing apps, and update notifications.
- **Image:** built by GitHub for every release; Setup over Wi-Fi without a cable.

The numbered items (10 was split into 13 to 17):

| # | Item | Result | Version |
|---|---|---|---|
| 1 | **Sound and Bluetooth** | Settings pages for sound (devices, balance, volume per app) and Bluetooth (pairing, renaming, battery level) | 0.8.27 |
| 2 | **Power, screen lock and notifications** | Settings pages for both, and the power button (no suspend: the Pi cannot) | 0.8.28 |
| 3 | **Default apps and drives** | Default app per kind of file; mounting, ejecting and formatting drives | 0.8.29 |
| 4 | **Accessibility** | Screen reader, magnifier, high contrast, larger text, sticky and slow keys, on-screen keyboard | 0.8.33 |
| 5 | **Sharing a folder** | Folders shared with a Mac or PC through Samba | 0.10.0 |
| 6 | **One update button** | apt, firmware and Lychee in one place, and automatic updates | 0.11.0 |
| 7 | **SD card to SSD, config.txt** | Copying the system to another disk (Backup), and `config.txt` made visual (Startup) | 0.12.0 |
| 8 | **Overlay file system** | A system that forgets changes at restart (Performance) | 0.13.0 |
| 9 | **Help in every app** | A Help button with offline help in each app | 0.14.0 |
| 11 | **Settings in categories** | An overview with categories and search | 0.8.34 |
| 12 | **Make visuals look better** | The design language: one softer landscape everywhere, shadows, coloured icons, calmer windows | 0.15.0 |
| 18 | **Settings within reach** | A button in Compass and in the bottom row of the quick panel | 0.16.0 |
| 19 | **Own themes** | Changing, saving, sharing and importing themes ([themes.md](themes.md)) | 0.17.0 |
| 21 | **Setup on a fresh card** | The release candidate on a freshly written card: Wi-Fi from the file on the boot partition, then Setup from start to finish (language, time zone, the first person) | 1.0.0-rc.1 |
| 31 | **A Wastebasket that shows when it is full** | On the desktop and in the Dock the picture changes when something is in the Wastebasket, also when Files fills or empties it; one count for both (`Trash.qml`) | 1.1.0 |
| 15 | **Date and time formats** | A 24 or 12-hour clock and the first day of the week (Settings → Language and region), for the top bar, calendar, lock and login screen and GTK apps; automatic follows the language | 1.2.0 |
| 23 | **The `lychee-apps` metapackage** | The basic apps in a package of their own, which `lychee-desktop` recommends; on upgrade no app disappears (§5.1) | 1.3.0 |
| 30 | **Placing desktop icons freely** | Drag an icon anywhere on the desktop; from then on every icon stays where it is, also after a restart and on a screen of another size. The right-click menu puts them back in columns (`desktop-layout.js`) | 1.4.0 |
