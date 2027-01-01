# Lychee Desktop

**A cheerful, simple desktop for Raspberry Pi OS Lite**, on the Raspberry Pi 4 and newer.

Lychee Desktop turns a Raspberry Pi into a calm, modern computer: a clean top bar, a Dock with your apps, search that also does sums, and apps of its own for the things a Pi is good at. It is the only desktop on the Pi, with its own apps and settings; it does not sit next to the Raspberry Pi desktop.

![Lychee Desktop in the Lychee theme](docs/screenshots/desktop.png)

- **For home users and beginners:** everything works without a terminal. Find and install apps in Market, change settings in Settings, and keep the Pi up to date with one button.
- **For makers and hobbyists:** Pi Lab shows the GPIO pins, turns interfaces like I²C and SPI on, and has starter projects with working Python code.
- **Fruity:** choose a colour theme (Lychee, Blueberry, Kiwi, Orange or Plum), or [make your own](docs/themes.md), and the whole desktop follows, apps included.

> **Status: 3.0.0.** Lychee Desktop runs every day as the desktop of a Raspberry Pi 5 and installs with `apt`. It speaks English, Czech, Danish, Dutch, Finnish, French, German, Greek, Hungarian, Italian, Norwegian, Polish, Portuguese (of Portugal and of Brazil), Russian, Slovak, Spanish, Swedish, Turkish and Ukrainian; it follows the language of Raspberry Pi OS, and more languages are welcome.

## A quick tour

### The desktop

A top bar with the date and the state of the Pi, and the Dock at the bottom. The files, folders and app launchers in your desktop folder show on the background, with the Wastebasket first (it shows when something is in it): open, rename, drag and drop them as you are used to. Drag an icon to wherever you like and it stays there, also after a restart; **Put the icons back in columns** in the right-click menu tidies up again.

![Icons placed freely on the desktop](docs/screenshots/desktop-icons.png)

### Compass and the Dock

The Dock holds your favourite apps and the apps that are open. Right-click an app to keep it in the Dock or take it out, and drag apps to change their order; Settings → Appearance puts back the standard apps. A number on an icon tells how many new notifications an app has, and on Mail how many unread mails. The round search button at the start of the Dock opens **Compass**, and so do the Lychee logo and **Super+Space**; you can type at once. Compass fills the whole screen with your apps, on the landscape of your theme. A click opens an app; the button with three dots on it (or a right-click) tells what the app is and keeps it in the Dock. The buttons above the apps show one category (Internet, Office, Games…), and **Settings** is next to the search field.

Type, and Compass finds apps, the pages of Settings (*printer*, *wallpaper*) and the files and folders in your home folder, by name. It also works out sums like `12*7` and runs actions such as changing the theme or taking a screenshot.

| Compass | Searching |
|---|---|
| ![Compass](docs/screenshots/compass.png) | ![Searching in Compass](docs/screenshots/compass-search.png) |

### Windows

Pull at an edge or a corner of a window to make it larger or smaller; the pointer turns into a double arrow where you can. **Super** with the arrow keys puts a window on a half or a quarter of the screen.

### Files

