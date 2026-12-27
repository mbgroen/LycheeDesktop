# Lychee Desktop

**A cheerful, simple desktop for Raspberry Pi OS Lite**, on the Raspberry Pi 4 and newer. There is a beta for [PCs](#on-a-pc-beta), which you install from a USB stick.

Lychee Desktop turns a Raspberry Pi into a calm, modern computer: a clean top bar, a Dock with your apps, search that also does sums, and apps of its own for the things a Pi is good at. It is the only desktop on the Pi, with its own apps and settings; it does not sit next to the Raspberry Pi desktop.

![Lychee Desktop in the Lychee theme](docs/screenshots/desktop.png)

- **For home users and beginners:** everything works without a terminal. Find and install apps in Market, change settings in Settings, and keep the Pi up to date with one button.
- **For makers and hobbyists:** Pi Lab shows the GPIO pins, turns interfaces like I²C and SPI on, and has starter projects with working Python code.
- **Fruity:** choose a colour theme (Lychee, Blueberry, Kiwi, Orange or Plum), or [make your own](docs/themes.md), and the whole desktop follows, apps included.

> **Status: 2.0.0.** Lychee Desktop runs every day as the desktop of a Raspberry Pi 5 and installs with `apt`. It speaks English, Czech, Danish, Dutch, Finnish, French, German, Italian, Norwegian, Polish, Portuguese (of Portugal and of Brazil), Spanish and Swedish; it follows the language of Raspberry Pi OS, and more languages are welcome.

## A quick tour

### The desktop

A top bar with the date and the state of the Pi, and the Dock at the bottom. The files, folders and app launchers in your desktop folder show on the background, with the Wastebasket first (it shows when something is in it): open, rename, drag and drop them as you are used to. Drag an icon to wherever you like and it stays there, also after a restart; **Put the icons back in columns** in the right-click menu tidies up again.

![Icons placed freely on the desktop](docs/screenshots/desktop-icons.png)

### Compass and the Dock

The Dock holds your favourite apps and the apps that are open. Right-click an app to keep it in the Dock or take it out, and drag apps to change their order; Settings → Appearance puts back the standard apps. The round search button at the start of the Dock opens **Compass**, and so do the Lychee logo and **Super+Space**; you can type at once. Compass fills the whole screen with your apps, on the landscape of your theme. A click opens an app; the button with three dots on it (or a right-click) tells what the app is and keeps it in the Dock. The buttons above the apps show one category (Internet, Office, Games…), and **Settings** is next to the search field.

Type, and Compass finds apps, the pages of Settings (*printer*, *wallpaper*) and the files and folders in your home folder, by name. It also works out sums like `12*7` and runs actions such as changing the theme or taking a screenshot.

| Compass | Searching |
|---|---|
| ![Compass](docs/screenshots/compass.png) | ![Searching in Compass](docs/screenshots/compass-search.png) |

### Files

Your folders, drives and network, in the colours of your theme. Press **F3** for two folders next to each other and drag files from one to the other, **Ctrl+T** for a tab, and choose icons, a list or a compact view at the top right. Right-click to pack or unpack files, to open a folder in the Terminal, or for more. The **Alt** key shows the menu, with the preferences. Files is [Nemo](https://github.com/linuxmint/nemo), the file manager of Linux Mint.

![Files with two folders next to each other](docs/screenshots/files.png)

### Terminal and browser

The Terminal takes the colours of your theme, light or dark, with a clear letter that grows with the text size. Colours or a letter you chose yourself in its preferences stay. A window that is already open keeps its colours; a new one has the new ones. Chromium uses the Lychee theme and title bar.

![The Terminal in the colours of the theme](docs/screenshots/terminal.png)

### Calendar and the quick panel

Click the clock for a calendar, with the time on the landscape of your theme, week numbers and the time settings; a click on a day opens Calendar on that day. With the keyboard, the arrow keys go through the days and Page Up and Page Down through the months. A 24 or 12-hour clock and the day your week starts on are in Settings → Language and time. The pill at the top right opens the **quick panel**, with the landscape of your theme at the top: Wi-Fi, Bluetooth, Do not disturb and dark mode, the volume (and brightness on a touch display), your notifications, and Settings, Lock and Turn off. What has an arrow opens one step deeper in the same panel: the Wi-Fi networks, the Bluetooth devices, the speakers (AirPlay speakers too), and sleep (where the computer can), log out and restart behind **Turn off…**. **This computer is fine** opens the temperature, memory, clock speed, fan and power use, the power mode on a laptop, and remote access (SSH, VNC, Raspberry Pi Connect). When updates are waiting, an icon appears in that pill.

| Calendar | Quick panel |
|---|---|
| ![Calendar under the clock](docs/screenshots/calendar.png) | ![Quick panel](docs/screenshots/quick-panel.png) |

| How the computer is doing | Turn off, restart, log out |
|---|---|
| ![The computer in the quick panel](docs/screenshots/quick-computer.png) | ![Turn off in the quick panel](docs/screenshots/quick-power.png) |

### Pi Lab

A pin map of the GPIO header that shows what each pin does and lets you use it as input, output or PWM, with the matching `gpiozero` code. The pin map fits a small screen too, and the pins and projects can be chosen with the keyboard. It turns I²C, SPI, serial and 1-Wire on, scans for sensors, and has starter projects from a blinking LED to a temperature sensor, ready to open in Geany or Visual Studio Code.

| Pins | Starter projects |
|---|---|
| ![Pi Lab: pin map](docs/screenshots/pi-lab.png) | ![Pi Lab: starter projects](docs/screenshots/pi-lab-projects.png) |

### Market

Find, install and remove software: the apps from Debian's catalogue, Raspberry Pi's own apps and a list of recommended ones, among them [Phosphor](https://github.com/mbgroen/Phosphor) to connect to other computers (VNC, RDP, SPICE, SSH and serial), with an **app of the week** on top. Every card has its own **Install** or **Open** button. **Updates** is the one place for everything: Raspberry Pi OS and your apps, Lychee Desktop itself and the Pi's bootloader, with your applications and the system listed apart and one button, **Update all**. It can also install updates every day by itself. **Advanced** shows every package for those who want it.

![Market](docs/screenshots/market.png)

![Market's Updates page: the bootloader, Lychee Desktop and other updates, with a switch for automatic updates](docs/screenshots/market-updates.png)

### Music

Internet radio, the music in your Music folder and the music on media servers in your network, in the colours of your theme. Radio comes from [radio-browser.info](https://www.radio-browser.info), a free list of some 50,000 stations: the popular stations of your country, a search of all of them, and your favourites, two stations next to each other where there is room. Everything in Music works with the keyboard too. **My music** shows your albums with their covers. Media servers (DLNA/UPnP: a NAS, Plex, Jellyfin) appear on their own in the side bar. Choose the speaker in the player bar or in the quick panel (they are the same setting), AirPlay speakers included; the volume slider sets the speaker's own volume, and the music never jumps to another speaker on its own. AirPlay receivers and speakers work (Yamaha, Denon, AirPort Express and many more); Macs, Apple TVs and HomePods need AirPlay 2, which is planned: see [AirPlay speakers](docs/airplay.md). Apple Music and Spotify play in the web browser, to the same speakers.

![Music](docs/screenshots/music.png)

### Backup

**My files** copies your documents, pictures, music and app settings to a USB drive or a second disk in the computer and brings them back; without a disk it says to connect one, and why. **The whole computer** copies everything to another disk that the computer can start from: to move to a larger or faster disk, for example from an SD card to an SSD, or to have a spare one. It works on a Raspberry Pi and on a PC that starts with UEFI, also with Secure Boot. You see the maker, the size and the contents of every disk, a disk that is too small or in use cannot be chosen, and nothing is erased without your password. What cannot be copied (yet) is in [its help](apps/backup/help/en.md).

| My files | The whole computer |
|---|---|
| ![Backup: My files](docs/screenshots/backup.png) | ![Backup: The whole computer](docs/screenshots/backup-system.png) |

### Drives

Every disk, USB drive, stick and memory card of the computer, by the name you gave it, with how much space is free; the technical things (device, file system, partitions) are under **Details**. Open, eject, rename or format the drives you plug in; renaming keeps your files, and formatting first shows the maker, the size and what is on the drive. A second disk built into the computer can be opened, renamed and formatted too, after your password. The disks the computer itself uses can only be looked at. Disks that keep an eye on themselves (SMART) also tell their health.

| A drive | Formatting |
|---|---|
| ![Drives](docs/screenshots/drives.png) | ![Drives: formatting](docs/screenshots/drives-format.png) |

### Settings

Lychee's own Control Centre. It starts with an overview in nine groups and a search field that also knows other words: "password" finds Login, "firewall" opens Access from outside at the firewall. Next to an open page all nine groups stay in sight, the open one with its pages; **All settings** goes back.

![Settings](docs/screenshots/settings.png)

| Group | What is in it |
|---|---|
| Display and appearance | Appearance, Screens |
| Network and internet | Wi-Fi and network, VPN, Access from outside (remote access, sharing folders, the firewall) |
| Sound | Speakers, microphone, volume, the alert sound |
| Devices | Bluetooth, Mouse and keyboard (with the keyboard shortcuts), Printers |
| Apps and notifications | Default apps, Notifications |
| People and login | Your password, logging in, everyone who uses the computer |
| Power and lock | The battery, when the screen turns off and locks, sleep, the power button |
| Accessibility | Easier to see, hear and type |
| This computer | About this computer, Language and time, Startup and speed |

With the keyboard: type to search, the arrow keys choose a page, Enter opens it, **Alt+Left** goes back and **Ctrl+F** searches again.

**Appearance** sets the theme, light or dark, the text size, the background, the Dock and the Wastebasket. **Change the colours…** makes a theme of your own: pick a theme colour and the rest moves along, landscape included. Themes can be saved to a file and shared; see [Making your own theme](docs/themes.md).

![Settings: Appearance](docs/screenshots/settings-appearance.png)

![Settings: changing the colours of a theme](docs/screenshots/settings-theme-editor.png)

**Power and lock** sets when the screen turns off and locks, what the power button does, on a computer with a battery the power mode, and on a computer that can sleep when it does and what closing the lid does (without a monitor, over VNC, the screen stays on; it still locks). **Notifications** has do not disturb, a switch per app and whether they show on the lock screen.

| Power and lock | Notifications |
|---|---|
| ![Settings: Power and lock](docs/screenshots/settings-power.png) | ![Settings: Notifications](docs/screenshots/settings-notifications.png) |

On a laptop the top bar and quick panel show the **battery**, you are warned when it runs low, and you choose between saving power and speed (click the battery in the quick panel).

| Quick panel with a battery | Power and lock with a battery |
|---|---|
| ![Quick panel on a laptop](docs/screenshots/battery.png) | ![Settings: the battery](docs/screenshots/settings-battery.png) |

The computer **sleeps** from Compass, the quick panel, the power button, after a time you choose, or when you **close the lid**. It locks first, so your password is always asked after waking. With another screen connected you can close the lid and go on there.

| Sleep and the lid |
|---|
| ![Settings: sleep and the lid](docs/screenshots/settings-sleep.png) |

### More screens

Plug in a monitor, a projector or a dock and it works at once, next to your own screen and with text of a fitting size, also on a 4K screen. In **Settings → Screens** you drag the screens to where they stand, choose the main one, mirror them or turn one off. Your arrangement is remembered for each set of screens, so at home, at work and with a projector it can be different. A change you cannot read goes back by itself after 15 seconds. **Super+P**, or the screen key of a laptop, switches between side by side, the same on every screen, only the other screen and only your own. When you unplug a screen, its windows come to the one that is left.

| ![Settings: two screens](docs/screenshots/settings-screens.png) |
|---|

### Laptop keys and touchpad

The keys for brightness, sound, media and flight mode work, and a short picture shows what changed. The media keys control whatever plays: Music, a video in the browser, VLC. **Mouse and keyboard** has settings of its own for a touchpad: tap to click and drag, right-click with two fingers or in the corner, scrolling direction and speed, ignoring it while you type, and off while a mouse is plugged in. Swiping with three or four fingers is not possible (labwc, the window manager, cannot do that); pinch to zoom works in apps that support it.

| ![The brightness key on a laptop](docs/screenshots/keys.png) | ![Settings: the touchpad](docs/screenshots/settings-input.png) |
|---|---|

**Sound** chooses the speaker and the microphone, with the volume per app, the balance and an alert sound. **Bluetooth** pairs new devices and shows the battery of those you have; you can rename or forget them.

| Sound | Bluetooth |
|---|---|
| ![Settings: Sound](docs/screenshots/settings-sound.png) | ![Settings: Bluetooth](docs/screenshots/settings-bluetooth.png) |

**Accessibility** makes the Pi easier to see, hear and type on: high contrast, larger text, less motion, a magnifier (hold Super and scroll), a screen reader (Orca, installed when you turn it on), an on-screen keyboard that is also on the lock and login screens, and sticky and slow keys. Larger letters and high contrast are also there on the first start and the login screen, under **Readability**.

| Accessibility | High contrast |
|---|---|
| ![Settings: Accessibility](docs/screenshots/settings-accessibility.png) | ![The desktop in high contrast](docs/screenshots/high-contrast.png) |

**Default apps** chooses which app opens web pages, mail, music and so on, or one kind of file, and what happens when you plug in a drive: a notification, opening it in Files, or nothing.

![Settings: Default apps](docs/screenshots/settings-defaults.png)

**Language and time** has the language, keyboard and time zone, a 24 or 12-hour clock and the first day of the week.

| Language and time |
|---|
| ![Settings: Language and time](docs/screenshots/settings-region.png) |

**Startup and speed** shows what the Pi starts from and in which order, and does what you would otherwise change in `config.txt` by hand: a faster processor (with a warning about cooling), rotation while starting, a faster SSD connection, and extra hardware such as a sound card, an infrared receiver or a clock module, each with an explanation.

The same page shows the temperature, and lets USB devices use more power on a Pi 5 or switches a case fan on a Pi 4. It can also make the Pi **forget changes at every restart**, for a classroom, an exhibition or a Pi that loses its power often: whatever somebody does, a restart brings the Pi back to how you left it. Everything saved on the Pi is then lost at a restart, also in your home folder, and updates wait until you turn it off again there.

| Starting | Speed and extra hardware |
|---|---|
| ![Settings: Startup and speed](docs/screenshots/settings-boot.png) | ![Settings: performance and extra hardware](docs/screenshots/settings-performance.png) |

**Access from outside** turns on SSH and VNC, and shares folders with a Mac or PC: choose any folder in your home folder or on a drive, whether others may only look or also change files, and a password that is only for sharing. The Pi then shows in the Finder under Network; on Windows, type `\\` and the name of the Pi in the address bar of Explorer. At the bottom, the **firewall** is one switch that keeps other computers out, except for what you turned on above it.

| Remote access and shared folders | Firewall |
|---|---|
| ![Settings: Access from outside](docs/screenshots/settings-access.png) | ![Settings: the firewall](docs/screenshots/settings-firewall.png) |

**Wi-Fi and network** shows the Pi's address with a QR code and the Wi-Fi networks nearby: click one and type its password. Below them are the networks it knows, in the order it tries them. **VPN** connects WireGuard or OpenVPN, with the file of your provider or by hand; while one is connected, the top bar shows a shield. **Printers** adds a printer it finds on the network or on USB, and shows its ink. **People and login** has your password and logging in, and adds and removes people; an administrator unlocks it with their own password.

| Wi-Fi and network | Printers |
|---|---|
| ![Settings: Wi-Fi and network](docs/screenshots/settings-network.png) | ![Settings: Printers](docs/screenshots/settings-printers.png) |

![Settings: joining a Wi-Fi network](docs/screenshots/settings-wifi.png)

| VPN | People and login |
|---|---|
| ![Settings: VPN](docs/screenshots/settings-vpn.png) | ![Settings: People and login](docs/screenshots/settings-users.png) |

### Login, lock screen and themes

A login screen of its own, in the colours of the last theme, with a choice of language and, when more people use the computer, a list of them (click, or the arrow keys; who logged in last is already chosen), and a lock screen in the same style (**Super+L**). **Readability** at the bottom of the login screen makes the letters larger and the contrast higher, and the eye shows the password you type. Choose a theme in Settings or Compass and the top bar, Dock, window frames, apps and wallpaper follow at once; every theme has a calm landscape in its own colours. Every theme also has a dark mode, with the landscape at night.

| Login screen | Lock screen |
|---|---|
| ![The login screen](docs/screenshots/login.png) | ![The lock screen](docs/screenshots/lock-screen.png) |

![Dark mode](docs/screenshots/dark.png)

![The Lychee, Blueberry and Kiwi themes](docs/screenshots/themes.png)

### Help

Every app of its own has a help with pictures that also works without internet: click the **?** button or press **F1**. It opens at the page you are on, in the language of the system: the topics on the left, the title of the page on the landscape. You can read it here too:

| App | English | Nederlands |
|---|---|---|
| Settings | [Settings help](apps/settings/help/en.md) | [Hulp bij Instellingen](apps/settings/help/nl.md) |
| Market | [Market help](apps/market/help/en.md) | [Hulp bij Markt](apps/market/help/nl.md) |
| Music | [Music help](apps/music/help/en.md) | [Hulp bij Muziek](apps/music/help/nl.md) |
| Backup | [Backup help](apps/backup/help/en.md) | [Hulp bij Back-up](apps/backup/help/nl.md) |
| Drives | [Drives help](apps/drives/help/en.md) | [Hulp bij Schijven](apps/drives/help/nl.md) |
| Pi Lab | [Pi Lab help](apps/pilab/help/en.md) | [Hulp bij Pi Lab](apps/pilab/help/nl.md) |

![The help of Settings, next to the app](docs/screenshots/help.png)

## Installing

You need a Raspberry Pi 4, 400, 5, 500, CM4 or CM5 with a fresh **Raspberry Pi OS Lite** (trixie, 64-bit). A Pi 5 with 8 GB is what Lychee is made and measured for; a Pi 4 with 4 GB works too, a little slower.

1. Write Raspberry Pi OS Lite (64-bit) to an SD card or SSD with [Raspberry Pi Imager](https://www.raspberrypi.com/software/), and set a user, password and Wi-Fi in its settings.
2. Start the Pi, log in (or connect over SSH) and run:

   ```bash
   curl -fsSL https://mbgroen.github.io/LycheeDesktop/install.sh | sudo sh
   ```

3. Restart the computer. It starts in Lychee Desktop.

The web browser (Chromium), text editor (Mousepad), media player (VLC) and code editor (Geany) come in a package of their own, `lychee-apps`, which the desktop brings along. You can remove any of them in Market without losing the others. What only a Raspberry Pi needs, like Pi Lab and the boot settings, is in the package `lychee-pi`, which comes along by itself.

The installer adds Lychee's signed package repository, so updates arrive like every other update: in Market, or with `sudo apt update && sudo apt full-upgrade`. It refuses a Pi that already has the Raspberry Pi desktop.

### On a PC (beta)

Lychee Desktop also runs on a 64-bit PC or laptop (AMD64), on top of **Debian 13** (trixie). This is a beta: it was tried on one laptop with Intel graphics.

**From a USB stick.** Each [release](https://github.com/mbgroen/LycheeDesktop/releases) has an installer (`lychee-setup.iso`). Write it to a USB stick and start the computer from it: you can try Lychee first, without changing anything, and install it with a few clicks, on the whole disk or next to another system. It needs no network. After the restart, Setup asks for your language, keyboard, Wi-Fi, theme and account. Step by step: [Installing on a PC](docs/installing-on-a-pc.md).

![The installer on the desktop of the USB stick](docs/screenshots/pc-installer.png)

**On a Debian you already have**, without a desktop:

1. Install [Debian 13](https://www.debian.org/distrib/), and under *Software selection* choose no desktop environment (only *standard system utilities*). Leave the root password empty, so that you may use `sudo`.
2. Log in and run (a bare Debian has no `curl`):

   ```bash
   wget -qO- https://mbgroen.github.io/LycheeDesktop/install.sh | sudo sh
   ```

3. Restart the computer. It starts in Lychee Desktop, and Wi-Fi is then in the quick panel.

It brings the firmware for common graphics, Wi-Fi, Bluetooth and sound (about 200 MB). Where the graphics chip does not work, as in some virtual machines, the desktop starts without it, a little slower. For NVIDIA it uses the free driver of Debian, which has not been tried yet; [more about NVIDIA](docs/technical-design.md#21-pcs-and-laptops-beta).

The installer refuses a Debian that already has a desktop, such as GNOME or KDE. It moves the network connection of Debian's installer to NetworkManager, which Lychee uses; a connection with settings of its own, such as a fixed address, stays as it is. The old settings are kept in `/etc/network/interfaces.before-lychee`.

### The ready-made image (beta)

Each [release](https://github.com/mbgroen/LycheeDesktop/releases) has an image with Lychee Desktop installed.

**With your settings from Raspberry Pi Imager** (from Lychee Desktop 2.0.0, Imager 2.0 or newer): add our list once. In Imager choose **App Options → Content Repository → Edit → Use custom URL**, fill in

```text
https://mbgroen.github.io/LycheeDesktop/imager.json
```

and choose **Apply & Restart**. **Lychee Desktop** is then in the list of systems, and Imager offers to set your user name and password, Wi-Fi, SSH, time zone, keyboard and computer name. With a user set there, the Pi starts at the login screen.

**Without that list**, download the image, write it with Imager (*Use custom*) and start the Pi: **Setup** asks for your language, keyboard, Wi-Fi, theme and account. With a screen, you do that on the Pi itself; without one, over VNC (the address is `raspberrypi.local`).

![Setup: choosing a theme](docs/screenshots/setup.png)

A Pi without a screen and without a network cable can still get on Wi-Fi:

- **A Wi-Fi file:** after writing, open the card's boot partition (the drive **bootfs**) on your computer, copy the example `lychee-wifi-example.txt` that is already there to `lychee-wifi.txt` and fill in your country, network name and password. The Pi joins that network when it starts and then removes the file.
- **The Pi's own network:** without that file, the Pi opens a Wi-Fi network of its own a minute after it starts, `Lychee-Setup`, password `lychee-setup`. Join it with a laptop, tablet or phone and connect VNC to `10.42.0.1`. In Setup's Wi-Fi step, choose your own network: the Pi's network then closes, and you connect again over your own network. The Pi's network is only there until Setup is done.

Step by step, with what to do when something doesn't work: [Getting started with the image](docs/getting-started.md).

## How it is built

| Layer | Choice |
|---|---|
| Base | Raspberry Pi OS Lite (trixie, 64-bit); on a PC, Debian 13 (beta) |
| Compositor | labwc (Wayland), from Raspberry Pi OS |
| Shell | Lychee Shell: our own QML design on [Quickshell](https://quickshell.org/about) |
| Apps | Pi Lab, Settings, Market, Music, Setup and a login screen of our own (QML and Python with PySide6) |
| Delivery | The Debian packages `lychee-desktop`, `lychee-pi` (what only a Raspberry Pi needs), `lychee-pc` (what only a PC needs) and `lychee-apps` (the basic apps) from our own signed package repository |

## Documentation

- [Getting started with the image](docs/getting-started.md): writing the card, Wi-Fi without a cable, and Setup.
- [Installing on a PC](docs/installing-on-a-pc.md): the USB stick, trying Lychee and installing it.
- [Technical design](docs/technical-design.md): the parts, how they fit together, and the decisions.
- [Backlog](docs/backlog.md): what is still to do and what is done, for the Raspberry Pi and for PCs.
- [Testing on the Pi](docs/testing-on-the-pi.md): trying changes on a Raspberry Pi.
- [Testing on a PC](docs/testing-on-the-pc.md): the test laptop, installing Debian on it from a distance, and trying Lychee on it.
- [Workflow](docs/workflow.md): branches, pull requests and versions.
- [Concept and mock-ups](https://claude.ai/artifact/Sxy8yPUpuwjBitMoq8neu1): the design Lychee Desktop grew from.

## Helping

Lychee Desktop follows the language of Raspberry Pi OS. Most translations were not yet checked by a native speaker, so corrections are very welcome. A new language is one file per part, plus the help ([how](docs/technical-design.md#37-languages)). Bug reports and ideas are welcome in the [issues](https://github.com/mbgroen/LycheeDesktop/issues).

## Licence

Lychee Desktop is free software: you may use, change and share it under the terms of the [GNU General Public License](LICENSE), version 3 or (at your option) any later version. That applies to the code and to the images, such as wallpapers, logo and icons.

The name **Lychee Desktop** and the logo belong to this project. If you share a changed version, please give it a name and logo of its own, so nobody mistakes it for this project.

*Lychee Desktop is an independent project and not affiliated with Raspberry Pi Ltd. Raspberry Pi is a trademark of Raspberry Pi Ltd.*
