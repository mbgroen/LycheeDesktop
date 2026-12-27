# Backlog

What is still to do and what is done, for the Raspberry Pi and for PCs (AMD64). "§" means a section of the [technical design](technical-design.md); how a change is made is in the [workflow](workflow.md).

**How we work:** the owner does not program; Claude writes the code and the owner tests and decides. Small steps, each with a pull request and a test on the computers it is for.

## The three lists

| List | What belongs there | Numbers | Tested on |
|---|---|---|---|
| [Shared](#shared) | Useful on both kinds of computer. Built once | 13, 14, 16 … | Pi and PC (see below) |
| [Raspberry Pi](#raspberry-pi) | Only for the Pi's own hardware or image | 22 … | Pi |
| [PC](#pc) | Only for PCs and laptops, or for Debian underneath | PC1, PC2 … | PC; also a quick check on the Pi when it touches shared code |

- **Choosing a list:** when an item is useful on both, it is Shared, also when one of the two needs a little extra. When most of the work differs, it becomes two items.
- **Shared items** have the columns *Pi* and *PC*, with the version in which it was checked there. Until step 1 of the PC list is finished, a check on the Pi is enough; what is then still unchecked on a PC is tested in one round.
- **One item per session and per branch, built one after another:** there is one test Pi (`tools/to-pi.sh` overwrites `~/lychee`), and almost every item touches `packaging/VERSION`, the end of the `i18n/nl.json` files and `apps/settings/qml/Main.qml`. Start a session with "build backlog item N" or "build backlog item PC3"; it needs only the item and the sections it names.
- **The model column is a hint:** Sonnet for ordinary pages, Opus for root helpers, security and anything that writes to disks.
- **An item keeps its number.** A new Shared or Raspberry Pi item gets the next free number (they share one series), a new PC item the next PC number. When it is merged, move it to [Done](#done) with its version.

**Order:** the installer on a USB stick (PC12) is there, so now the laptop items of step 2: PC16 (trying real sleep, by hand), then PC9 (PC1 to PC8, PC12 and PC15 are done: Lychee installs and starts on Debian, its settings work there, it brings the firmware of common hardware, and it installs from a USB stick). Shared, Raspberry Pi and PC items can take turns.

## To do

### Shared

| # | Item | What | Where | Model | State | Pi | PC |
|---|---|---|---|---|---|---|---|
| 36 | **Switch person from the lock screen** | The lock screen only takes the password of who is logged in: to let someone else in you log out first. Looked at with item 35: it needs LightDM to open the login screen next to the running session (`SwitchToGreeter` on its seat), which keeps your programs open while another person has their own desktop. To sort out: two desktops at once (sound, memory on a small Pi), VNC following the right screen, the first session staying locked, and coming back to it | `shell/lock.qml`, `apps/greeter`, `session/lychee-vnc` | Opus (security) | planned | | |
| 38 | **More in Drives** | Ideas from item 37, each only with the same protection: making, removing and resizing partitions; checking and repairing a file system (`Check` and `Repair` of UDisks); an encrypted drive when formatting, and opening one in Drives itself; writing an image to a stick or card | `apps/drives`, `apps/common/udisks.py` | Opus (erases disks) | idea | | |
| 16 | **Online accounts** | Accounts for mail and calendar: sign in once, the apps use it (research first) | Settings, a new page | Opus (stores passwords and sign-ins) | planned | | |
| 17 | **Family controls** | Limits for a child's account (research first) | Settings → People and login | Opus (security) | planned | | |
| 20 | **AI assistant** | An AI harness (an assistant that can also carry out tasks: read and change files, run commands, use tools) as an app, with a window and a command in the terminal. Proposal: [goose](https://github.com/aaif-goose/goose) (Apache-2.0, Linux Foundation's Agentic AI Foundation), which has an app and a CLI for any model provider, as `.deb` for arm64 and amd64 (about 125 MB; the CLI is a separate download). Alternative: [OpenCode](https://github.com/anomalyco/opencode) (MIT), more aimed at programming. First research and test on the Pi 5: whether it starts with the Pi's 16 KB memory pages, memory use, and how to install and update it (it is not in Debian's apt). Optional, installed through Market, never a dependency. The user chooses the model: an online service with their own key, or Ollama on a stronger computer in the network (models on the Pi itself are slow). It asks before it changes or runs something, and never gets password-free root. Also for PCs | Market; a Dock and Compass entry; `apps/` only if it needs a setup page | Opus (research first; it runs commands and holds keys) | planned | | |
| 24 | **More languages** | Lychee in every Raspberry Pi OS language, following the system language. Done for the shell, all apps, their help and the installer: English, Czech, Danish, Dutch, Finnish, French, German, Italian, Norwegian Bokmål, Polish, Portuguese (Portugal, Brazil), Spanish and Swedish (1.19.0); still to do: the other Raspberry Pi OS languages, and a check by native speakers | the `i18n` folders (§3.7) | Sonnet | in progress | | |
| 28 | **AirPlay 2** | Playing on Macs, Apple TVs and HomePods. These only accept AirPlay 2 with a one-time pairing (they answer 403 to the AirPlay 1 that PipeWire's `module-raop-sink` speaks, whatever "Allow AirPlay for" says). To look into: [OwnTone](https://owntone.github.io/owntone-server/), which pairs with them, as the way the Pi's sound reaches them; its packaging for trixie; and showing them in Music and the quick panel again. For now Music and the quick panel hide them (§3.3, [AirPlay speakers](airplay.md)) | Music, the quick panel (§3.3) | Opus (research first) | planned | | |

### Raspberry Pi

| # | Item | What | Where | Model | State |
|---|---|---|---|---|---|
| 22 | **Camera Studio** | An app for the Pi camera: live view, photo, video and timelapse | `apps/`, `picamera2` (§3.4) | Opus | planned |

### PC

Debian 13 (trixie) for amd64, on PCs and laptops (§2.1). This list replaces item 29 (x86-64). The steps: **1** it starts and works, **2** it is good on a laptop, **3** it is ready for others. It is tried on a real laptop, installed from a distance ([Testing on a PC](testing-on-the-pc.md)); what works there now is in §2.1.

| # | Item | What | Where | Model | Step | State |
|---|---|---|---|---|---|---|
| PC16 | **Try real sleep on the laptop** | PC6 went out tested only with a pretend logind. By someone at the test laptop: sleep and wake from the quick panel, the power button and the lid, also with another screen, Wi-Fi and sound after waking; the lock screen must be the first thing to see ([steps](testing-on-the-pc.md#sleep-and-the-lid-by-hand)). Fix what does not work. Sleeping and waking by the alarm clock works (24 December 2026); the steps by hand are left. Best before a release, and before PC9 | the test laptop, `shell/Sleep.qml` | Opus | 2 | planned |
| PC9 | **Hibernation** | Saving to the disk and turning off, and sleep that becomes hibernation. Needs enough swap space, and Debian normally blocks it while Secure Boot is on: offer it only where it works, and say why not | a root helper, Settings → Power and lock | Opus (writes to disks) | 2 | planned |
| PC10 | **Startup and firmware** | The page Startup for a PC: the start menu (GRUB) and which system starts; firmware updates (fwupd) in Market → Updates | Settings → Startup, Market | Opus (root helper) | 3 | planned |
| PC13 | **Public beta on PCs** | Testing with others on several laptops and PCs; a list of what works. Above all what PC4 could not try: AMD and NVIDIA graphics, and Wi-Fi, Bluetooth and sound of other makers than Intel (`tools/pc-hardware-test.sh`). After this the PC version is no longer called beta | `docs/` | Sonnet | 3 | planned |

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
| 32 | **Know the hardware** | One shared piece of code says what this computer has (which Pi, GPIO pins, battery, lid, backlight, touchpad, fan); the shell, the apps and the root helpers ask it, and hide or refuse what does not apply. A pretend computer can be chosen for tests (§2.1) | 1.5.0 |
| 33 | **The `lychee-pi` package** | What only a Pi needs in a package of its own: Pi Lab, Pi health, the boot, `config.txt` and interface helpers with their sudo rules, copying the whole system, and the Raspberry Pi packages. A Pi that updates gets it by itself; plain `apt-get upgrade` waits and loses nothing (§5.1). The home folder backup became a helper of its own, `lychee-backup` | 1.6.0 |
| 34 | **Neutral wording** | Interface text, translations and help say “computer” instead of “Pi”, so they are right on every computer; names of Raspberry Pi products and models stay, and Pi Lab too (§2.1) | 1.7.0 |
| 35 | **Login screen for several people** | A list of the people that fits many and long names, chosen by click, the arrow keys or Tab, with names and roles for a screen reader, and who logged in last is chosen. Switching person from the lock screen became item 36 | 1.12.0 |
| PC1 | **A trial on a bare Debian** | Lychee starts on Debian 13 with packages from Debian only, on a real laptop: the replacements, what labwc 0.8.3 lacks, and moving Wi-Fi to NetworkManager (§2.1). `ON=pc` lets the tools reach a PC | 1.8.0 |
| PC2 | **The `lychee-pc` package and the installer** | What a PC needs in a package of its own, with Debian's packages in place of those of Raspberry Pi OS (now in `lychee-pi`); `install.sh` recognises Debian on a PC and refuses one with another desktop; the network of Debian's installer goes to NetworkManager; `amd64` in the package repository; LightDM's login screen when ours does not start (§2.1, §5.1, §5.2) | 1.9.0 |
| PC3 | **Settings without `raspi-config`** | On a PC the name, language, keyboard, Wi-Fi country, automatic login, start to desktop or console, startup picture, SSH and VNC work the Debian way (`lychee-config`), and VNC goes on from the login screen to the desktop and back (`lychee-vnc`), as on a Pi, where `raspi-config` stays. `lychee-setup` can make the first person on Debian (§2.1) | 1.10.0 |
| PC4 | **Common PC hardware** | `lychee-pc` brings the firmware for common graphics, Wi-Fi, Bluetooth and sound; where the graphics chip does not work the desktop starts without it (`lychee-graphics`); NVIDIA with the free driver (§2.1). Tried on the laptop with Intel; AMD, NVIDIA and other makers come with PC13 | 1.11.0 |
| PC12 | **Installer on a USB stick** | An ISO that starts Lychee from a USB stick, to try it, and installs it with Calamares without a network, on the whole disk or next to another system; the first start continues in Setup. GitHub builds it for every release and first installs it in virtual machines, with Secure Boot and with a BIOS (§5.5). Not tried next to a real Windows; that comes with PC13 | 1.12.0 |
| PC5 | **Battery** | Charge and time left in the top bar and quick panel, warnings at 20%, 10% and 5%, and power profiles in the quick panel and Settings → Power and lock (UPower, power-profiles-daemon), wherever there is a battery (§3.1) | 1.13.0 |
| PC6 | **Sleep and the lid** | Sleep from Compass, the quick panel, the power button, the sleep key and after the idle time; what closing the lid does, also with another screen; the lock screen really shows before it sleeps (§3.1). Tested with a pretend logind; real sleep is still to be tried: PC16 | 1.14.0 |
| PC7 | **Laptop keys and touchpad** | Keys for brightness, sound, microphone, media and flight mode, with a picture on the screen; settings of its own for a touchpad (tapping, right-click, scrolling, ignoring while typing, off with a mouse); Music answers the media keys. No three or four finger gestures: labwc has none. Tested off-screen; the real keys and touchpad of the test laptop are not tried yet ([steps](testing-on-the-pc.md#keys-and-touchpad-by-hand)) | 1.15.0 |
| PC8 | **External screens** | A monitor, projector or dock works at once, side by side and with a fitting scale; the arrangement is remembered per set of screens; Super+P and the screen key; a screen can be left unused; a change you cannot read goes back; login screen and closed lid (§3.6). Tested off-screen with pretend screens; not tried yet with real monitors ([steps](testing-on-the-pc.md#external-screens-by-hand)) | 1.16.0 |
| PC15 | **Restarting no longer hangs now and then** | Restarting sometimes took a minute and a half, on the stick and possibly on every computer with Lychee: one of three programs of Debian (Bluetooth media keys, portal for documents, search for network printers) then hung while it stopped. systemd now ends it after 3 or 10 seconds instead of 90 (§5.3); 8 of 449 restarts of the stick hung before, measured with `tools/restart-test.py` (§5.5) | 1.15.1 |
| PC14 | **labwc 0.8.3** | On Debian *Show desktop* and snapping to a quarter work as on the Pi, and the list of Alt+Tab has our style; no shortcut had to be hidden (§2.1). Title bars without a gradient stay. Tested off-screen on the test laptop and, for what labwc 0.20 does, on the Pi | 1.16.0 |
| 13 | **VPN** | WireGuard and OpenVPN in Settings → Network: add with the provider's file (or WireGuard by hand), connect, disconnect, remove; a shield in the top bar while one is on (`apps/settings/vpn.py`, `lychee-vpn`, §3.4). Commands in a file are never run, and nothing goes around a VPN that takes all traffic. Tested in containers with servers of our own (`tools/vpn-test.sh`). Tried on a Pi by hand (24 December 2026, 1.19.0): a WireGuard connection, and VNC to the Pi on its WireGuard address, with the firewall on. Not tried yet: OpenVPN on a Pi, and the VPN on a PC | 1.18.0 |
| 14 | **Firewall** | A switch in Settings → Network: other computers cannot connect, except to SSH, VNC and shared folders when those are on; a firewall somebody set up themselves is left alone (`lychee-firewall`, nftables, §3.4). Tested in containers and on the Pi (`tools/firewall-real.sh`). Tried on the Pi by hand (24 December 2026): a restart with it on, and sharing folders with it on. Not tried yet: on the Pi AirPlay, IPv6 and the `.local` name; on a PC everything | 1.17.0 |
| 26 | **Lychee in Raspberry Pi Imager** | A list on our GitHub Pages (`imager.json`), made from the releases, so Imager shows Lychee Desktop and offers its settings (user, Wi-Fi, SSH, time zone, keyboard, name); VNC asks for a password again for a user from Imager (§5.4). Checked in a container (`tools/imager-test.sh`). Goes live with the first full release from 1.20.0; not tried yet with a real Imager and SD card | 1.20.0 |
| PC11 | **The app Backup** | The page Backup of Settings became an app for the Raspberry Pi and PCs: the home folder to a USB drive and back, and the whole system to another disk that starts, now also on a PC (UEFI, Secure Boot, disks above 2 TB) and on a Pi to the built-in card reader. For this computer or a second one. BIOS, encryption, LVM and other systems on the same disk are refused (§3.4). Tested on files that act as disks and in virtual machines; a Pi 5 copied to a USB hard disk starts from it (24 December 2026). Not tried yet: a real PC, and writing to a card in the built-in reader of a Pi | 1.21.0 |
| 37 | **The app Drives** | The page Drives of Settings became an app for the Raspberry Pi and PCs: every disk with its partitions, names, space and health (SMART, only when the disk tells it), and for drives that the system does not use open, eject, rename (keeps the files) and format. What happens when you plug one in is in Settings → Default apps. A search in Settings opens the apps Drives and Backup. Tested with the real UDisks on files that act as drives, and with pretend disks. No more rights than before | 1.22.0 |
| 39 | **A calmer Settings** | The categories arranged anew (Display, Devices, Network, Apps, People and security, System); VPN and Firewall have pages of their own, and Firewall says what stays reachable. What they do is unchanged | 1.23.0 |
| 40 | **Fix: two buttons run into each other in Remote access** | A choice (`Seg`) is now as wide as its texts; a setting with a control too wide to sit beside its explanation (long language, large text) puts it underneath; where there is still no room the text gets smaller. Looked at in Dutch, German, Finnish and Swedish off-screen and measured in all 14 languages | 2.0.0-rc.2 |
| 41 | **Built-in disks in Drives and Backup** | A second disk in the computer that the system does not use can be opened, renamed and formatted in Drives (with the password of an administrator, no eject), and the home folder can be backed up to it, with a warning that this backup is lost with the computer; the copy of the system already could. Disks are marked *built in*. Tested with pretend disks and in containers, and on a PC in a virtual machine with a real second disk: opening with the password window, a home folder backup, and a copy of the system that starts up to the login screen (the copy was refused on every PC until 2.0.0-rc.6) | 2.0.0-rc.3 |
| 42 | **Fix: `sudo` cannot resolve the computer's name** | A PC installed from the USB stick had no line for its name in `/etc/hosts`: `live-build` dropped what the build wrote there. The stick now has the file among its own files, and installed computers get the line with the update (`lychee-config fix_hosts`). Tested in a pretend system and a container; the installed stick is checked by the GitHub run of the pull request | 2.0.0-rc.5 |
| 43 | **Nemo as Files** | Nemo in the place of PCManFM: two folders next to each other, tabs, a tree, packing and unpacking, in the look of our own apps, light and dark (design: §3.5). Folders, the Wastebasket, drives and other apps open in it; a Dock with PCManFM shows Nemo. The switch *Wastebasket in Files* is gone, since Nemo always shows it. GNOME Disks stays out. Every way to update brings Nemo (dry runs on the Pi), except `apt-get upgrade`, which waits as before. Tried on the real screen of a Pi 5, with a USB stick and dragging between two folders. Still to do by hand: a Pi 3 or 4, and the PC | 2.0.0 |
| 44 | **Horizon** | The look and use of everything renewed, in twelve parts ([below](#the-redesign-horizon)) | 2.0.0 |
| 45 | **Phosphor in Market** | Phosphor, our own app for connecting to other computers (VNC, RDP, SPICE, SSH, serial), is recommended in Market; our package repository passes on the packages of its releases, checked against its signature | 2.1.0 |

#### The redesign: Horizon

Item 44. The look and use of everything renewed for 2.0.0 (decided on 25 December 2026): one calm design with the landscape as the thread, the same through the shared parts. Measure: a Pi 5 with 8 GB stays fluid. Each part is a pull request with pictures from before and after; no function goes without asking.

| Part | What | Model | State |
|---|---|---|---|
| 1 | **Shared base**: one source for colours, letters, corners and movement; the same buttons and switches everywhere; *Less motion* | Opus | 2.0.0-rc.9 |
| 2 | **Windows**: round corners at the bottom too, the name of the app once | Opus | 2.0.0-rc.10 |
| 3 | **Dock, top bar, quick panel**: with the landscape, and fitting a small screen | Opus | 2.0.0-rc.11 |
| 4 | **Compass** over the whole screen, and it also finds settings and files | Opus | 2.0.0-rc.12 |
| 5 | **Choosing Wi-Fi in Settings** | Opus | 2.0.0-rc.13 |
| 6 | **Settings in nine groups**, 17 pages instead of 21, each piece of a joined page found by its old name | Opus | 2.0.0-rc.14 |
| 7 | **Backup and Drives**: My files and The whole computer, one step at a time; a drive by its name and free space, the technical things under Details | Sonnet | 2.0.0-rc.15 |
| 8 | **Market**: app of the week, Install on the card, one update button, a faster start | Sonnet | 2.0.0-rc.16 |
| 9 | **Music, Calendar, Pi Lab, help**: stations two next to each other, the time and the player on the landscape, the pin map fits a small screen, all of it with the keyboard | Sonnet | 2.0.0-rc.17 |
| 10 | **First start, login, lock screen**: they fit every screen, with the keyboard only too; *Readability* (larger letters, high contrast) and an eye for the password; the Wi-Fi password no longer on a command line | Opus | 2.0.0-rc.18 |
| 11 | **Files, Chromium, Terminal**: the Terminal in the colours of the theme, Chromium in the Lychee look also outside Raspberry Pi OS, Files with the corners of the design | Sonnet | 2.0.0-rc.19 |
| 12 | **Last round**: large text, small screens, German, the PC, all pictures, measuring again | Sonnet | 2.0.0 |

**Still to decide.** The labels above the Dock icons and under the top bar icons are glass with dark text (like the top bar pills) for now. The other candidate is the theme colour (`accentDeep`) with white text, which stands out more; the choice is in `Theme.labelInk` and the label backgrounds in `AppButton.qml` and `TopBar.qml`.