Your folders, drives and network, in the colours of your theme. Press **F3** for two folders next to each other and drag files from one to the other, **Ctrl+T** for a tab, and choose icons, a list or a compact view at the top right. Right-click to pack or unpack files, to open a folder in the Terminal, or for more. The **Alt** key shows the menu, with the preferences. Files is [Nemo](https://github.com/linuxmint/nemo), the file manager of Linux Mint.

![Files with two folders next to each other](docs/screenshots/files.png)

### Terminal and browser

The Terminal takes the colours of your theme, light or dark, with a clear letter that grows with the text size. Colours or a letter you chose yourself in its preferences stay. A window that is already open keeps its colours; a new one has the new ones. Chromium uses the Lychee theme and title bar.

![The Terminal in the colours of the theme](docs/screenshots/terminal.png)

### Calendar and the quick panel

Click the clock for a calendar, with the time on the landscape of your theme, week numbers and the time settings; a click on a day opens Calendar on that day. With the keyboard, the arrow keys go through the days and Page Up and Page Down through the months. A 24 or 12-hour clock and the day your week starts on are in Settings → Language and time. The pill at the top right opens the **quick panel**, with the landscape of your theme at the top: Wi-Fi, Bluetooth, Do not disturb and dark mode, the volume (and brightness on a touch display), your notifications, and Settings, Lock and Turn off. What has an arrow opens one step deeper in the same panel: the Wi-Fi networks, the Bluetooth devices, the speakers (AirPlay speakers too), and sleep (where the Pi can), log out and restart behind **Turn off…**. **This computer is fine** opens the temperature, memory, clock speed, fan and power use, and remote access (SSH, VNC, Raspberry Pi Connect). When updates are waiting, an icon appears in that pill.

| Calendar | Quick panel |
|---|---|
| ![Calendar under the clock](docs/screenshots/calendar.png) | ![Quick panel](docs/screenshots/quick-panel.png) |

| How the Pi is doing | Turn off, restart, log out |
|---|---|
| ![The Pi in the quick panel](docs/screenshots/quick-computer.png) | ![Turn off in the quick panel](docs/screenshots/quick-power.png) |

### Pi Lab

A pin map of the GPIO header that shows what each pin does and lets you use it as input, output or PWM, with the matching `gpiozero` code. The pin map fits a small screen too, and the pins and projects can be chosen with the keyboard. It turns I²C, SPI, serial and 1-Wire on, scans for sensors, and has starter projects from a blinking LED to a temperature sensor, ready to open in Geany or Visual Studio Code.

| Pins | Starter projects |
|---|---|
| ![Pi Lab: pin map](docs/screenshots/pi-lab.png) | ![Pi Lab: starter projects](docs/screenshots/pi-lab-projects.png) |

### Market

Find, install and remove software: the apps from Debian's catalogue, Raspberry Pi's own apps and a list of recommended ones, with an **app of the week** on top. Every card has its own **Install** or **Open** button. **Updates** is the one place for everything: Raspberry Pi OS and your apps, Lychee Desktop itself and the Pi's bootloader, with your applications and the system listed apart and one button, **Update all**. Choose as many apps as you like: they go in a **queue** and are done one after another, also when you close Market, and a notification says when everything is ready. It can also install updates every day by itself. **Advanced** shows every package for those who want it.

**From Lychee** has our own apps that you can do without: Photos, Music, Camera Studio, Pi Lab and Pit Crew. Remove the ones you do not use; your own files stay. To install one again, your Pi needs an internet connection.

An app that its maker offers as a **.deb** file can be installed too: double-click it in Files, or choose **From a file**. Market first shows what is in it (name, version, maker, website and what else would be installed or removed), warns that nobody has checked it, and asks for your password. Afterwards it is under **Installed**, like every other app. There you also see where each app came from: Debian, Raspberry Pi, Lychee, another source, or a file.

With **Advanced** on, **Software sources** shows where all software comes from. You can turn a source off, choose parts of the Debian and Raspberry Pi sources (such as test updates and source code), or add one by pasting what its maker's website says for Debian: Market checks it first and then asks for your password.

**Flathub**, a large collection of apps, is there for who wants it. With **Advanced** on, *Show apps from Flathub* is under **Software sources**; then the apps that are made for a Pi stand between the others. Every card says where its app comes from. When Debian and Flathub both have an app, it is there once, and on its page you **choose which version** you want, with the number and the size of each. Market says how much there is to download (the first app brings shared parts, often 1 GB), whether Flathub checked that the app comes from its maker, and what it may use. They need no password, are only for you, and get their updates on the same page. Until you turn it on or install one, nothing of Flathub is fetched.

**OrcaSlicer** prepares 3D models for 3D printers of Bambu Lab, Prusa, Creality and many others. It comes from Flathub, so it is among the recommended apps once you turn Flathub on. Open an STL, 3MF or STEP file from Files, and save the result on a USB stick for the printer. Sending straight to a Bambu Lab printer is not possible from a Pi yet; the [help](apps/market/help/en.md) tells why.

![Software sources in Market: Debian, Lychee and Raspberry Pi are needed, others can be turned off](docs/screenshots/market-sources.png)

![Market](docs/screenshots/market.png)

![Market's Updates page: the bootloader, Lychee Desktop and other updates, with a switch for automatic updates](docs/screenshots/market-updates.png)

![Market with a package file: what is in it, a warning and the password](docs/screenshots/market-file.png)

| The queue | Flathub |
|---|---|
| ![Market: one app is being installed, others wait](docs/screenshots/market-queue.png) | ![Market: an app that Debian and Flathub both have, with the choice between the two](docs/screenshots/market-flathub.png) |

### Music

Internet radio, the music in your Music folder and the music on media servers in your network, in the colours of your theme. Radio comes from [radio-browser.info](https://www.radio-browser.info), a free list of some 50,000 stations: the popular stations of your country, a search of all of them, and your favourites, two stations next to each other where there is room. Everything in Music works with the keyboard too. **My music** shows your albums with their covers. Media servers (DLNA/UPnP: a NAS, Plex, Jellyfin) appear on their own in the side bar. Choose the speaker in the player bar or in the quick panel (they are the same setting), AirPlay speakers included; the volume slider sets the speaker's own volume, and the music never jumps to another speaker on its own. AirPlay receivers and speakers work (Yamaha, Denon, AirPort Express and many more), and a receiver with a display shows the title and artist of what plays; Macs, Apple TVs and HomePods need AirPlay 2, which is planned: see [AirPlay speakers](docs/airplay.md). Apple Music and Spotify play in the web browser, to the same speakers.

![Music](docs/screenshots/music.png)

### Backup

**My files** copies your documents, pictures, music and app settings to a USB drive or a second disk in the Pi and brings them back; without a disk it says to connect one, and why. **The whole Pi** copies everything to another disk that the Pi can start from: to move to a larger or faster disk, for example from an SD card to an SSD, or to have a spare one. You see the maker, the size and the contents of every disk, a disk that is too small or in use cannot be chosen, and nothing is erased without your password. More is in [its help](apps/backup/help/en.md).

| My files | The whole Pi |
|---|---|
| ![Backup: My files](docs/screenshots/backup.png) | ![Backup: The whole Pi](docs/screenshots/backup-system.png) |

### Drives

Every disk, USB drive, stick and memory card of the Pi, by the name you gave it, with how much space is free; the technical things (device, file system, partitions) are under **Details**. Open, eject, rename, check or format the drives you plug in; an ejected drive that is still in the Pi comes back with **Connect again**; renaming keeps your files, and formatting first shows the maker, the size and what is on the drive. **Check** looks for errors without changing anything, and when there are any the drive can be repaired, after a question (exFAT, FAT32 and ext4; for NTFS you need Windows). A drive can be encrypted with a password when you format it; Drives then opens it with that password and locks it again. **Write an image** puts a downloaded system on a card or stick: Drives first looks whether the file is good and fits, and compares everything after writing. A picture shows how each drive is divided, with a named block for every partition and for empty space; click one to work with it: make a partition in empty space, remove one, or make an ext4 partition bigger or smaller while its files stay. A second disk built into the Pi can be opened, renamed and formatted too, after your password. The disks the computer itself uses can only be looked at. Disks that keep an eye on themselves (SMART) also tell their health.

| A drive | Formatting |
|---|---|
| ![Drives](docs/screenshots/drives.png) | ![Drives: formatting](docs/screenshots/drives-format.png) |

| Checking and repairing | A drive with a password |
|---|---|
| ![Drives: checking and repairing](docs/screenshots/drives-check.png) | ![Drives: encrypting](docs/screenshots/drives-encrypt.png) |

| Writing an image | Partitions |
|---|---|
| ![Drives: writing an image](docs/screenshots/drives-image.png) | ![Drives: partitions](docs/screenshots/drives-partitions.png) |

| Connecting an ejected drive again |
|---|
| ![Drives: connecting an ejected drive again](docs/screenshots/drives-ejected.png) |

### Camera Studio

Photos, videos and timelapses with a USB camera or a camera module on the flat cable of the Pi. One round button takes the photo or starts and stops the recording; the choices are beside it: the size of the picture, a self-timer, the microphone, how often a timelapse takes a photo, and what your camera lets you set itself (brightness, sharpness, zoom…). On a Pi 5 it records 1920 × 1080 with 30 pictures a second. Photos go to Pictures and videos to Videos, as MP4. Photos of a camera module are 1920 × 1080 at most. The camera modules are so far only tested with a pretend one.

![Camera Studio](docs/screenshots/camera.png)

### Photos

All your photos and videos in one place, newest first, with the months above them. It shows what is in Pictures and Videos, so the photos of Camera Studio and your screenshots are in it by themselves, and you can add folders of your own, also on a USB drive. Search by name, album or date ("July 2025"), give a photo a heart, and put photos together in albums without copying them. **Import** copies photos from a USB stick, a memory card, a camera or a phone into a folder for each month, leaves out what you already have and deletes nothing from the device.

A right-click on a photo or video (on a touchscreen: hold your finger on it) shows what you can do with it. **Delete** is there, at the top of a photo you look at, below the photos you have chosen, and on the Delete key. What you delete goes to the Wastebasket, and **Undo** or Ctrl+Z puts it back.

Editing is simple: turn, mirror, straighten and crop, and change the brightness, contrast, colour and warmth. The original is always kept, so you can go back to it, also months later. Photos of an iPhone (HEIC) can be looked at and edited too; videos only be looked at. Importing is so far only tested with pretend devices. More is in [its help](apps/photos/help/en.md).

| Your library | Editing |
|---|---|
| ![Photos](docs/screenshots/photos.png) | ![Photos: editing](docs/screenshots/photos-editor.png) |

### Pit Crew

An assistant that can also do things for you: it answers questions, and in a folder that you choose it can make and change files and run commands. It asks first and shows exactly what it wants to do; you allow it once, always in that conversation, or not at all. It is shut in: it sees only that folder, has no internet of its own and cannot use `sudo`.

You can add **files and pictures** to a question: click the paperclip, drop them or paste a copied picture. It gets a copy of those files only, not the folder they are in. With **Options** you choose what counts for one conversation: the model, how long it thinks, which extensions take part, and the internet: off, only for extensions, or on.

It works with a model on the internet, with a key that you make yourself. [OpenRouter](https://openrouter.ai/) is free, with an account but without a subscription (about 50 questions a day at the end of 2026; only free models are used). With Anthropic and OpenAI you pay for what you use. The key goes in the keyring of the Pi. What the assistant reads is sent to the provider you chose.

With **extensions** (MCP servers, as other assistants use them) it can do more, such as looking in your notes or on a website. You paste a command, a web address or the settings a website gives, choose which folders it may see and whether it may use the network, and Pit Crew tries it before it is added. Each extension is shut in on its own, and its keys go in the keyring too.

An extension can also be a file (`.mcpb`, as for Claude Desktop). Double-click it in Files: Pit Crew shows who says to have made it and what it can do, asks for its settings, and installs Node when it needs that. After that it is in the list of extensions, where you can change its settings or remove it. A newer file takes the place of the old one and keeps your settings. It says so when a file is only for a Mac or Windows.

It works **in the terminal** too, also from another computer over SSH: type `pitcrew`. A conversation from the window goes on there, and the other way round. It asks permission with one key: 1, 2 or 3. When the keyring of the Pi is locked, as over SSH, it asks for its password first.

Pit Crew is still being made ([the plan](docs/backlog.md#the-ai-assistant)), but you can use it already. It needs a 64-bit system. Do you not want it? Leave it out in Setup, or remove it in Market.

| A conversation | Key, model and folder |
|---|---|
| ![Pit Crew](docs/screenshots/pit-crew.png) | ![Pit Crew: key, model and folder](docs/screenshots/pit-crew-setup.png) |

| The extensions | What an extension may do |
|---|---|
| ![Pit Crew: the extensions](docs/screenshots/pit-crew-extensions.png) | ![Pit Crew: one extension](docs/screenshots/pit-crew-extension.png) |

| An extension from a file | In the terminal |
|---|---|
| ![Pit Crew: an extension file](docs/screenshots/pit-crew-file.png) | ![Pit Crew in the terminal](docs/screenshots/pit-crew-terminal.png) |

| The options of a conversation |
|---|
| ![Pit Crew: the model, the internet, thinking and the extensions of one conversation](docs/screenshots/pit-crew-options.png) |

### Settings

Lychee's own Control Centre. It starts with an overview: your Pi, what needs attention (updates, a disk that is almost full, too little power) and how the network, Bluetooth, sound, appearance and access from outside are set now, each a click away. On the left are all pages in nine groups, the open one with its pages, and above them a search field that also knows other words: "password" finds Login, "firewall" opens Access from outside at the firewall.

![Settings](docs/screenshots/settings.png)

| Group | What is in it |
|---|---|
| Display and appearance | Appearance, Screens |
| Network and internet | Wi-Fi and network, VPN, Online accounts, Access from outside (remote access, sharing folders, the firewall) |
| Sound | Speakers, microphone, volume, the alert sound |
| Devices | Bluetooth, Mouse and keyboard (with the keyboard shortcuts), Printers |
| Apps and notifications | Default apps, Notifications |
| People and login | Your password, logging in, everyone who uses the Pi |
| Power and lock | When the screen turns off and locks, the power button |
| Accessibility | Easier to see, hear and type |
| This Pi | About this Pi, Language and time, Startup and speed, Advanced |

With the keyboard: type to search, the arrow keys choose a page, Enter opens it, **Alt+Left** goes back and **Ctrl+F** searches again. A scroll bar beside the page shows where you are and that there is more; every app has it.

**Appearance** sets the theme, light or dark, the text size, the background, the Dock and the Wastebasket. **Change the colours…** makes a theme of your own: pick a theme colour and the rest moves along, landscape included. Themes can be saved to a file and shared; see [Making your own theme](docs/themes.md).

![Settings: Appearance](docs/screenshots/settings-appearance.png)

![Settings: changing the colours of a theme](docs/screenshots/settings-theme-editor.png)

**Power and lock** sets when the screen turns off and locks, what the power button does (without a monitor, over VNC, the screen stays on; it still locks), and can let the Pi use almost no power when it is off. **Notifications** has do not disturb, a switch per app and whether they show on the lock screen.

| Power and lock | Notifications |
|---|---|
| ![Settings: Power and lock](docs/screenshots/settings-power.png) | ![Settings: Notifications](docs/screenshots/settings-notifications.png) |

### More screens

Plug in a monitor, a projector or a second screen and it works at once, next to the first and with text of a fitting size, also on a 4K screen. In **Settings → Screens** you drag the screens to where they stand, choose the main one, mirror them or turn one off. Your arrangement is remembered for each set of screens, so at home, at work and with a projector it can be different. A change you cannot read goes back by itself after 15 seconds. **Super+P**, or the screen key of a keyboard, switches between side by side, the same on every screen, only the other screen and only the first. When you unplug a screen, its windows come to the one that is left.

| ![Settings: two screens](docs/screenshots/settings-screens.png) |
|---|

### Media keys and touchpad

**Copy and paste** works the same in every field, with Ctrl+C and Ctrl+V or the right-click menu, and what you copied stays when you close the program it came from. Passwords are not kept. It works over VNC too, when your VNC app shares its clipboard.

The keys of a keyboard for brightness, sound, media and flight mode work, and a short picture shows what changed. The media keys control whatever plays: Music, a video in the browser, VLC. **Mouse and keyboard** has settings of its own for a touchpad: tap to click and drag, right-click with two fingers or in the corner, scrolling direction and speed, ignoring it while you type, and off while a mouse is plugged in. Swiping with three or four fingers is not possible (labwc, the window manager, cannot do that); pinch to zoom works in apps that support it.

| ![The brightness key](docs/screenshots/keys.png) | ![Settings: the touchpad](docs/screenshots/settings-input.png) |
|---|---|

**Sound** chooses the speaker and the microphone, with the volume per app, the balance and an alert sound. **Bluetooth** pairs new devices and shows the battery of those you have; you can rename or forget them.

| Sound | Bluetooth |
|---|---|
| ![Settings: Sound](docs/screenshots/settings-sound.png) | ![Settings: Bluetooth](docs/screenshots/settings-bluetooth.png) |

**Accessibility** makes the Pi easier to see, hear and type on: high contrast, larger text, less motion, a magnifier (hold Super and scroll), a screen reader (Orca, installed when you turn it on), an on-screen keyboard that is also on the lock and login screens and can come by itself with a touch screen, and sticky and slow keys. Larger letters and high contrast are also there on the first start and the login screen, under **Readability**.

| Accessibility | High contrast |
|---|---|
| ![Settings: Accessibility](docs/screenshots/settings-accessibility.png) | ![The desktop in high contrast](docs/screenshots/high-contrast.png) |

**Default apps** chooses which app opens web pages, mail, music and so on, or one kind of file, and what happens when you plug in a drive: a notification, opening it in Files, or nothing. Texts open in the text editor, and RTF in LibreOffice Writer when it is installed.

![Settings: Default apps](docs/screenshots/settings-defaults.png)

**Language and time** has the language, keyboard and time zone, a 24 or 12-hour clock and the first day of the week.

| Language and time |
|---|
| ![Settings: Language and time](docs/screenshots/settings-region.png) |

**Startup and speed** shows what the Pi starts from and in which order, keeps the logs after a restart if you want, and does what you would otherwise change in `config.txt` by hand: a faster processor (with a warning about cooling), rotation while starting, a faster SSD connection, and extra hardware such as a sound card, an infrared receiver or a clock module, each with an explanation.

The same page shows the temperature, and lets USB devices use more power on a Pi 5 or switches a case fan on a Pi 4. It can also make the Pi **forget changes at every restart**, for a classroom, an exhibition or a Pi that loses its power often: whatever somebody does, a restart brings the Pi back to how you left it. Everything saved on the Pi is then lost at a restart, also in your home folder, and updates wait until you turn it off again there.

| Starting | Speed and extra hardware |
|---|---|
| ![Settings: Startup and speed](docs/screenshots/settings-boot.png) | ![Settings: performance and extra hardware](docs/screenshots/settings-performance.png) |

**Advanced** has the rest of what `raspi-config` can do, for the few who need it: logging in over the serial port, names of network adapters, starting or installing over the network, two copies of the bootloader and analogue video. Below that, under **Can do harm**, are resetting the bootloader, test versions of Raspberry Pi OS and an administrator without a password. Those say what can go wrong and ask once more.

| Advanced |
|---|
| ![Settings: Advanced](docs/screenshots/settings-advanced.png) |

**Access from outside** turns on SSH and VNC, and shares folders with a Mac or PC: choose any folder in your home folder or on a drive, whether others may only look or also change files, and a password that is only for sharing. The Pi then shows in the Finder under Network; on Windows, type `\\` and the name of the Pi in the address bar of Explorer. At the bottom, the **firewall** is one switch that keeps other computers out, except for what you turned on above it.

| Remote access and shared folders | Firewall |
|---|---|
| ![Settings: Access from outside](docs/screenshots/settings-access.png) | ![Settings: the firewall](docs/screenshots/settings-firewall.png) |

**Wi-Fi and network** shows the Pi's address with a QR code and the Wi-Fi networks nearby: click one and type its password. Below them are the networks it knows, in the order it tries them. A proxy server, for a school or company, is there too. **VPN** connects WireGuard or OpenVPN, with the file of your provider or by hand; while one is connected, the top bar shows a shield. **Online accounts** signs you in once for Mail and Calendar, with Google, iCloud, Nextcloud, or any other provider with IMAP or CalDAV. In Mail, what you have not read is bold, with a coloured line in front. The passwords are in the keyring of the Pi. Mail from Microsoft (Outlook, Hotmail) does not work. **Printers** adds a printer it finds on the network or on USB, and shows its ink. **People and login** has your password and logging in, and adds and removes people; an administrator unlocks it with their own password.

| Wi-Fi and network | Printers |
|---|---|
| ![Settings: Wi-Fi and network](docs/screenshots/settings-network.png) | ![Settings: Printers](docs/screenshots/settings-printers.png) |

![Settings: joining a Wi-Fi network](docs/screenshots/settings-wifi.png)

| VPN | People and login |
|---|---|
| ![Settings: VPN](docs/screenshots/settings-vpn.png) | ![Settings: People and login](docs/screenshots/settings-users.png) |

![Settings: Online accounts](docs/screenshots/settings-accounts.png)

### Login, lock screen and themes

A login screen of its own, in the colours of the last theme, with a choice of language and, when more people use the Pi, a list of them (click, or the arrow keys; who logged in last is already chosen), and a lock screen in the same style (**Super+L**). **Readability** at the bottom of the login screen makes the letters larger and the contrast higher, and the eye shows the password you type. When more people use the Pi, **Switch person** on the lock screen lets someone else log in while your programs stay open behind the lock (music plays on until they have logged in); your own password brings you back to them, and before the Pi restarts or turns off it says who is still logged in. Choose a theme in Settings or Compass and the top bar, Dock, window frames, apps and wallpaper follow at once; every theme has a calm landscape in its own colours. Every theme also has a dark mode, with the landscape at night; *Automatic* follows the sunset and sunrise where you live, going by your time zone.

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
| Camera Studio | [Camera Studio help](apps/camera/help/en.md) | [Hulp bij Camera Studio](apps/camera/help/nl.md) |
| Drives | [Drives help](apps/drives/help/en.md) | [Hulp bij Schijven](apps/drives/help/nl.md) |
| Photos | [Photos help](apps/photos/help/en.md) | [Hulp bij Foto's](apps/photos/help/nl.md) |
| Pit Crew | [Pit Crew help](apps/assistant/help/en.md) | [Hulp bij Pit Crew](apps/assistant/help/nl.md) |
| Pi Lab | [Pi Lab help](apps/pilab/help/en.md) | [Hulp bij Pi Lab](apps/pilab/help/nl.md) |

![The help of Settings, next to the app](docs/screenshots/help.png)

## Installing

You need a Raspberry Pi 4, 400, 5, 500, CM4 or CM5 with a fresh **Raspberry Pi OS Lite** (trixie, 64-bit). A Pi 5 with 8 GB is what Lychee is made and measured for; a Pi 4 with 4 GB works too, a little slower.

1. Write Raspberry Pi OS Lite (64-bit) to an SD card or SSD with [Raspberry Pi Imager](https://www.raspberrypi.com/software/), and set a user, password and Wi-Fi in its settings.
2. Start the Pi, log in (or connect over SSH) and run:

   ```bash
   curl -fsSL https://mbgroen.github.io/LycheeDesktop/install.sh | sudo sh
   ```

3. Restart the Pi. It starts in Lychee Desktop.

The web browser (Chromium), text editor (Mousepad), media player (VLC) and code editor (Geany) come in a package of their own, `lychee-apps`, which the desktop brings along. You can remove any of them in Market without losing the others, and the same goes for our own apps Photos, Music, Camera Studio, Pi Lab and Pit Crew. Files, the Terminal, Settings, Market, Backup and Drives always stay.

The installer adds Lychee's signed package repository, so updates arrive like every other update: in Market, or with `sudo apt update && sudo apt full-upgrade`. It refuses a Pi that already has the Raspberry Pi desktop.

### The ready-made image (beta)

Each [release](https://github.com/mbgroen/LycheeDesktop/releases) has an image with Lychee Desktop installed.

**With your settings from Raspberry Pi Imager** (from Lychee Desktop 2.0.0, Imager 2.0 or newer): add our list once. In Imager choose **App Options → Content Repository → Edit → Use custom URL**, fill in

```text
https://mbgroen.github.io/LycheeDesktop/imager.json
```

and choose **Apply & Restart**. **Lychee Desktop** is then in the list of systems, the latest full release and a newer beta if there is one, and Imager offers to set your user name and password, Wi-Fi, SSH, time zone, keyboard and computer name. With a user set there, the Pi starts at the login screen.

**Without that list**, download the image, write it with Imager (*Use custom*) and start the Pi: **Setup** asks for your language, keyboard, the name of the Pi, Wi-Fi, theme, apps and account. With a screen, you do that on the Pi itself; without one, over VNC (the address is `raspberrypi.local`).

![Setup: choosing a theme](docs/screenshots/setup.png)

Everything is in the image, so Setup needs no internet connection. In the step **Your apps** every app is on; turn off what you do not want, and Setup removes it. You can always install it again with Market, but then your Pi needs an internet connection. (When Raspberry Pi Imager made your account, Setup does not appear: remove apps in Market instead.)

![Setup: choosing your apps](docs/screenshots/setup-apps.png)

A Pi without a screen and without a network cable can still get on Wi-Fi:

- **A Wi-Fi file:** after writing, open the card's boot partition (the drive **bootfs**) on your computer, copy the example `lychee-wifi-example.txt` that is already there to `lychee-wifi.txt` and fill in your country, network name and password. The Pi joins that network when it starts and then removes the file.
- **The Pi's own network:** without that file, the Pi opens a Wi-Fi network of its own a minute after it starts, `Lychee-Setup`, password `lychee-setup`. Join it with another computer, a tablet or a phone and connect VNC to `10.42.0.1`. In Setup's Wi-Fi step, choose your own network: the Pi's network then closes, and you connect again over your own network. The Pi's network is only there until Setup is done.

Step by step, with what to do when something doesn't work: [Getting started with the image](docs/getting-started.md).

## How it is built

| Layer | Choice |
|---|---|
| Base | Raspberry Pi OS Lite (trixie, 64-bit) |
| Compositor | labwc (Wayland), from Raspberry Pi OS |
| Shell | Lychee Shell: our own QML design on [Quickshell](https://quickshell.org/about) |
| Apps | Pi Lab, Settings, Market, Music, Photos, Camera Studio, Setup and a login screen of our own (QML and Python with PySide6) |
| Delivery | The Debian packages `lychee-desktop`, `lychee-pi` (Pi Lab and the boot settings) and `lychee-apps` (the basic apps) from our own signed package repository |

## Documentation

- [Getting started with the image](docs/getting-started.md): writing the card, Wi-Fi without a cable, and Setup.
- [Technical design](docs/technical-design.md): the parts, how they fit together, and the decisions.
- [Backlog](docs/backlog.md): what is still to do and what is done.
- [Testing on the Pi](docs/testing-on-the-pi.md): trying changes on a Raspberry Pi.
- [Workflow](docs/workflow.md): branches, pull requests and versions.
- [Concept and mock-ups](https://claude.ai/artifact/Sxy8yPUpuwjBitMoq8neu1): the design Lychee Desktop grew from.

## Helping

Lychee Desktop follows the language of Raspberry Pi OS. Most translations were not yet checked by a native speaker, so corrections are very welcome. A new language is one file per part, plus the help ([how](docs/technical-design.md#37-languages)). Bug reports and ideas are welcome in the [issues](https://github.com/mbgroen/LycheeDesktop/issues).

## Licence

Lychee Desktop is free software: you may use, change and share it under the terms of the [GNU General Public License](LICENSE), version 3 or (at your option) any later version. That applies to the code and to the images, such as wallpapers, logo and icons.

The name **Lychee Desktop** and the logo belong to this project. If you share a changed version, please give it a name and logo of its own, so nobody mistakes it for this project.

*Lychee Desktop is an independent project and not affiliated with Raspberry Pi Ltd. Raspberry Pi is a trademark of Raspberry Pi Ltd.*
