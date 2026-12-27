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

### 2.1 PCs and laptops (beta)

Lychee Desktop will also run on PCs and laptops with an AMD64 (x86-64) processor. The first preparation is built (*Ask what the computer has*, below) and it has been tried on a laptop (*Lychee starts on Debian only*), and it installs from a USB stick (1.12.0, §5.5), or on an existing Debian with `install.sh` and the package `lychee-pc` (1.9.0, §5.1 and §5.2); the steps are in the [backlog](backlog.md#pc). Only 64-bit: Debian 13 has no installer for 32-bit PCs any more. The PC version belongs to **Lychee Desktop 2**.

**The base is a plain Debian 13 (trixie) without a desktop, with packages from Debian only** (decided on 22 December 2026). Raspberry Pi also publishes packages for PCs, and adding that source was the other choice (route A, to be tried first until then). It is not used:

| | Debian only (chosen) | With Raspberry Pi's package source added (not chosen) |
|---|---|---|
| For | Looked after by Debian, for PCs, with security updates; nothing of Raspberry Pi on a PC; one source less that can change under us | The same packages and versions as on the Pi: labwc 0.20.2, `rpd-common`, the Pixtrix theme and icons, the wallpapers |
| Against | labwc 0.8.3, and a replacement for every package under *Known differences* | Raspberry Pi makes its system for its own computers first, so how long and how well the PC packages are looked after is uncertain; brings Pi things along (`rpd-common` needs `raspi-config`) |

On a Raspberry Pi nothing changes: there the base stays Raspberry Pi OS Lite.

**One project.** The shell, apps and themes are QML and Python and the same everywhere, so there is one repository, one `develop` and one version number. The packages become:

| Package | For | Contents |
|---|---|---|
| `lychee-desktop` | both | The shell, themes, session and shared apps and helpers |
| `lychee-pi` (1.6.0, §5.1) | Raspberry Pi | Pi Lab, Pi health, boot order and bootloader, `config.txt`, the interfaces, and the packages of Raspberry Pi OS |
| `lychee-pc` (1.9.0, §5.1) | PC | The packages of Debian in place of those of Raspberry Pi OS, and moving the network to NetworkManager. Later hibernation and firmware updates |
| `lychee-apps` | both | The basic apps, as now |

**Ask what the computer has, not which processor it has** (1.5.0). `apps/common/hardware.py` is the only place that finds this out, from `/proc/device-tree`, `/sys` and the BIOS; pages, tiles and helpers never look at the model or architecture themselves (`tools/hardware-test.py` checks that).

| Who | How it asks |
|---|---|
| The apps (Python) | `computer()["gpio"]` |
| Settings (QML) | `computer.has.gpio`; a page with `needs: "pi"` in `apps/settings/pages.json` is there only on such a computer |
| The shell | `Computer.gpio` (`shell/Computer.qml`), asked again when the quick panel opens |
| Root helpers | The same file, run or imported from the package. They check for themselves and refuse what cannot be done here |

It tells: the name, the kind (`pi`, `laptop`, `pc`), which Raspberry Pi and its generation, and whether there are GPIO pins, a bootloader chip, starting from NVMe, a battery, a lid, a backlight, a touchpad and a fan, whether it can sleep (`mem` in `/sys/power/state`, and not turned off in systemd), and whether it runs from the stick of the installer. A battery in a wireless mouse does not count.

What that hides now: without GPIO pins Pi Lab (Dock and Compass) and the case fan; on a computer that is no Pi the warnings of Pi health, and in *Startup and speed* (there called *Startup*, `lacking` in `pages.json`) the performance, boot order, bootloader and `config.txt`; on a Pi 3 the boot order and bootloader; without a touchpad *Tap to click*; without a fan or power meter those numbers in the quick panel; on the stick of the installer *Lock*, *Sleep* and *Log out*, since nobody knows the password there. The battery is shown from 1.13.0 (*Battery* below); the lid and *Sleep* from 1.14.0 (*Sleep and the lid* below).

`LYCHEE_COMPUTER=laptop` (or `pi5`, `pi4`, `pi3`, `pc`) pretends to be another computer, for tests. Root does not listen to it.

**Words that are right on every computer** (1.7.0). Interface text, translations and help say *computer*, not *Pi*. *Pi* stays only where it is about Raspberry Pi itself: its products (Raspberry Pi OS, Connect, the official power supply), models (Pi 4, Pi 5) and Pi Lab. A sentence that only fits some computers asks what the computer has: with a battery, *Turn off* does not tell you to unplug the power.

**Lychee starts on Debian only** (tried on 22 December 2026, item PC1, on the [test laptop](testing-on-the-pc.md#the-test-laptop)): Debian 13.8 with Intel graphics (HD Graphics 3000), Quickshell 0.3 from trixie-backports and everything else from trixie. The login system starts the session, the shell draws on the graphics chip, and every page of Settings opens without errors. The off-screen tests in `tools/` that need no password pass there too, some after they learned what a PC does not have.

![Lychee Desktop on a laptop with Debian](screenshots/pc-desktop.png)

What takes the place of the packages Debian does not have (the dependencies of `lychee-pc`, `packaging/pc.control.in`):

| Raspberry Pi OS | On Debian |
|---|---|
| `rpd-common` | The parts Lychee uses, by name: `lxterminal`, `polkitd`, `pkexec`, `lxpolkit`, `gvfs`, `gnome-keyring`, `rfkill`, `brightnessctl` and a few more. Its `setup_env` is not needed |
| `pixtrix-icons` | `papirus-icon-theme` for the icons of apps, the pointer of `adwaita-icon-theme` (`lychee-session`, `lychee-labwc`) |
| `pixtrix-theme` | Nothing: GTK's own Adwaita lies under our GTK theme (`lychee-theme`) |
| `rpd-wallpaper`, `rpd-wallpaper-trixie` | Nothing: the landscape of the theme. Settings then offers no photos of its own, only those in Pictures |
| `raspi-config-core` | Our own `lychee-config` (below), with `console-setup`, `plymouth` and `iw` |
| `raspi-utils-core`, `python3-lgpio` | Nothing: only for a Pi |
| `pi-greeter` | `lightdm-gtk-greeter`, when our own login screen does not start |
| not named by us, but always there on a Pi | `appstream` (without it, and an `apt update` after it, Market has no apps) and `python3-yaml` (Market), now named by `lychee-desktop`; `accountsservice` (the language of each person) and `locales` |
| not on a Pi either | `qt6-image-formats-plugins` (WebP pictures in Music) |

The scripts choose by looking whether PiXtrix is there, so on a Pi nothing changes.

**labwc 0.8.3 is new enough to start and use Lychee**; our session files are for 0.20. What it does not know, it skips. So `lychee-labwc` asks `labwc --version`, and gives a labwc older than 0.20 another way to do the same; on a Pi nothing changes. `tools/windows-test.sh` checks that both do the same.

- *Show desktop* (no `ToggleShowDesktop`): the shell minimises the windows and brings them back, `shell/Windows.qml`.
- Snapping to a quarter (no `combine`): the quarters are regions, and the shortcut looks where the window is (`If` with `tiled` and `tiled_region`). An `If` inside another is not possible there, so they stand in a row.
- The list of Alt+Tab: `themerc` has the old names of the settings too, and the list shows the name of the app and the title. The chosen window has a border in the text colour, without the soft colour behind it, and there are no app icons.
- What stays different: title bars have one soft colour instead of a gradient, and dragging a window into a corner gives no quarter (the shortcuts do).
- It does not start where it cannot make a socket for Xwayland; only a test needed that.

**NetworkManager and Wi-Fi.** Installing `network-manager` does not touch a connection in `/etc/network/interfaces`, where Debian's installer puts it: NetworkManager leaves such a card alone (*unmanaged*), so Wi-Fi goes on working but Lychee shows none. `install.sh` therefore runs `lychee-netmove` (package `lychee-pc`). It moves only what is certain to work the same: a cable or Wi-Fi card that gets its address by itself, Wi-Fi with a WPA password or without one. Anything else (a fixed address, a bridge, WEP, commands of its own) stays, and it says so. It checks that NetworkManager reads the name and password the same way before it changes the file, and keeps the old one as `interfaces.before-lychee`. The move happens at the next restart, so an SSH connection does not break off during the install. `tools/netmove-test.py` tests it.

**Settings without `raspi-config`** (1.10.0). `session/lychee-config` (package `lychee-pc`) knows the same names and gives the same answers as `raspi-config nonint`, for the settings a PC has too. `lychee-system`, `lychee-access`, `lychee-setup` and Settings ask `hardware.py` whether this is a Pi: there `raspi-config` stays, elsewhere they use `lychee-config`. It has no sudo rule of its own.

| Setting | On Debian |
|---|---|
| Name | `hostnamectl`, and the name in `/etc/hosts` (a domain in it stays). `fix_hosts` adds the name and `localhost` when they are missing (below) |
| Language | Added to `/etc/locale.gen` next to the others, `locale-gen`, `update-locale` |
| Keyboard | `/etc/default/keyboard`, the answers of `keyboard-configuration`, and `setupcon` for the text console. `lychee-session` and `lychee-greeter-start` give the layout to labwc, since nothing else does on Debian |
| Wi-Fi country | `/etc/modprobe.d/lychee-wifi.conf`, and `iw reg set` for now |
| Log in automatically | `autologin-user` in `/etc/lightdm/lightdm.conf`, always as a line of its own, so that it wins from the files in `lightdm.conf.d`; for the console a drop-in of `getty@tty1` |
| Desktop or console | The default target of systemd |
| Picture while starting | The word `splash` in `/etc/default/grub`, then `update-grub`; when that fails the old file comes back. The picture is ours (*Start menu and start picture*, §5.5) |
| SSH | `ssh.service`. `openssh-server` is no dependency, because Debian turns it on as soon as it is installed: the switch installs it when it is not there |
| VNC | `lychee-vnc.service` (below) |
| The first person (`lychee-setup user`) | `useradd`, in the groups Debian's installer gives its first person, and `sudo` |

`tools/pcconfig-test.py` tests it on this Mac, `tools/pc-settings-test.sh` for real on the test PC.

**The own name in `/etc/hosts`** (2.0.0-rc.5). Without it `sudo` warns at every command that it cannot resolve the computer. The USB stick up to 2.0.0-rc.4 left it out: `live-build` uses its own `/etc/hosts` while it builds and then puts back the old one, so what a hook writes there is lost. `build-iso.sh` now puts `/etc/hostname` and `/etc/hosts` with the files of the stick. Computers that are installed already get the line with the update: the `postinst` of `lychee-pc` runs `lychee-config fix_hosts`, which leaves a file that has the name as it is. `tools/pcconfig-test.py` tests it, and `tools/iso-test.py` checks the installed computer.

**VNC on Debian.** Debian's `wayvnc` is only the program; the service, the keys and the password check on a Pi are Raspberry Pi's, and need a newer `wayvnc` that takes over an opened screen. `session/lychee-vnc` does the same for Debian's version. `wayvnc` runs all the time as the user `vnc`, who can do nothing else than read the passwords to check them. That user cannot reach the folder of the person whose screen it is, so `lychee-vnc` (as root) puts the socket of the screen in front in the private mounts of its service, tells `wayvnc` to attach to it, and does so again when another screen comes to the front (`/sys/class/tty/tty0/active` tells). So VNC goes on from the login screen to the desktop and back. On the login screen every person with a password may come in, on a desktop only the person it belongs to: PAM asks `lychee-vnc allowed`, and who may not see the next screen is sent away before it is shown. The service keeps its own list of viewers: Debian's `wayvnc` 0.9.1 crashes when it is asked for one (`client-list`) while another connection is still logging in, and VNC apps open two. The connection stays open while the screen changes (1.11.1). For that `lychee-vnc` gives `wayvnc` a copy of `/etc/wayvnc/config` without the login with a certificate (VeNCrypt): an app that refuses our own certificate hangs up in the middle of it, Debian's `wayvnc` keeps that viewer for ever and crashed on it at the next login or logout, which cut everybody off. What is left is RSA-AES, encrypted too, of RealVNC Viewer, TigerVNC (1.13 and newer) and Phosphor; apps that only know VeNCrypt, such as Remmina, cannot connect to a PC. Two rare cases remain that cannot be avoided from outside: another connection that is logging in, or a picture that is being sent, at the very moment the screen goes away. `wayvnc` then stops, systemd starts it again within a few seconds, and the app has to connect again. The keys are made when VNC is first turned on. The service is also called `wayvnc.service`, as on a Pi.

**The login screen.** Ours is used on a PC too. When it does not start, `session/greeter/autostart` starts `pi-greeter` or, where that is not there, `lightdm-gtk-greeter`: an X11 program, so through Xwayland, without a title bar (`rc.xml`), since closing it would leave an empty screen. This was tried off-screen on the laptop with a login screen that fails and a pretend LightDM.

Ours starts on the test laptop after logging out.

**Common PC hardware** (1.11.0).

*Firmware.* Many Wi-Fi, Bluetooth, graphics and sound chips need a file from their maker. Debian's installer only installs those for the computer it runs on, so another Wi-Fi stick, or the disk in another computer, would not work. `lychee-pc` therefore recommends them all (about 200 MB to download); recommends, because a Debian without `non-free-firmware` must be able to install Lychee too. `install.sh` adds that part of Debian (`debian-firmware.sources`) when it is not there. The firmware comes from Debian 13 itself, never from backports.

| For | Packages |
|---|---|
| Wi-Fi and Bluetooth (one package has both) | `firmware-iwlwifi` (Intel), `-realtek` (also network cards), `-atheros` (Qualcomm), `-mediatek`, `-brcm80211` (Broadcom), `-libertas` (Marvell, in Microsoft Surface; Debian adds `-marvell-prestera` to it) |
| Graphics | `firmware-intel-graphics`, `-amd-graphics`, `-nvidia-graphics`, `-misc-nonfree` |
| Sound | `firmware-sof-signed`, `-intel-sound`, `-cirrus`, and `alsa-ucm-conf` (a dependency) |
| Processor | `intel-microcode`, `amd64-microcode`: only the right one does something |

Not included: old Broadcom Wi-Fi that needs `firmware-b43-installer` or `broadcom-sta-dkms`, because those fetch or build their driver on the computer itself.

*A graphics chip that does not work.* labwc draws with OpenGL on the graphics chip. Without a chip that can do 3D (no render node) it draws with the processor by itself, but when there is one and OpenGL fails, it stops: a virtual machine without 3D, or an NVIDIA chip its driver cannot handle. You would come back at the login screen for ever. `session/lychee-graphics` (package `lychee-pc`) starts labwc for the desktop, the login screen and Setup. When labwc does not get as far as its start command, or crashes within a minute, it starts it once more with `WLR_RENDERER=pixman`, without the chip: slower, but everything works. It says so in the log (`journalctl -t lychee-graphics`), and tries the chip again at the next login. `WLR_RENDERER` in `~/.config/labwc/environment` comes first. With `lychee.graphics=simple` among the options of the kernel nothing uses the chip, the apps neither (§5.5). On a Raspberry Pi labwc is started directly, as before.

*NVIDIA* (looked into on 23 December 2026): Lychee uses the free driver `nouveau` with its firmware, and does not install NVIDIA's own.

| | `nouveau` (chosen) | NVIDIA's own driver, 550 in Debian 13 |
|---|---|---|
| For | Part of Debian's kernel, works with Secure Boot, nothing to build | Faster, for games and video |
| Against | Slower; with labwc on Debian 13 crashes are known on some chips (an RTX 4060, while an RTX 4070 was fine) | From `non-free`; is built again for every new kernel; needs a key of your own with Secure Boot; nothing for the newest chips (RTX 50) nor for those older than Maxwell |

Who wants NVIDIA's driver installs it as the [Debian wiki](https://wiki.debian.org/NvidiaGraphicsDrivers) says; `lychee-graphics` then lets labwc draw the pointer itself, which is otherwise invisible with that driver. When `nouveau` crashes only after a while, `WLR_RENDERER=pixman` in `~/.config/labwc/environment` and the kernel option `nouveau.noaccel=1` help. On a laptop with two chips labwc takes the one the computer starts with, usually Intel or AMD. A chip for which the kernel has no driver at all gives no desktop.

*Tried:* Intel graphics, Wi-Fi, sound and the Bluetooth adapter of the test laptop, with `tools/pc-hardware-test.sh`, and there also starting without the chip. **Not tried on a real computer:** AMD and NVIDIA graphics, and firmware of other makers; that is for the public beta (PC13). Chips newer than Debian 13 can need a newer kernel and firmware than it has.

**Not tried yet:** sleep (built in 1.14.0, tested with a pretend logind), and Bluetooth devices.

**Known differences** (package lists of 22 December 2026):

- *Raspberry Pi's source for amd64:* 888 packages, against 1533 for arm64; those in both have the same version, except three. Everything `lychee-desktop` depends on is there or in Debian (Quickshell 0.3 from trixie-backports, as on the Pi).
- *In neither for amd64:* `pi-bluetooth` and `rpicam-apps-core`, which we only recommend and a PC does not need.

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
| Top bar pills | Logo (opens Compass), date and time with a calendar (a click on a day opens Calendar on that day), status (updates when there are any, temperature, Wi-Fi, sound, the battery when there is one, notifications) | ✓ |
| Dock | Your apps (`~/.config/lychee/dock`, one app per line; `default` or no file: the standard apps), then the other open apps after a line; a dot for open apps, faint when minimised and wide for the window in front; click brings a window back or minimises it, middle click opens a new one; right click: keep in the Dock or take out, new window, close; drag to reorder; Compass can add an app too, and Settings → Appearance resets it. The Wastebasket can be at the end (`~/.config/lychee/dock-trash`): click opens it in Files, right click empties it, files dropped on it go into it; its picture shows when something is in it, with a badge for how many; the list on the left of Files always has it. At the start a round search button that opens Compass, where typing works at once; the Dock itself never takes the keyboard | ✓ |
| Compass | All apps over the whole screen, with category chips (the same groups as Market, from the apps' freedesktop.org categories, only those with apps). Typing finds apps, pages of Settings, actions, files and folders, and works out sums (§3.6, *Compass*). The keyboard is in its search field as soon as it opens | ✓ |
| Quick panel | The landscape with a greeting; Wi-Fi, Bluetooth, Do not disturb and Dark; the volume; one line about the computer; notifications; Settings, Lock and Turn off…, and pages one step deeper (§3.6, *The Dock, the top bar and the quick panel*). The choice of output (`Pipewire.preferredDefaultAudioSink`; WirePlumber remembers it), AirPlay speakers (a switch in that list: while `~/.config/lychee/airplay` says `on`, the shell runs `session/lychee-airplay`, which runs a second, client-only `pipewire -c` with `session/pipewire-airplay.conf` (with `stream.rules` in which every speaker matches exactly one rule, since two would add it twice: Apple devices get `stream.props = { lychee.airplay = "2" }` and are left out of the list, as in Music (`shell/Audio.qml` tracks the sinks, since a node's properties are only filled in then), each speaker in `~/.config/lychee/airplay-passwords` gets its `raop.password`, and a rule for the rest; it starts again when that file changes) that loads `libpipewire-module-raop-discover` (in `libpipewire-0.3-modules`, found through avahi-daemon), so the user's PipeWire never restarts) | ✓ |
| Notifications | Pop-ups and a list (our own notification service) | ✓ |
| Sleep and the lid | Only where `Computer.canSleep` or `Computer.lid`, so not on a Raspberry Pi, which cannot sleep (`shell/Sleep.qml`). Compass, the quick panel, the power button and its window, the sleep key, the idle time (never by default; not while sound plays) and the lid all go the same way: lock, wait until `lock.qml` says it covers every screen (`secure` of the session lock, and a first picture drawn on each screen), then `systemctl suspend`. Without a lock screen after 15 seconds it stays awake. When another program asks, `swayidle` (`before-sleep`) holds logind back until the lock screen shows, for the five seconds logind allows. A press of the power button that wakes it does not count. The lid: UPower tells when it moves, logind how it is. Choices: sleep (default), lock and screen off, or nothing. With another screen (default) it goes on there: `session/lychee-lid-screen` turns the laptop's own screen (`eDP`, `LVDS`, `DSI`) off, so all windows move, and on again as it was; unplugging that screen with the lid closed does after 10 seconds what closing the lid does. Awake with the lid closed for 30 seconds, it sleeps again. At the login screen the lid does what logind does by itself (sleep). The stick of the installer never sleeps by the lid. No root helper: logind allows the person at the computer all this. Hibernation is backlog PC9. Test: `tools/sleep-test.sh` | ✓ |
| Battery | Only where `Computer.battery` (`shell/Battery.qml`): charge, state and time left from UPower's display device (all batteries of the computer together, not the one of a mouse), in the top bar and the quick panel (its line about the computer; a click shows the power profiles); a warning at 20%, 10% and 5% while on the battery, once each, again after it was on mains (the last two are critical and also pop up with Do not disturb; the app is *Battery* under Settings → Notifications, where it can be turned off); and the power profiles of `power-profiles-daemon` (`powerprofilesctl`; the daemon remembers the choice), only where there is more than one. `tlp` in its place gives no profiles. What UPower does when the battery is nearly empty (turning off) is left as Debian sets it. Test: `LYCHEE_BATTERY="8 discharging 1200"` with `LYCHEE_COMPUTER=laptop`, or `ipc call battery simulate` | ✓ |
| Bluetooth | In the quick panel: on/off, the connected device, and on its page the paired and nearby devices (pair, connect, disconnect, forget). Quickshell talks to BlueZ; a small agent (`session/lychee-bluetooth-agent`) asks for a PIN, a code or a "yes" when a device needs one. A Bluetooth icon in the top bar while a device is connected | ✓ |
| Brightness | A slider in the quick panel, only for a screen with a backlight the Pi controls (the Raspberry Pi touch displays, `/sys/class/backlight`). The udev rule of `brightness-udev` lets the video group write it, so no root is needed. Not for HDMI screens (DDC/CI) | ✓ |
| Laptop keys | labwc binds the brightness, volume, mute, microphone, media and flight-mode keys (`session/labwc/rc.xml`, also while locked, and held keys repeat) to `qs ipc call keys …`; `shell/LaptopKeys.qml` does the work and shows a short picture above the Dock. All are bound by us: the default bindings of Debian's labwc 0.8.3 have the wrong key names (§2.1) and do nothing there. Brightness in steps of 5% (2% when dark, at least one level), only with a backlight; when the computer has changed it at the key itself (Linux does for an `acpi_video` backlight) the shell only shows it; volume in steps of 5%; media through MPRIS to the player that plays, else the last one (Music tells the desktop through `apps/music/mpris.py`). Flight mode: on most laptops the kernel (`rfkill-input`) switches the radios at the key itself, so the shell watches `rfkill event` and only switches Wi-Fi and Bluetooth when nothing changed | ✓ |
| Dark mode | A tile in the quick panel switches between light and dark; Settings → Appearance also has Automatic (dark from 20:00 to 7:00). Also an action in Compass | ✓ |
| Desktop icons | Simple filled icons in the colour of the theme (`FileIcon.qml`: a folder, the Wastebasket, a sheet with a sign for its kind); the Wastebasket has its lid on when empty and crumpled paper sticking out when something is in it; a long name takes two lines. What is in the desktop folder (`xdg-user-dir DESKTOP`, so `~/Bureaublad` on a Dutch Pi) shows on the background, only on the main screen, in columns from the top-left until an icon is dragged to another place; when they do not fit, the desktop scrolls sideways. From the first drag on, every icon stays where it is (`~/.config/lychee/desktop-icons.json`, by name): icons never cover each other (dropped onto one, it goes right next to it), a selection moves as a whole, a new file takes the first free place of the columns, or the spot where it was asked for (right click → new folder, or a file dropped from another app), and a renamed icon keeps its place. Each place is stored from the nearest edges of the screen, so on a screen of another size an icon keeps its corner; a smaller screen changes only what is shown, never the file (`desktop-layout.js`, `tools/desktop-icons-test.sh`). Right click → *Put the icons back in columns* forgets the places. Folders open in Files, app launchers (`.desktop`) start their app with `gio launch` and show its own icon, other files open with their default app (`xdg-open`) and get an icon after their kind (picture, video, sound, code, archive, other). One click selects, Ctrl+click adds or removes one, Shift+click selects a row, dragging over the empty desktop draws a box, Ctrl+A selects all; a double click or Enter opens, Escape deselects, F2 renames, Delete moves to the Wastebasket. The Wastebasket is an icon on the desktop too, unless `~/.config/lychee/desktop-trash` says `off` (Settings → Appearance): double-click opens it, right click empties it, files dropped on it go into it; its picture changes when it is not empty, also when Files or another app fills or empties it (`Trash.qml` counts `trash:///`, so other drives too, every 3 seconds, once for desktop and Dock); files dropped on a folder icon go into that folder. The mouse wheel scrolls the desktop sideways. Right click on the desktop: new folder, new text file (renamed in place at once), open the desktop folder; on an icon: open, rename, move to the Wastebasket. Files dropped on the desktop are moved there from the same disk and copied from another one (or with Ctrl); an icon dragged away takes its file along (to Files, or the Wastebasket in the Dock). A name that is taken gets a number; nothing is overwritten. The shell looks in the folder every 3 seconds (`Desktop.qml`) | ✓ |
| Login screen | Our own LightDM greeter in QML (`apps/greeter`): the landscape of the last theme, the time, the people of the computer (one: a picture letter and name; more: a list of up to five rows that scrolls, chosen with a click, the arrow keys also from the password, or Tab to the list; who logged in last is chosen, kept in `~lightdm/.cache/lychee-greeter/last-user`, unless LightDM names someone), a choice of language, **Readability** (larger letters and high contrast), the on-screen keyboard, the computer's name on the network, restart and turn off (asked twice). An eye shows the password. See *Start, login and lock on every screen* below | ✓ |
| Lock screen | In the style of the login screen (landscape, time, date, who is logged in, password with the eye), in your own text size and contrast, with `ext-session-lock`; the password is checked with PAM (`/etc/pam.d/lychee-lock`, which includes `login`). Locks from Compass ("Lock"), the quick panel, Super+L, before the computer sleeps and on `loginctl lock-session`. Idle: `swayidle` turns the screens off with `wlopm` (not the virtual screen of a Pi without a monitor, see *A Pi without a monitor*) and locks, as chosen in Settings → Power and lock (default: off after 10 minutes, locked when the screen turns off, with an optional delay after that); the same page says what the power button does (ask, shut down, sleep, lock, screen off or nothing; the shell holds an inhibitor for the power key, the sleep key and the lid, and labwc binds `XF86PowerOff` and `XF86Sleep`). Settings → Notifications has do not disturb, off per app and whether app and title show on the lock screen (`~/.config/lychee/notifications.json`). Settings → People and login can also lock right after an automatic login. The choices are in `~/.config/lychee/lock.json`; the shell (`LockScreen.qml`) applies a change at once. The lock screen itself (`shell/lock.qml`) is a small Quickshell program of its own, drawn in software: labwc on the Pi shows lock surfaces drawn by the graphics chip garbled. If it ever stops without the password, the screens stay locked (black) and the shell starts it again; a reload of the shell never unlocks. raspi-config's "Screen blanking" writes to `~/.config/labwc/autostart`, which the Lychee session does not run, so the two never fight: in Lychee, Settings decides | ✓ |

### 3.3 Our own apps

**QML for the interface**; the logic in **Python (PySide6)** where that helps makers join in.

| App | Purpose | Backend |
|---|---|---|
| **Setup** | The first start of the image, when Raspberry Pi Imager set no user: language, keyboard and time zone, Wi-Fi (country, network, password), theme, and the first person (name, user name, password); **Readability** for larger letters and high contrast, which go along to the new account; then it logs you in | The lists and controls of Settings; the root helper `lychee-setup`, which uses `lychee-system`, `lychee-time` and Raspberry Pi's own `userconf` (see below) |
| **Settings** | Our own Control Centre, with everything Raspberry Pi's has (see below) | `wlr-randr`/kanshi, `raspi-config nonint`, NetworkManager, PipeWire, CUPS, our helpers |
| **Pi Lab** | GPIO pins, interfaces, sensors, starter projects, chosen above the cards; the rows of the pin map shrink with the window and scroll when it is very small, and the arrow keys go through the pins and projects | `gpiozero` + `lgpio`, `smbus2` (I²C scan), `raspi-config nonint` |
| **Market** | Finding, installing, removing and updating software: the apps of the AppStream catalogue (Debian), our picks (Raspberry Pi's own apps and favourites, `apps/market/picks.json`; one that is not in Debian's catalogue gives its own name, texts and `icon`, and shows only when apt knows the package), under *Recommended* with an app of the week (a pick you have not installed, another one every week, kept in `~/.cache/lychee/market-week.json`; its picture comes from Debian as in an app's details, everything else needs no network), **Install** or **Open** on every card, and under Advanced every package | apt through the root helper `lychee-packages`; the bootloader through `lychee-boot` (see §4); Updates lists *Applications* (in the AppStream catalogue, or built from the same source as an installed one) apart from *System* (everything else, Lychee and the bootloader). One button, *Update all*, does both. The catalogue takes seconds to read, so Market keeps what it read (`~/.cache/lychee/market-catalogue.json`): that list shows at once, and is read again in the background when the lists of software have changed. the Pi fetches the lists of software daily (apt-daily) and the top bar shows when updates are waiting. Versions are shown short (`0.6.3`, `3.0.4`); the full version shows on hover and in an app's details |
| **Music** | Internet radio (popular stations of your country, search, favourites), the music in your Music folder by album, and media servers on the network (DLNA). Apple Music and Spotify are left to the web browser | GStreamer (`playbin`, through PyGObject) to PipeWire's default output, always at full strength. The speaker button chooses that output and turns AirPlay speakers on, the same setting as the quick panel (`wpctl set-default`, `~/.config/lychee/airplay`); the volume slider is the speaker's own volume (`wpctl set-volume`), which PipeWire sends to an AirPlay device, so there is one volume, not two. The stream goes to `pipewiresink` with `target-object` set to the chosen speaker (`default.configured.audio.sink`, never PipeWire's stand-in) and `node.dont-reconnect`/`node.dont-fallback`, so when that speaker goes away or refuses the music stops and never moves to another one. Macs, Apple TVs and HomePods only accept AirPlay 2 (they answer RTSP 403, whatever "Allow AirPlay for" says): `session/lychee-airplay` marks them by the model they announce (`device.model` `Mac…`, `iMac…`, `AppleTV…`, `AudioAccessory…` → `lychee.airplay = 2`) and Music leaves them out; AirPlay 2 is on the roadmap (§7). Only the chosen speaker is asked (`OPTIONS`); a 403 is shown with a message, and a 401 opens a password field that is checked (Digest, user `iTunes`) before it is kept. See [AirPlay speakers](airplay.md); [radio-browser.info](https://api.radio-browser.info) for stations (a click is counted when a station plays, as the service asks); mutagen for song tags and covers, kept in `~/.cache/lychee/music-library.json`; SSDP and the ContentDirectory `Browse` action for media servers, with Python's own library. Favourites in `~/.config/lychee/music.json`. Stations (two next to each other where there is room), albums, songs and folders are one stop for Tab, and the arrow keys choose in them (`qml/Roving.js`); Space presses what the keyboard is on, else plays and pauses |

**No double work.** Every setting lives in one place, with one helper behind it, and is shown wherever it is useful:

| Setting | Helper | Shown in |
|---|---|---|
| I²C, SPI, serial, 1-Wire | `lychee-interface` | Pi Lab → Interfaces (together with what is connected) |
| SSH, VNC, Raspberry Pi Connect | `lychee-access` | Quick panel → This computer → Remote access, and Settings → Access from outside |
| Date, time, time zone | `lychee-time` | Calendar under the clock, and the same controls in Settings |
| The clock of the login screen (24 or 12 hours) | `lychee-system greeter-clock` | The shell, after a change in Settings → Language and time |
| Theme | `lychee-theme` (the shell watches `~/.config/lychee/theme`) | Settings, Compass, Setup |
| Name, login, start, splash, language, keyboard, Wi-Fi country, fan, USB current, forgetting changes at restart (overlay file system) | `lychee-system` | Settings, Setup (through `lychee-setup`) |
| Boot order, bootloader updates | `lychee-boot` | Settings → Startup and speed |
| Backup of the home folder | `lychee-backup` | Backup |
| Speed profiles and extra hardware (`config.txt`), rotation at startup (`cmdline.txt`) | `lychee-bootconfig` | Settings → Startup and speed |
| Copying the system to another disk | `lychee-copy` (asks for your password) | Backup |
| Printers: adding, removing, default | `lychee-printers` | Settings → Printers |
| People and groups | `lychee-users` | Settings → People and login |
| Slow keys | `lychee-keys` | Settings → Accessibility |
| Sharing folders with a Mac or PC | `lychee-share` | Settings → Access from outside |
| Firewall | `lychee-firewall` | Settings → Access from outside |
| Certificates of OpenVPN | `lychee-vpn` | Settings → VPN |

A page that exists already is reused (one QML component), not built a second time.

**Settings has everything Raspberry Pi's Control Centre has**, which we leave out because it also sets themes and the panel of the Raspberry Pi desktop:

| Page | What | Instead of |
|---|---|---|
| Power and lock | With a battery: charge, time left and the power mode. When the screen turns off and locks, what the power button does, when the computer sleeps and what closing the lid does | rc-gui (screen blanking) |
| Notifications | Do not disturb, off per app, on the lock screen or not | — |
| Sound | Speaker and microphone, volume per app, balance, alert sound, AirPlay speakers | — |
| Bluetooth | Pairing, connecting, renaming, forgetting, battery level | — |
| Wi-Fi and network | The Pi's name and address, joining a Wi-Fi network nearby, known and hidden networks, the Wi-Fi country, a fixed address | rc-gui, rasputin |
| VPN | WireGuard and OpenVPN connections: adding from a file or by hand, connecting, removing | — |
| People | *Login*: your password, automatic login, lock after an automatic login; people (standard or administrator), their passwords, groups | rc-gui |
| About this computer | The model, the system and the versions, and a button to the updates in Market | — |
| Default apps | The app for web, mail, music, video, pictures, PDF and text, and for any single file type (`Gio.AppInfo`, kept in `~/.config/mimeapps.list`); what happens when a drive is plugged in | rc-gui (default browser) |
| Screens | Arrangement, mirroring, the main screen, resolution, scale, rotation; the size without a monitor (VNC) | raindrop, rc-gui |
| Access from outside | *Remote access*: SSH, VNC, Raspberry Pi Connect; sharing folders with a Mac or PC (I²C, SPI, serial and 1-Wire are in Pi Lab); *Firewall*: one switch, and what stays reachable | rc-gui (our existing pages) |
| Startup and speed | Desktop or console, splash screen; what the Pi starts from and the boot order; the bootloader version and its updates; *Performance*: speed profiles, temperature, fan, USB current limit, forgetting changes at restart (overlay file system); extra hardware and rotation while starting | rc-gui, raspi-config (Boot Order, Bootloader Version), `rpi-eeprom-update` |
| Language and time | Language, a 24 or 12-hour clock, the first day of the week, time zone, keyboard, Wi-Fi country | rc-gui, rasputin |
| Appearance | Theme, your own themes (change colours, add, save, remove), light or dark, text size, background, the Dock, the Wastebasket | pipanel (our own themes) |
| Mouse and keyboard | Speed, double-click, natural scrolling, left-handed, tap to click, pointer size, key repeat; *Keyboard shortcuts*: those of Lychee (Compass, switching and placing windows) to change or turn off, and shortcuts that start an app | rasputin, pished |
| Accessibility | High contrast, text and pointer size, magnifier, screen reader, on-screen keyboard, sticky and slow keys | — |
| Printers | Your printers with their queue; adding one that is found on the network (driverless, IPP Everywhere) or on USB, the default printer, a test page, removing | rpinters (CUPS) |

**Finding a page.** Settings starts with an overview (`apps/settings/qml/Overview.qml`): 17 pages in nine groups (Display and appearance, Network and internet, Sound, Devices, Apps and notifications, People and login, Power and lock, Accessibility, This computer; six categories and 21 pages until 2.0.0-rc.14), and a search field. `apps/settings/pages.json` is the one list of pages, for Settings and for Compass, with for each its name, file, icon and the words a search also finds it by (translated like the other texts); capitals and accents make no difference, and pages with the words in their name come first. A group with one page opens it at once, and says in a line what is there (`says`). Next to an open page all groups are on the left, the open one with its pages, and a button back to the overview. `settings.py --<page>` (for example `--screens`) opens a page at once. Every list is one stop for the Tab key: the arrow keys move in it, Enter opens, Alt+Left goes back and Ctrl+F searches. With large text the overview has two columns or one instead of three. `tools/settings-nav-test.sh` tests all of this.

**Pieces of a page.** What was a page of its own and now is part of another (Firewall in Access from outside, Keyboard shortcuts in Mouse and keyboard, Login in People, Performance in Startup and speed) is under `parts` of that page in `pages.json`, with its own name, words, icon and, when needed, `needs`. So its old name still works everywhere: `settings.py --firewall`, a search in Settings and Compass (which shows the page under the name) open the page and scroll to the piece. In the page a `PartHeading` with the same `part` marks the place; `SettingsPage.aimAt()` keeps it in view while the page is still filling. A long page has such headings anyway, with what few people need (shortcuts, extra hardware) at the bottom.

**How the pages work.** Screens keeps its choices per set of screens in the kanshi settings. The theme is chosen in Appearance (and in Compass); Settings is two clicks away: Compass has a Settings button next to its search field, and the bottom row of the quick panel starts with Settings, before Lock and Turn off…. (The names below are those of the pieces, which were pages of their own until 2.0.0-rc.14.) Since 0.4.0 there are Mouse and keyboard (pointer speed, double-click, natural scrolling, left-handed, pointer size, key repeat, and for a touchpad its own speed and scrolling, tap to click and drag, how to right-click, the scrolling speed, ignoring it while typing and off while a mouse is plugged in), Performance (the USB current limit on a Pi 5, a GPIO case fan on a Pi 4), changing your password (through `passwd`, so it asks for the current one) and the background (the landscape of the theme, a picture from Pictures, or one of the Raspberry Pi wallpapers: the package depends on `rpd-wallpaper` and `rpd-wallpaper-trixie`, which hold only the pictures). Mouse and keyboard choices are kept in `~/.config/lychee/input.json`; `session/lychee-labwc` puts them into a copy of our labwc settings in `~/.config/lychee/labwc`, which the session starts with, and labwc applies a change at once. labwc's libinput profile `touchpad` holds the touchpad's choices (a touchpad takes only that one, not `default`); before 1.15.0 those of the mouse were also the touchpad's, which the first time are copied over. labwc, both 0.8.3 and 0.20, has no gestures of its own for three or four fingers (it only passes pinch and swipe on to apps), and reading the touchpad ourselves would need the `input` group, with which any program could read what you type; so there are none. Printers uses CUPS, which the package recommends (with `avahi-daemon` to find network printers and `ipp-usb` for USB printers that print driverless); without it the page offers to install it. Listing printers and jobs and printing a test page work as you; adding, removing, the default printer, resuming and cancelling go through the root helper `lychee-printers`, so nobody needs the CUPS web page or the `lpadmin` group. A printer that cannot print driverless gets the driver CUPS suggests for it. Keyboard shortcuts lists Lychee's shortcuts from `session/labwc/shortcuts.json` (a new shortcut is one entry there, with its labwc actions); your changes and the shortcuts that start an app are kept in `~/.config/lychee/shortcuts.json`, and `lychee-labwc` writes them into the same copy of the labwc settings, with a default key you moved elsewhere switched off. Network (0.8.20) gathers the Pi's name (from `lychee-system`), its addresses with a QR code, the Wi-Fi networks it knows (order by `connection.autoconnect-priority`, forget, join a hidden network), the Wi-Fi country (also in Language and time) and a fixed IPv4 address per connection. It runs `nmcli` as you, as the quick panel does: polkit lets the person at the Pi change the network. Printers asks cupsd through its socket (`/run/cups/cups.sock`), not `localhost:631`: Raspberry Pi OS stops cupsd when it is idle and only the socket starts it again. CUPS learns ink and toner levels only while it prints, so for a printer that has none there yet Settings asks the printer itself (`ipp/supplies.test`, at most once a minute). On a PC `cups-browsed` adds network printers by itself, with an `implicitclass://` address: for those Settings takes the real address from `lpoptions`. Users and groups (0.8.26) lists the people (uid 1000 to 59999 with a login shell) and the groups they can join (the system groups of the first Raspberry Pi OS user, each with what it lets you do, and groups made here). Adding a person (standard or administrator), a new password, a new name, removing someone (keeping or deleting their files), joining and leaving groups and making or removing groups go through the root helper `lychee-users`. It has no sudo rule without a password, as that would let anyone at an unlocked desktop make themselves an administrator: an administrator unlocks the page with their own password, checked with `sudo -k -S -v`, and every change runs `sudo -k -S` with that password first on stdin and a new password after it, so no password is on a command line. The page locks when you leave it and after five minutes. The helper keeps an administrator on the Pi and never lets you remove yourself or your own administrator rights. Sound and Bluetooth (0.8.27, `apps/settings/devices.py`): Sound uses `pactl`, so it agrees with the quick panel (AirPlay 2 speakers left out there too); the input level bar reads the microphone with `parec` while the page is open, and the alert sound (`~/.config/lychee/alert-sound`, off by default) is played by the shell with each notification. Bluetooth talks to BlueZ over D-Bus and looks for new devices only while the page is open; pairing questions are asked by the shell's agent, in the quick panel.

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

**How Setup runs.** LightDM starts `session/lychee-greeter-start` for the login screen. When nobody can log in yet (every user from uid 1000 up has `nologin`, as the placeholder user of Raspberry Pi OS Lite has until Imager or `userconf` sets one up), it starts Setup instead, in a labwc of its own (`session/setup`), as the user lightdm. When Imager did set a user (cloud-init), the login screen starts as always. Setup may run `lychee-setup` through sudo (`lychee-setup.sudoers`), and that helper refuses everything once someone can log in. It makes the first person the way Raspberry Pi OS does: `userconf` renames the placeholder user and gives it a login shell, and `cancel-rename` removes the SSH notice, turns `userconfig.service` off and lets the Pi start to the desktop with a password. Setup applies the keyboard layout at once (labwc reads its environment again), turns Wi-Fi on once the Wi-Fi country is set, keeps the network as a system connection, and then logs you in through LightDM with the new password. Passwords go to the helper on stdin, never on a command line. `lychee-setup wifi-connect` passes the Wi-Fi password on, also on stdin, to `lychee-wifi-join`, which gives it to NetworkManager over D-Bus (until 2.0.0-rc.17 it was on the command line of `nmcli`, where every program could read it). It takes a connection that fails away again and answers with one word (`password`, `length`, `address`, `reach`…), of which Setup makes a sentence. What a network needs for its kind of security is in `apps/common/nmwifi.py`, which Settings uses too. VNC needs no password during Setup (there is nobody to log in as yet); once the first person exists, the helper turns its password check (PAM) back on. `setup.py --demo` shows it in a window and runs the helper with `--dry-run`, so nothing changes.

The apps share code in `apps/common`: the theme colours, languages and helpers (`lychee_app.py`), the controls (`qml/`), the drives (`udisks.py`) what the computer has (`hardware.py`, §2.1) and the interfaces (`interfaces.py`, `InterfaceSwitches.qml`), with shared translations in `apps/common/i18n`. Every app ends through `run_app`, which takes the window down before the application; the other way round Qt waits forever for the thread that loads pictures, and the closed app stays behind.

### 3.4 Utilities for the Pi

This is where Lychee Desktop makes the difference: graphical utilities for what Raspberry Pi OS now does through the terminal, `raspi-config` or text files. What Raspberry Pi's Control Centre already does well, we do not rebuild; we link to it.

In the order we build them:

| # | Utility | What it does | Backend |
|---|---|---|---|
| 1 | **Pi health** | Warns in the quick panel about too little power, overheating or throttling. Overview with temperature, clock speed, fan and (Pi 5) power use. | `vcgencmd get_throttled`, `measure_clock`, `pmic_read_adc`; sysfs |
| 2 | **Remote access** | SSH, VNC and Raspberry Pi Connect with one switch each; IP address with a QR code; the Pi's name; sharing a folder with a Mac or PC. | `raspi-config nonint`, `rpi-connect`, NetworkManager, Samba |
| 3 | **Pi Lab** | Pin map with live on/off, input/output/PWM and gpiozero code; turning I²C, SPI, serial and 1-Wire on; I²C scan that recognises known sensors; HAT detection; starter projects; examples open in Geany or VS Code. | `gpiozero` + `lgpio`, `smbus2`, `raspi-config nonint`, `/proc/device-tree/hat` |
| 4 | **Boot and storage** | Boot order (SD, USB, NVMe); copying an SD card to an SSD; updating firmware; config.txt made visual: screen rotation, overclock profiles with a cooling warning, overlays with explanations. **Done** (Settings → Startup and speed, and the apps Backup and Drives). | `rpi-eeprom-config`, `rpi-eeprom-update`, `rsync`, `/boot/firmware/config.txt` |
| 5 | **Camera Studio** | Live view, photo, video and timelapse. | `picamera2` |
| 6 | **Smaller things** | Backing up your home folder to USB (**done**, the app Backup); one update button (apt, firmware, Lychee; **done**, Market → Updates). | `rsync`, PackageKit |

Pi health is `shell/pi/PiHealth.qml`, which `Health.qml` loads only on a Raspberry Pi (elsewhere the file is not installed); the clock and fan speed are for every computer and in `Health.qml` itself.

Pi health and remote access live partly in the quick panel and partly in **Settings**; Pi Lab and Camera Studio are apps of their own.

**Drives** (`apps/drives`; a page in Settings until 1.22.0, and `settings.py --drives` still opens the app). `apps/common/udisks.py` asks UDisks2 over D-Bus as the logged-in user, so there is no root helper and no sudo rule; polkit allows it for the person at the desktop.

- *What you see first*: a disk is called by the names on it (the disk of the system by its maker), with its free space. Device, file system, folder, partitions and health are under **Details**; a disk that may fail says so at the top. With one thing on a disk, Open and Rename stand with Eject and Format; with more, each part has a line of its own.
- *Two sources.* `lsblk` (`apps/common/disks.py`) gives every disk with its partitions; UDisks gives the drives that may be touched. Only those get an id and buttons, the others can only be looked at. A built-in disk that the system does not use is one of them ("internal", `HintSystem` of UDisks): it stays under *In this computer*, cannot be ejected, and polkit asks for the password of an administrator (`lxpolkit`) to mount, rename or format it. The watcher of plugged-in drives leaves it alone. The window changes only when something is really different, so the keyboard keeps its place while a drive is busy.
- *What may be touched.* A drive that is mounted outside `/media`, holds swap, is in `fstab`, or is part of RAID or LVM is never listed as such, and every action looks the drive up again (the same one, still plugged in since) right before it changes something; when `lsblk` cannot tell, no drive may be touched.
- *Formatting* makes one partition (MBR, or GPT above 2 TB) with exFAT, FAT32 or ext4. The form shows the maker, the size and the names on the drive.
- *Renaming* (`SetLabel` of UDisks) keeps the files. The file system is unmounted for a moment, never by force, because its folder is called after its name. It works for exFAT, FAT32, NTFS, ext2/3/4, Btrfs and XFS, when the program UDisks needs for it is there. UDisks takes at most 11 characters for exFAT and FAT32; the name is checked before anything is changed or erased.
- *Health*: what UDisks already read from the disk itself (`Drive.Ata`, `NVMe.Controller`), without extra packages or rights. Lychee never starts a self-test. A stick, a card and some USB cases tell nothing, and then there is no such line.
- *Plugging in*: `session/lychee-drives` (started by `shell/Drives.qml`) does what `~/.config/lychee/drives.json` says: mount and notify with Open and Eject (the default), open it in Files, or nothing. That choice is a setting, so it is in Settings → Default apps, and a button in Drives opens it there (`settings.py --defaults --plugged`).
- *Finding it*: a search in Settings also finds the apps that were pages there, Drives and Backup (`apps` in `apps/settings/pages.json`), and opens them; the overview does not show them.
- *Tests*: `tools/backup-helper-test.sh` (the helper of the home folder backup), `tools/drives-test.sh` (the real UDisks, on a file that acts as a drive; `… disk <model> <GB>` on a real, empty USB disk) and `tools/drives-pages-test.sh` (the app, with pretend disks).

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
| UDP 6001 to 6010 | An AirPlay speaker asks PipeWire for the time on these ports before it plays |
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

**Startup and speed** (a page in Settings) and the app **Backup** (`apps/backup`; a page in Settings until 1.21.0, and `settings.py --backup` still opens the app). Reading needs no root: `rpi-eeprom-config` and `rpi-eeprom-update` (the user is in the `video` group), `lsblk`, and what the Pi started from (`/proc/device-tree/chosen/bootloader/boot-mode`). Changes go through the root helpers `lychee-boot` (boot order and bootloader) and `lychee-backup` (one helper, `lychee-boot`, until 1.6.0):

- *Boot order*: two choices, as in raspi-config — SD card first (`0xf461`, or `0xf41` without NVMe) or SSD/USB first (`0xf146`, `0xf14`), through `raspi-config nonint do_boot_order B1|B2`. The other drives stay a fallback; it works from the next restart. A change to the bootloader waits in the boot partition (`pieeprom.upd`) until then; a new boot order and a bootloader update each keep what the other one is waiting with.
- *Bootloader*: the version and whether a newer one is ready (`rpi-eeprom-update`); *Install at next restart* runs `rpi-eeprom-update -a`, *Cancel* `-r`. The settings in the EEPROM are kept.
- *Pages*: **My files** and **The whole computer**, one step at a time: without a disk `ConnectCard.qml` says what to connect and why, then the disks are cards to click (`DiskRow.qml`), then comes the chosen one with its free space and **Back up now**.
- *Backup*: `rsync` copies the home folder (without `.cache` and the Trash) to the folder `Lychee backup/<user>` on another drive, and `Lychee backup/<user>.json` notes when. That is a USB drive, a memory card or another built-in disk, never a disk the system runs from or uses (mounted outside `/media`, swap, `fstab`, RAID, LVM); a built-in one is marked as such, with a warning that the backup is lost with the computer. the helper mounts it for a moment when it is not mounted. On ext4 and other Linux file systems it keeps owners and links; on FAT, exFAT and NTFS only files and times. *Restore* copies back without removing anything and keeps files that are newer on the Pi. The chosen drive (by its UUID) is kept in `~/.config/lychee/backup.json`.
- *The whole computer* (`lychee-copy`, like SD Card Copier or `rpi-clone`): makes new partitions on another disk, copies `/` with `rsync -aHAXx` twice (the second round takes what changed meanwhile), then the boot partition, gives the copy its own numbers and checks both file systems. The old and the new disk can stay connected together. The app shows what `lychee-copy check` (without root) says: a reason why this system cannot be copied, or the space it needs.
  - *Safety.* It erases a disk and the copy holds everybody's files, so it has no sudo rule without a password. It refuses a disk that the system uses in any way (mounted outside `/media`, in `fstab`, swap, RAID, LVM), one that is too small, and one whose `DISK-SEQ` is not the one you chose: that number changes when a disk is taken out or another one takes its place. Nothing is erased before all of that is checked. It stops when its stdin closes (Stop, or the app goes away), waits until every program it started has ended, and wipes the partitions of a copy that is not finished, so no computer starts from half a system. The computer does not go to sleep meanwhile.
  - *On a Raspberry Pi*: to a USB or NVMe disk or a memory card, so also the built-in card reader when the Pi runs from another disk. MBR, so at most 2 TB is used; new `PARTUUID`s in `fstab` and `cmdline.txt`.
  - *On a PC*: to every kind of disk. GPT, so also above 2 TB; an EFI partition of 512 MB and one ext4 partition; new `UUID`s in `fstab`. In a chroot of its own mount namespace, without the variables of the firmware, it installs GRUB with Debian's signed shim, also at the place every computer looks (`EFI/BOOT`), and makes the start menu and an initramfs with the drivers for every computer. So the copy also starts alone in another computer, with Secure Boot as far as Debian supports it, and the start order of this computer is never changed. A swap partition becomes `/swapfile`, nothing hibernates to the old disk, and other disks in `fstab` get `nofail`.
  - *Refused on a PC*, before anything is erased: a start with BIOS, encryption (LUKS), LVM or RAID, a system on several partitions, and other partitions on the same disk (another system).
  - *For this computer or a second one.* For the same computer everything stays as it is. For a second one the copy gets a new `machine-id`, new SSH host keys and a new secret of NetworkManager, and VPN connections no longer start by themselves (a WireGuard key works in one place at a time). The firewall is the same in both. While changes are forgotten (overlay) nothing can be copied.
  - *Left out*: temporary files, the swap file, the random seed and a bootloader update that is waiting.
  - *Tests*: `tools/copy-test.sh` (files that act as disks, and a virtual machine with Secure Boot), and the test `copy` of `tools/iso-test.py` (an installed Lychee, copied with the app).
- *config.txt* (`lychee-bootconfig`): one block between two marks at the end of the file; the rest is never changed, and is kept once as `config.txt.before-lychee`. It only writes lines from its own list, so the sudo rule without a password cannot be used to load anything else. The speed profiles are for a Pi 5 (2.6 and 2.8 GHz) and a Pi 4 or 400 (2.0 GHz), stand under a `[pi5]` or `[pi4]` filter so they do nothing in another model, and never use `force_turbo`. Two extras that need the same GPIO pins are refused. Lines you wrote yourself are shown but left alone. `tools/bootconfig-test.py` tests it, without a Pi.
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

Apps get the theme through the system settings for the GTK and icon theme (`lychee-gtk`). The icon theme `Lychee` is Adwaita (which apps on Raspberry Pi OS Lite use) with its folders recoloured in soft shades of the accent colour by `lychee-theme`; window title bars have an icon theme of their own, `Lychee-apps`: the icons in `session/labwc/icons` (Files, Terminal, the text editor, Geany, VLC, the archive manager and the task manager: the same as in the Dock and Compass, so change them together with `shell/Apps.qml`) on top of the colourful Raspberry Pi app icons (PiXtrix; Papirus on a PC). `lychee-labwc` makes it. When you switch themes, open apps get the new colours at once.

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
- The login screen runs as another user and cannot read your files. `lychee-theme` sends an own theme to `lychee-system greeter-theme -` on stdin; that root helper runs the same check and writes a copy to `/var/lib/lychee/greeter`, and the login screen checks it once more when it reads it.
- Settings warns when text would be hard to read (white on the accent below 3 : 1, white on the dark accent or dark on soft below 4.5 : 1), but adds the theme.

The file windows are those of the system (the file chooser portal, `apps/settings/filewindow.py`). `tools/themes-test.sh` tests all of it.

**Windows** (2.0.0-rc.10). The title bar runs from the soft theme colour into the colour of the window (a gradient in the labwc theme), with the icon and the name on the left. That is the only place with the name of the app: a page starts with its own heading, and the help button is at its top right.

A window of a Lychee app has four round corners. labwc rounds only the two of the title bar; the two at the bottom are drawn by the app. Every app and the help use `apps/common/qml/AppWindow.qml` for that: a see-through window that paints its own background, with `corner` as its radius. What covers a whole window, such as a dimmed background, uses `corner` too. The corners are square when the window fills the screen. Three things in labwc belong to it:

- There is no line around a window (`border.width` 0 in `themerc`), since that would be square at the bottom. With high contrast there is one of 2, in the text colour, and the corners at the bottom are square.
- labwc draws no shadow in the open corners at the bottom, so `AppWindow` adds a little, which fades towards the tip. A window in the background has a shadow as large as the active one, only lighter: with a small one labwc leaves gaps in the corners at the top.
- A window on a half or a quarter of the screen keeps its round corners, because there is space around it. `notifyClient` is `never` in `rc.xml`; otherwise labwc makes the ones at the top square.

Windows of other programs (Files, Terminal, Chromium) have the same title bar and stay square at the bottom.

**Programs of others** (2.0.0-rc.19, part 11 of Horizon):

- *Files* follows the GTK theme (`themes/lychee/gtk-3.0`); its corners are those of `themes/design.json`. With high contrast GTK takes its own `HighContrast` theme for GTK 3 apps.
- *The Terminal* (LXTerminal) cannot take colours from the GTK theme: they are in `~/.config/lxterminal/lxterminal.conf`. `session/lychee-terminal`, run by `lychee-theme`, puts there the background and text of a card and the text of the theme, the 16 terminal colours and the letter (`terminal` and `mono` in `design.json`; `tools/design-test.py` checks the contrast). It only replaces colours that are still the standard ones or ones it wrote before (remembered in `~/.config/lychee/terminal.json`), and the letter only when it is the standard one. LXTerminal reads that file when it starts, and a new window of a running LXTerminal is made by that same process, so the shell starts every terminal with `--no-remote`. Open windows keep their colours; so does one opened from a window that was started another way, such as with *Open in Terminal* in Files.
- *Chromium* on a Raspberry Pi already uses the GTK theme and the system title bar, set by Raspberry Pi OS for new profiles. Elsewhere `session/lychee-chromium` sets the same, only when the user has no Chromium profile yet. Chromium writes its own first settings over a profile without the file `First Run`, so the helper makes that file too and puts the settings of `/etc/chromium/master_preferences` in the profile itself; the bookmarks Debian would import are left out. A profile that exists is not touched: *Settings → Appearance → Use GTK* and *Use system title bar and borders* do it by hand.

Test: `tools/terminal-test.py` (on any computer).

**The Dock, the top bar and the quick panel** (2.0.0-rc.11). The Dock (`shell/Shelf.qml`) has round ends, like the pills of the top bar (`Pill.qml`), and starts with one round button: search, which opens Compass. It never takes the keyboard, so the window you work in keeps it.

The quick panel (`shell/QuickPanel.qml`) has three parts:

- *The head*: the sky of `Landscape.qml` (without the hills) in round corners, with a greeting by the time of day and one line about the computer. The first name comes from the account (`getent passwd`), or it is the user name; the account `pi` gets a greeting without a name. With high contrast there is no landscape.
- *The middle*, which scrolls when there is no room: four switches (`Tile.qml`), the volume and brightness (`BigSlider.qml`, a click on the icon mutes), one line about the computer (`PanelRow.qml`: what is wrong with advice, else the battery, else that a Raspberry Pi is fine; on another computer nothing is measured, so it says nothing about that) and the notifications.
- *The foot*: Settings, Lock and Turn off….

What is behind these is a page in the same panel, with a button back: `QuickWifi`, `QuickBluetooth`, `QuickSound`, `QuickComputer` (problems, battery and power mode, the measurements, Remote access), `QuickRemote` and `QuickPower` (sleep, log out, restart, turn off). `ShellState.quickPage` says which one shows; it is loaded when it opens and gone when it closes, so looking for networks and devices stops too. A new page is a line in `pages` in `QuickPanel.qml` and a file; it may have `canSwitch`, `on` and `toggle()` for a switch in the head.

The panel stays above the Dock (`ShellState.shelfHeight`). Where that leaves little room (a screen of 1024 × 600, or large letters) everything is a bit lower (`low`), and the head and foot stay in place while the middle scrolls. The panel takes the keyboard when it opens: Tab goes along everything and brings it into view, Escape goes one step back and then closes it. Only when a Bluetooth device that pairs opens the panel by itself, it leaves the keyboard where it was. Test: `tools/panel-test.sh`.

**Compass** (2.0.0-rc.12). `shell/Compass.qml` is one window over the whole screen, on `Landscape.qml` with a light veil (one plain colour with high contrast). `shell/Search.qml` does the searching.

- *Browsing*: at most six apps in a row, with smaller icons on a low screen (under 760) and wider places with large letters. A click opens an app. The button with three dots, a right-click, a long press, the Menu key or Shift+F10 shows a card with what the app is, *Open* and *Keep in the Dock*. A click beside the apps or Escape goes back.
- *Keyboard*: the search field keeps it, so typing always searches. The arrow keys choose, Enter opens, and Tab goes along Settings and the categories. The shell itself says what is chosen, for people with a screen reader.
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
- *The lid* stays the work of `Sleep.qml` and `lychee-lid-screen` (§3.1). `screens.py` leaves a screen off that is off because of the lid, keeps the arrangement as it is with the lid open, and lets kanshi read its new settings only when the lid opens, since it would turn that screen on.
- *Windows* of a screen that is gone are moved by labwc, 0.8.3 too.
- *Login screen and Setup:* `screens.py login` does the same at the start and when a screen comes or goes, without keeping anything, and turns the screen in a closed lid off when there is another.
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

**Light and dark.** Every theme has a light and a dark mode: *Light*, *Dark* or *Automatic* (dark from 20:00 to 7:00), chosen in Settings → Appearance, with the quick panel tile or in Compass, and kept in `~/.config/lychee/mode`. The shell decides which one applies now and passes it to `lychee-theme`. In dark mode:

- the neutral colours (text, panels, cards, lines) turn dark, the same in every theme; the soft accent becomes a deep tint of the accent and the dark accent a light tint, so "dark accent on soft accent" reads well in both modes (from `themes/design.json`: soft = accent with 68 % of `#1C1B2B`, dark = accent with 58 % white);
- the landscape becomes a night: a dark sky in the theme's colours with stars and a smaller moon, the same hills in darker shades;
- GTK 3 apps get the dark version of our GTK theme (built on PiXonyx, the dark sister of PiXtrix), GTK 4 and libadwaita apps get `color-scheme` `prefer-dark`, Qt apps a dark colour scheme, and labwc dark window frames;
- the login screen shows the night landscape and a dark card (`lychee-system greeter-theme <theme> dark`).

**Controls that fit their texts** (2.0.0-rc.2). A choice (`apps/common/qml/Seg.qml`) is as wide as its longest text needs. A setting (`Setting.qml`) whose control leaves too little room for the explanation puts the control underneath. Where a choice still cannot get its width, its text gets smaller instead of running into the next one. A page does not give a choice a fixed width: it uses `Math.max(…, implicitWidth)`.

### 3.7 Languages

The shell and all our own apps support the same languages as Raspberry Pi OS and follow the system language. The login screen shows the language of the person logging in and lets you choose another one for that session (LightDM keeps it per person in AccountsService; Settings changes it together with the system language). Raspberry Pi OS makes only the chosen language usable, so `lychee-system languages` also makes the languages Lychee is translated into usable. Texts that Raspberry Pi OS itself provides, like those of the login screen, are already translated.

**English is the source language**: every text in the code is English, and each part has its own translations in an `i18n` folder, one file per language:

| Part | Texts in the code | Translations |
|---|---|---|
| Shell | `I18n.tr("Do not disturb")`, `I18n.tr("%1 °C").arg(t)`, `I18n.trn("1 new notification", "%1 new notifications", n)` | `shell/i18n/<language>.json` |
| Pi Lab, Settings (and later apps) | `qsTr("…")` in QML, `_("…")` in Python | `apps/<app>/i18n/<language>.json`, shared texts in `apps/common/i18n` |
| Menu entries | `Name=` / `Comment=` | `Name[nl]=` / `Comment[nl]=` in the same `.desktop` file |
| Session scripts | English | a few lines that follow `LANG` where needed |

A translation file is a flat list of `"English": "translation"`; for a plural the value is `["singular", "plural"]`, with three forms for Polish and Czech (one, a few, many; the rules are in `plural_index()` of `lychee_app.py` and `pluralIndex()` of `shell/I18n.qml`). The language comes from `LANGUAGE`, `LC_ALL`, `LC_MESSAGES` or `LANG`, as set in Raspberry Pi OS: for `nl_NL.UTF-8` Lychee tries `nl_NL.json`, then `nl.json`, and a text without a translation stays English. Dates, days, months and decimal commas follow the system language through Qt.

**Clock and first day of the week.** Settings → Language and time keeps a 24 or 12-hour clock and the first day of the week (Monday, Saturday or Sunday) per person in `~/.config/lychee/formats.json`; *Automatic*, also without the file, does what the language does. The shell reads it in `shell/Formats.qml` and applies a change at once: the top bar, the calendar (the week's number is that of its Thursday, so it is right with any first day), setting the time by hand, notifications and the lock screen. It passes the clock on to GTK apps (`clock-format` of GNOME and the GTK file windows, so GNOME Calendar follows it; `clock-use-24h` of Cinnamon for Files) and, through `lychee-system greeter-clock`, to the login screen, which has one clock for everybody: the one chosen last. Python apps use `time_format()` in `apps/common/lychee_app.py` (Market's time of the last automatic update). Not covered: the first day of the week in GNOME Calendar and the dates in Files, which follow the language.

**Languages so far:** Dutch (the first, and the example), German, Spanish, French, Italian, Portuguese of Portugal and of Brazil, Norwegian Bokmål, Swedish, Danish, Finnish, Polish and Czech. Each has the texts, the menu entries, the help of every app (`apps/<app>/help/<language>.md`, with the English pictures) and the texts of the installer (`main.py` and `branding/lychee/` in `installer/`). `lychee-system languages` makes their locales usable. It generates all of them when Lychee is installed, so each can be chosen on the login screen without internet; together they take about 21 MB (3 MB for English and Dutch alone), and each adds some time to the installation.

Adding a language: copy `nl.json` in every `i18n` folder to, say, `ja.json` and translate the values; translate the help files and the menu entries; add the locale to `LYCHEE_LOCALES` in `session/lychee-system` and `tools/docker/Dockerfile`, and, if its plurals need more than two forms, its rule in both places above and in `tools/i18n-check.py`. `tools/i18n-check.py` shows per language what is missing or no longer used, placeholders and tags that differ from the English, and help with other topics or pictures (`--same <language>`: texts left as in English).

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

Four packages (architecture `all`), all built by `packaging/build.sh` with the same version: `lychee-desktop`, the desktop, `lychee-pi`, what only a Raspberry Pi needs, `lychee-pc`, what only a PC needs, and `lychee-apps`, the basic apps (all below). `lychee-desktop` holds:

| Where | What |
|---|---|
| `/usr/share/lychee` | Shell, session settings, themes, branding and apps |
| `/usr/bin` | `lychee-session` (started by the login system) |
| `/usr/libexec/lychee` | Helpers that run as root: `lychee-access`, `lychee-time`, `lychee-system`, `lychee-packages` (Market: install, remove, update, automatic updates; never removes Lychee Desktop, which Market marks as *Required*), `lychee-backup` (the home folder to a USB drive), `lychee-copy` (the system to another disk; no sudo rule, so it asks for a password; in `lychee-pi` until 1.21.0), `lychee-printers`, `lychee-users`, `lychee-share` (shared folders, Samba), `lychee-firewall` (the firewall, loaded at the start by `lychee-firewall.service`), `lychee-vpn` (the certificates of OpenVPN connections), `lychee-keys` (slow keys, run by `lychee-slowkeys.service`), `lychee-firstnet` (the network for Setup, run by its service), `lychee-setup` (only on the first start, for Setup), `lychee-wifi-join` (joins a Wi-Fi network for `lychee-setup`; no sudo rule of its own) |
| `/etc/apt/apt.conf.d/60lychee-app-icons` | Fetches the icons of the software catalogue, and the lists of software once a day |
| `/etc/sudoers.d/lychee-desktop` | Lets the sudo group run exactly those helper commands without a password |
| `/usr/share/wayland-sessions/lychee.desktop` | The session `lychee`, which the login system starts |
| `/usr/share/xgreeters/lychee-greeter.desktop` | The login screen, in a labwc of its own. It runs `apps/greeter/greeter.py` as the user lightdm (through python3-gi and gir1.2-lightdm-1); if that does not start, pi-greeter takes over, or lightdm-gtk-greeter on a PC (§2.1). On the first start of an image it runs Setup instead (§3.3) |
| `/var/lib/lychee/greeter` | The theme the login screen shows: the last one chosen, by name, or with all its colours when it is one of your own (written by `lychee-system greeter-theme`) |
| `/etc/apt/sources.list.d/lychee.sources` and `/usr/share/keyrings/lychee-archive-keyring.asc` | Our package repository and its key, so updates keep coming |

The package depends on Quickshell, labwc, the login system, wayvnc, PySide6 and the rest, and on `lychee-pi` or `lychee-pc`; it recommends `lychee-apps`. On install it makes Lychee the session in `lightdm.conf` (also for automatic login), sets its own login screen and lets the computer start to the desktop. Splitting it into several packages (shell, session, themes, our own apps) can come later if it helps.

**`lychee-pi`** (1.6.0) holds what only a Raspberry Pi needs. The list is `packaging/pi.files`; `build.sh` puts those files in this package instead of in `lychee-desktop`, in the same places:

| What | Where |
|---|---|
| Pi Lab | `/usr/share/lychee/apps/pilab` |
| Pi health (warnings about power and heat, power use) | `/usr/share/lychee/shell/pi` |
| `lychee-boot` (boot order, bootloader updates), `lychee-bootconfig` (`config.txt`, rotation at startup), `lychee-interface` (I²C, SPI, serial, 1-Wire) | `/usr/libexec/lychee` |
| The sudo rules of those helpers | `/etc/sudoers.d/lychee-pi` |

It depends on `raspi-config-core`, `raspi-utils-core`, `bluez-firmware` and `python3-lgpio`, and since 1.9.0 on the packages of Raspberry Pi OS that the desktop uses (`rpd-common`, the PiXtrix theme and icons, the wallpapers), and recommends Raspberry Pi Connect, `pi-bluetooth`, the camera tools and what Pi Lab's examples use. Three things of `lychee-system` that only a Pi has (the case fan, the current for USB, the overlay file system) are still in `lychee-desktop`; that helper refuses them elsewhere.

`lychee-desktop` *depends* on `lychee-pi | lychee-pc` of exactly its own version and those two on `lychee-desktop` of that version, so the two never get out of step. Depends and not Recommends, because `apt-get upgrade` never installs a new package: with a recommendation it would take Pi Lab and the helpers away. Market never removes `lychee-pi` or `lychee-pc`.

Since 1.21.0 `lychee-copy` is in `lychee-desktop`, because a PC has it too: `Breaks` and `Replaces` let it take the file over from an older `lychee-pi`.

**`lychee-pc`** (1.9.0) holds what only a PC needs: the list `packaging/pc.files`, `lychee-netmove`, `lychee-config`, `lychee-graphics` and `lychee-vnc` with its service (§2.1), the look of the start menu and the start picture (§5.5), and as dependencies the packages of Debian that take the place of those of Raspberry Pi OS (table in §2.1). It recommends the firmware of common hardware. It cannot be installed next to `lychee-pi`. It has no sudo rules: `lychee-system` and `lychee-access` run `lychee-config`.

**`lychee-apps`** is a metapackage: it holds no files of its own and only *recommends* Chromium (with `rpi-chromium-mods`), Mousepad, VLC and Geany or VS Code. Recommends rather than depends, so removing one app does not remove `lychee-apps` and leave the others to `apt autoremove`. Files (Nemo) is a dependency of `lychee-desktop`; the terminal (LXTerminal) comes with `rpd-common` on a Pi and with `lychee-pc` on a PC. Who does not want the apps installs `lychee-desktop` with `--no-install-recommends` (which leaves out the other recommendations too) or removes `lychee-apps`.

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

`install.sh` turns on Debian trixie-backports (for Quickshell; Debian only installs from it what you explicitly ask for) and our own package repository, then installs `lychee-desktop` with `lychee-pi` or `lychee-pc`, which bring `lychee-apps`. With a `.deb` file as its argument it installs that file instead, together with the `lychee-pi` or `lychee-pc` of the same version, which must lie next to it, and `lychee-apps` when it is there.

It looks at the system, not the model, since the image is made on a computer that is no Pi:

| System | Package | Refused when |
|---|---|---|
| Raspberry Pi OS (`/etc/rpi-issue`), arm64 or armhf | `lychee-pi` | It has the Raspberry Pi desktop (`rpd-wayland-core` or `rpd-x-core`) |
| Debian 13, amd64 | `lychee-pc` | It has a desktop: a session in `/usr/share/xsessions` or `wayland-sessions` other than those Lychee's own packages bring |
| Anything else | | Always |

It refuses before it changes anything. On a PC it works with `wget` when there is no `curl`, adds Debian's `non-free-firmware` when it is not there, runs `lychee-netmove`, fetches the package lists once more (for Market), and says how to become an administrator when nobody is in the group `sudo`, as happens when a root password was set in Debian's installer. `tools/pc-package-test.sh` tests this on a bare Debian in Docker.

The package repository lives on the `gh-pages` branch and is published with GitHub Pages. On every push to `main`, GitHub Actions (`.github/workflows/package-repository.yml`) builds the packages, adds them to the repository (the last 5 versions of each stay, for arm64, armhf and amd64; a PC does not see `lychee-pi` there, nor a Pi `lychee-pc`, so apt cannot choose the wrong one), and signs it with the `LYCHEE_APT_KEY` secret (`packaging/repository.sh`). The public key is in `packaging/lychee-archive-keyring.asc`; the private key is kept outside the repository.

**Phosphor** (2.1.0), the recommended app for connecting to other computers, is built in [its own repository](https://github.com/mbgroen/Phosphor) and passed on by ours. `packaging/phosphor.sh` takes the arm64 and amd64 packages of its latest release, only when `SHA256SUMS.txt` carries a valid signature of Phosphor's release key and the downloads match it, and puts them in `pool/main/p/phosphor` (the last 3 versions stay). `.github/workflows/phosphor.yml` does this every day and by hand, and signs the repository again only when there is a new version, so a new Phosphor arrives as an update without a new Lychee; `package-repository.yml` does the same along with each build, and publishes without it when Phosphor cannot be fetched. It is not a dependency: nothing installs it until you do, in Market.

### 5.3 Only on Raspberry Pi OS Lite

Lychee Desktop is installed on Raspberry Pi OS Lite, or comes as a complete image (§5.4). Lite has nothing of a desktop, so every part Lychee needs is a dependency of the package: the login system and login screen, labwc, sound, network, VNC, fonts. We test on a fresh Lite card, so nothing works by accident because it happened to be installed.

- The basic apps of Raspberry Pi OS (browser, files, terminal, text editor, VLC, Geany) come with the metapackage `lychee-apps` (§5.1), except files and terminal, which the desktop itself needs. Thonny and OpenHantek are left out.
- The optional apps come through Market. Mail (Geary) and Calendar (GNOME Calendar) are recommended by the package and in the Dock; GTK 4 apps get the accent colour of the theme (`~/.config/gtk-4.0/gtk.css` and the `accent-color` setting).
- Mail keeps its passwords in the keyring (`gnome-keyring`). Version 48 does not offer apps a keyring that is made while it runs, as at someone's first login, and Mail then stops at once. `session/lychee-keyring.conf`, installed as `/usr/lib/systemd/user/gnome-keyring-daemon.service.d/lychee.conf`, lets the service start without its `secrets` part; D-Bus starts that when the first app asks. `tools/keyring-test.sh` tests it.
- Restarting, turning off and logging out sometimes took a minute and a half (1.15.1). Three programs can hang when they are told to stop: the Bluetooth media keys (`mpris-proxy`, BlueZ 5.82), the portal for documents (`xdg-document-portal` 1.20.3) and the search for network printers (`cups-browsed` 1.28.17). Their signal handlers call `g_main_loop_quit()`, which waits for a lock the program itself can hold at that moment. systemd ends such a program only after 90 seconds. `session/lychee-stop.conf` makes that 3 seconds for the first two, and `session/lychee-stop-printers.conf` 10 for the third, which still takes away the printers it found; both are drop-ins of these services (`…service.d/lychee-stop.conf`). The other services of the stick that catch signals themselves were looked at and do it safely. `tools/restart-test.py` found this (§5.5). A drop-in can go when its program is repaired.
- Raspberry Pi's Control Centre, panel and appearance settings are not installed; Settings takes their place.

### 5.4 Image

A ready-made image "Lychee Desktop for Raspberry Pi OS", **based on Raspberry Pi OS Lite**, with Lychee Desktop as the only desktop. Mind the name (see §8): the image must not be presented as Raspberry Pi OS itself.

**Now:** `tools/build-image.sh` builds a test image on a Pi. It downloads the newest Lite image, makes it 5 GB larger, installs `lychee-desktop`, `lychee-pi` and `lychee-apps` (with what they recommend, like Mail and Calendar) in it with chroot, shrinks it again to what it holds plus 256 MB (the Pi grows it to the whole card on its first start, as Raspberry Pi OS always does), gives the free space back as zeros, turns on SSH and VNC (wayvnc) so a Pi without a screen can be set up from another computer, and packs it as `.img.zst` (zstd level 9; `--xz` makes a smaller `.img.xz`). On a Pi 5 zstd packs a gigabyte in about 25 seconds where `xz -6` takes about 160, for an image about 15% larger. Raspberry Pi Imager writes `.zst` images (since version 1.7). The first image (0.6.0, 17 December 2026) starts into Lychee Desktop, and Market updated it to the next version.

**What the first test taught us.** Raspberry Pi Imager offers its settings (user, password, Wi-Fi, SSH) only for the images it lists itself, not for "Use custom". Without them the image has a placeholder user with no login shell, Wi-Fi switched off (`WirelessEnabled=false` in NetworkManager, the Wi-Fi radio blocked), and an SSH notice that no user is set up yet. So the image has a first start of its own: **Setup** (§3.3) asks for the language, keyboard, time zone, Wi-Fi, theme and the first person on the screen, and then logs in. With Imager's settings (through our list, below) Setup does not start. The first build also showed that 3 GB more room was too little (the build ran out of space), and that the package `rpd-common` turned on automatic login for the person who ran the build; the image now runs its commands with a clean environment and turns automatic login off. Later the image may move to **[rpi-image-gen](https://github.com/raspberrypi/rpi-image-gen)**, Raspberry Pi's own tool.

Because Lite has no desktop, Lychee brings everything it needs itself (see §5.3). Mind VNC: `raspi-config nonint do_vnc 0` only chooses wayvnc while labwc is running; before that it installs RealVNC for X11. So the image turns on `wayvnc.service` directly instead of through `raspi-config`.

The image keeps the first-start setup of Raspberry Pi OS (cloud-init), so Raspberry Pi Imager can set the user, password, Wi-Fi, SSH, time zone, keyboard and computer name.

**The list for Imager** (1.20.0). Imager offers those settings only for an image it knows from a list. Ours is `imager.json` on GitHub Pages (`https://mbgroen.github.io/LycheeDesktop/imager.json`), added in Imager with *App Options → Content Repository*. `tools/imager-list.py` makes it, in the [format of Imager](https://github.com/raspberrypi/rpi-imager/tree/main/doc/json-schema):

- `build-image.sh` writes `<image>.img.zst.imager.json` next to the image: the size and SHA-256 of the packed and unpacked image, the date, the models (Pi 4 and 5, 64-bit) and `init_format` `cloudinit-rpi`, the way of Raspberry Pi OS. It does so only when the image has cloud-init, `userconf` and the seed on the boot partition; a release goes into the list only with this file, so images up to 1.19.0 are never listed.
- `imager-list.py build` takes the newest full release with such a file (never a release candidate) and checks its size and checksum against GitHub's. The list also holds the two models, because Imager shows no model to choose without them. No interface settings (I²C, SPI …) or Raspberry Pi Connect are offered: not tried.
- `.github/workflows/imager-list.yml` publishes it on `gh-pages`, after the image of a release is built (`image.yml`), when a candidate becomes a full release or a release is deleted, and by hand. The package repository is on the same branch; both workflows pull and push again when the other was first.

What the first start does with the settings (checked by `tools/imager-test.sh`, which starts the image in a container with the files Imager writes): cloud-init renames the placeholder user with `userconf` in its early stage, before the login screen starts, turns `userconfig.service` off and sets the rest. So Setup does not start. Imager asks no language, so the system stays English until someone chooses one in Settings. Setup normally asks for the password of VNC again; without Setup, `lychee-firstnet` does that before `wayvnc` starts, once, using the mark `/var/lib/lychee/vnc-open` that only the image has.

**Releases.** Publishing a release on GitHub (for example `v0.8.0`) starts `.github/workflows/image.yml` on a GitHub Arm runner (`ubuntu-24.04-arm`, free for public projects): it builds the package and runs `tools/build-image.sh`, and attaches the `.img.zst` and its `.sha256` to the release as downloads. A file may be 2 GB at most; the packed image is about 1.5 GB. Started by hand (Actions → Image → Run workflow), it keeps the image as a download of the run for a week, for a test image without a release. Building on the test Pi still works for trying a change quickly.

**Wi-Fi without a cable.** Setup is reachable over VNC, but only once the Pi is on a network, and a freshly written card knows no Wi-Fi. `session/lychee-firstnet` (a root service, `lychee-firstnet.service`, turned on in the image only, and only at work while Setup is needed) gives two ways in. First, a file on the boot partition: `lychee-wifi.txt` with `country`, `name` and `password` lines (the image has `lychee-wifi-example.txt` to copy); the Pi joins that network and removes the file. Second, with no network after a minute, the Pi's own Wi-Fi network: NetworkManager's hotspot, "Lychee-Setup", password `lychee-setup`, the Pi at 10.42.0.1. Setup's Wi-Fi step says so; the networks it lists are those seen just before the hotspot opened (the chip cannot look while it is a network itself). Joining a network closes the hotspot first; when that fails, the hotspot opens again after a minute. Once Setup has made the first person, the service closes the hotspot and stops. The password is public, so anyone nearby could reach Setup in that time, as anyone with a cable could; it lasts only until Setup is done. *Planned: a captive portal.* A phone or laptop that joins the hotspot asks whether the network has a sign-in page. When every name resolves to the Pi (NetworkManager's dnsmasq, `address=/#/10.42.0.1` in `dnsmasq-shared.d`), and a small web server on the Pi answers on port 80, the device opens that page by itself. The page explains the next step, and can show Setup right there: wayvnc can speak WebSocket, and noVNC (in Debian) shows it in the browser. Then no VNC app is needed at all. Captive portal windows on phones are limited, so the page also offers to open in the normal browser.

**Before the first test image:**

1. ✓ Session renamed to `lychee`, Lychee as the default desktop on request (0.1.2)
2. ✓ Lychee on Raspberry Pi OS Lite only, without the Raspberry Pi desktop or a switch, tested on a fresh Lite card (0.2.0)
3. ✓ Settings app: our own Control Centre (§3.3). What is still missing is in the [backlog](backlog.md)
4. ✓ Setup app for the first start, reusing the lists and controls of Settings: language, keyboard, time zone, Wi-Fi, theme and the first person, then it logs in; tested from start to finish on a freshly written card, with the Wi-Fi file (1.0.0-rc.1)
5. ✓ A login screen of our own (0.5.0): the last theme, the language of the person or a choice, the Pi's name, restart and turn off. A lock screen of our own (§3.2)
6. ◐ Market for the optional apps and updates (0.6.0), with readable versions (0.6.3); `lychee-apps` with the basic apps (1.3.0)
7. ✓ The Qt theme, so Qt apps match too, and a dark mode for every theme
8. More languages
9. ✓ Image build: a first test image with `tools/build-image.sh` (0.6.0) starts and updates; a first start of its own (Setup) and faster packing (zstd, a shrunk image), GitHub builds the image for every release, and the list for Raspberry Pi Imager (1.20.0)
10. Tests on a Pi 5 (8 GB), and on a Pi 4 as the slowest one, from a fresh card, with settings from Raspberry Pi Imager

### 5.5 Installer on a USB stick

An ISO for PCs (1.12.0): the stick starts the real Lychee desktop, to try it on this computer, with the installer in front. Installing copies that finished system to the disk, so it needs no network, and the first start continues in Setup (§3.3). For people: [Installing on a PC](installing-on-a-pc.md). The parts are in `installer/`, `tools/build-iso.sh` builds it.

**Why `live-build` with Calamares** (looked into on 23 December 2026), and not Debian's own installer:

| | `live-build` and Calamares (chosen) | Debian's installer |
|---|---|---|
| Trying first | Yes: you see whether graphics, Wi-Fi and sound work | No |
| Without a network | The stick holds the finished system | Needs all 1500 packages with their lists on the stick, and installs them one by one |
| Questions | Only where to install; Setup asks the rest, as on a Pi | Many, partly the same as Setup's |
| Look | Our colours, logo and landscape | Its own |
| Against | A disk with RAID, LVM or encryption is not for this installer | Can do almost everything |

Both are packages of Debian 13 (Calamares 3.3.14, `live-build` 20250505). A third way, an installer of our own, would mean writing the code that divides disks ourselves.

**The stick.** `build-iso.sh` lets `live-build` make a Debian 13 and installs Lychee in it with `install.sh`, as on any PC, with all the firmware `lychee-pc` recommends. `live-boot` runs it from the stick with its changes in memory; `live-config` makes a person `live`, who logs in by itself. Because somebody can log in, Setup does not start there. `installer/live` adds what is only for the stick:

- `lychee-install` starts Calamares as root in the desktop of `live`, by itself and with an icon.
- `live-config/1200-lychee`: the screen never locks (nobody knows the password) and stays on.
- No automatic updates in the memory of the stick (a condition on the timers).

`openssh-server` is on the stick too, so that the switch in Settings → Access from outside also works without internet. It is off and has no keys: the switch makes them, so every computer has its own. Settings and Market see that they run from a stick (`on_stick()` in `lychee_app.py`) and say that changes are gone at the next restart.

The menu of the stick is GRUB for BIOS and UEFI, with Debian's signed files for Secure Boot. With Secure Boot GRUB takes only the font inside itself, so `grub.cfg` asks for `unicode` first and for the file only without it; else the menu would be plain and black. Its second entry, *simple graphics*, gives the kernel `lychee.graphics=simple nouveau.noaccel=1`: `lychee-graphics` (§2.1) then lets labwc and the apps draw with the processor from the start, and `lychee-installed` puts the same words in the start menu of the installed computer. The usual `nomodeset` is of no use here: Debian's kernel has no driver for a plain screen (`simpledrm`), and labwc needs one.

**The installer.** Calamares shows three pages: language, disk and summary. The first page is Calamares's QML welcome module with a page of our own (`welcomeq.qml`), which lists only the languages of Lychee. Calamares has no translation for many sentences in Dutch, Czech, Danish, Norwegian, Portuguese, Italian and French (among them the buttons of the last question and the steps of dividing the disk): those are in `installer/i18n/`, compiled while the ISO is built into the branding, where Calamares looks after its own translations. A new version of Calamares may need other sentences. The messages of its Python steps come from Calamares only, so a few can stay English (Norwegian the most). On the page of the disk you can erase a disk, install next to another system, or replace a partition; always ext4. A whole disk gets a swap partition; in the other two cases Calamares makes none, and `lychee-installed` makes a swap file, as large as the memory, but at most 4 GiB and a tenth of the free space. Dividing by hand and encryption are switched off (`partition.conf`), because we show only what works.

After copying comes our own step (`installer/live/usr/lib/calamares/modules/lychee`). It takes the Wi-Fi networks of the stick along, readable for root only, and the language of the installer, which Setup then has filled in, and runs `lychee-installed` in the new system:

1. The boot loader. `grub-pc` and `grub-efi-amd64` exclude each other, so both wait on the stick as packages, and the right one is installed; later updates of GRUB then work as usual. On UEFI, `grub-install` also writes the signed files to `EFI/BOOT`, for computers that forget their list of systems. Calamares' own step for this is not used: it puts an unsigned file there, which breaks Secure Boot.
2. `live-boot`, `live-config`, Calamares and the files of the stick go (`files` lists them).
3. A new initramfs and start menu, with the other systems on the computer in it.
4. A check that nobody can log in, so that Setup starts.

**The look** comes from what Lychee has: `installer/look.py` makes the colours, the pictures and the menu of the stick from `themes/themes.json`, `Landscape.qml` and the logo, and while copying Calamares shows the landscape itself. The list of steps is our own (`calamares-sidebar.qml`), the buttons and the card are a style sheet (`stylesheet.qss`). The colours of the partitions and a few icons are fixed inside Calamares: `installer/repaint/repaint.py` changes them in its files while the ISO is built, and stops the build when Calamares is not the version it knows. Calamares is only on the stick, so nothing changed stays on the computer.

**Start menu and start picture.** `boot/` has a theme for GRUB and one for Plymouth, with the landscape and the logo; `tools/boot-look.sh` makes their pictures and fonts (in Docker), and both are in the repository. The menu of the stick uses the same theme. On every PC they come with `lychee-pc`:

- `/etc/default/grub.d/lychee.cfg` chooses the theme and the background, unless `/etc/default/grub` has its own, and names the system *Lychee Desktop GNU/Linux* in the menu. Only there: the folder of the signed boot files must be called `debian`, so the list of systems of the computer itself (UEFI) still says *debian*.
- `/etc/grub.d/06_lychee` gives the lines *Loading Linux …* after the menu GRUB's own font. With Secure Boot GRUB loads no other font at all; the menu fits with that one too.
- Plymouth takes its theme from `plymouthd.defaults`. `lychee-pc` puts Debian's file aside with `dpkg-divert` and brings its own; a choice in `/etc/plymouth/plymouthd.conf` still goes first.
- The text console greets as *Lychee Desktop* (`boot/console`, a drop-in for `getty@.service`; `/etc/issue` and `os-release` stay Debian's, since programs read those) and starts after the login screen, the first time only when the screen has really left tty1, so that it does not flash by before it.
- `packaging/pc.maintscript` makes a new menu and initramfs, only when the look has changed, and gives Debian's look back when the package goes.

**Tested before it is published.** `.github/workflows/iso.yml` builds the ISO and installs it in virtual machines, at the same time, without a network (`tools/iso-test.py`): with Secure Boot, on an old computer with a BIOS, next to another system that must still start afterwards, and with the menu entry for simple graphics. The test looks whether the start menu has the look of Lychee, clicks through the real installer, starts the installed computer, looks whether everything is in order, makes the first person through Setup's helper and logs in. The ISO has nothing in it for the test: the virtual machine gives systemd a root shell on its serial port (a *credential* through SMBIOS). Only when all of this works does the ISO go under the release. A pull request that changes the installer is tested in the same way. When a restart takes more than 20 seconds, the test keeps what it waits for (`waits.txt`, a download of the run).

**Many restarts.** `tools/restart-test.py` looks for a restart that hangs only now and then. It installs once, freezes the virtual machine at the last page of the installer, and restarts from there again and again, about 40 times in ten minutes with KVM. In 1.12.0, 8 of 449 restarts took 91 seconds, and the others one or two; the reason is in §5.3.

*Not tried:* next to a real Windows.

---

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
│   ├── drives/             Drives: disks, sticks and cards
│   └── music/              Music: radio, your own music, media servers
├── boot/                   the look of a starting PC: start menu (GRUB), start picture (Plymouth), text console
├── installer/              the USB stick for PCs: Calamares, its look, the files that are only on the stick
├── packaging/              the packages (pi.files and pc.files: what goes in lychee-pi and lychee-pc), the package repository and the installer
├── tools/                  helper scripts for the test Pi
├── docs/                   this document and more
└── .github/workflows/      building and publishing the package
```

---

## 7. Roadmap and backlog

What is still to do and what is done is in the [backlog](backlog.md), in three lists: Shared, Raspberry Pi and PC. How a change is made, tested and released is in the [workflow](workflow.md).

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
- [x] **PCs and laptops (AMD64) in the same project:** one version number, packages `lychee-pi` and `lychee-pc` next to the shared one, and three backlog lists; a plain Debian 13 underneath (§2.1) — 22 December 2026
- [x] **On a PC: Debian only**, without Raspberry Pi's package source, because it is uncertain how well the PC packages there are looked after; for Lychee Desktop 2 (§2.1) — 22 December 2026
- [x] **First test PC: a real laptop** (Dell Latitude E6420, UEFI, Intel), not a virtual machine, so battery, lid and sleep can be tested; Debian 13 is put on it from a distance ([Testing on a PC](testing-on-the-pc.md)) — 22 December 2026
- [x] **NVIDIA: the free driver `nouveau`**, and the desktop without the graphics chip when that fails; NVIDIA's own driver is not installed (§2.1) — 23 December 2026
- [ ] Which laptop to test battery, lid and sleep on (from step 2 of the PC list)
- [ ] A domain name for the package repository (optional)
- [x] ~~Extend the themes to 5–6~~ → five built-in themes, and everyone can add their own — 22 December 2026
- [x] ~~Minimum: 2 GB or 4 GB of memory?~~ → the measure is a Pi 5 with 8 GB; less works, a Pi 4 with 4 GB a little slower — 25 December 2026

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
