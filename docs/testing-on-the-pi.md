# Testing on the Pi


Lychee Desktop is tested on a Pi with a **fresh Raspberry Pi OS Lite** (trixie, 64-bit), so nothing works by accident because it was already installed. You can look at it in two ways:

- as **the desktop** of the Pi, on the whole screen (over VNC when the Pi has no monitor);
- as a **test window** inside that desktop: a second labwc with Lychee Shell in it. Handy for a quick look.

## Once

1. Make sure you can reach the Pi over SSH without a password:
   ```bash
   ssh-copy-id -i ~/.ssh/rsa_michiel.pub michiel@pi5.lan
   ```
2. Another Pi, user or key? Copy `tools/pi.env.example` to `tools/pi.env` and change it.
3. Prepare the Pi (trixie-backports, Quickshell, grim, wtype, notify-send, the Inter font):
   ```bash
   tools/prepare-pi.sh
   ```

## Lychee Desktop as the desktop

```bash
tools/login-session.sh install    # build and install the package, and copy the files you work on
tools/login-session.sh status     # installed version and login settings
```

The package makes Lychee the session of the login system (also with automatic login) and lets the Pi start to the desktop; after the first install, restart the Pi or the login system (`sudo systemctl restart lightdm`). VNC is turned on in the quick panel → This Pi → Remote access, or with `sudo raspi-config nonint do_vnc 0`.

### The package and the files you work on

The package puts Lychee in `/usr/share/lychee`. While `~/lychee` exists on the Pi, Lychee Desktop uses that folder instead, so you can try changes without building a package. `tools/to-pi.sh` copies the shell, session settings and apps there; the shell reloads them at once, also in the real session.

```bash
tools/to-pi.sh                    # copy your changes to ~/lychee on the Pi
tools/package.sh                  # build the package on the Pi, into build/
tools/package.sh install          # build and install it
```

### SD card and SSD

A test Pi with both an SD card and a USB SSD can start from either; the other one is always the fallback.

```bash
tools/boot.sh sd                  # restart from the SD card
tools/boot.sh ssd                 # restart from the SSD
tools/boot.sh                     # what the Pi runs from now
```

## Every time (test window)

| What | Command |
|---|---|
| Start the test window (also copies the latest files) | `tools/test-window.sh start` |
| Only update the files (Quickshell reloads by itself) | `tools/to-pi.sh` |
| Another colour theme | `tools/theme.sh Kiwi` |
| Screenshot of the test window (goes into `shots/`) | `tools/screenshot.sh` |
| Screenshot of the whole screen | `tools/screenshot.sh full` |
| Messages from the shell | `tools/test-window.sh log` |
| Close the test window | `tools/test-window.sh stop` |

You see the test window on the Pi's screen, or over VNC.

## Test scripts

| What | Command |
|---|---|
| One Settings page as a picture, off-screen, with the errors it gives | `tools/settings-shot.sh <page>` |
| Settings: every page, and every piece of a page with a name of its own (`--firewall`), by mouse, keyboard, name and search, and what the overview says, with pictures of it | `tools/settings-nav-test.sh` |
| The login screen with one, three and many people, light and dark: keys, clicks, who logged in last, who is still logged in, what a screen reader gets; and Setup from the first to the last step with the keyboard, on normal and small screens with large letters, off-screen (a minute) | `tools/login-test.sh` |
| Copy and paste by menu and keys in every app and the shell, between programs (Xwayland, the terminal, Chromium, LibreOffice), after a program has closed, and over VNC (a minute; `ON=docker` without `office`; the Pi borrows `wl-clipboard` from the container when it is not there) | `tools/copy-paste-test.sh [fields\|<app>\|between\|keep\|terminal\|shell\|lock\|office\|vnc]` |
| The window of Pit Crew with the real goose and a pretend model, keyring, mouse and keyboard; `look-…`: pictures (half a minute, no key needed) | `tools/assistant-window-test.sh [talk\|faults\|flow\|options\|extensions\|file\|start\|look-light\|look-dark\|look-largest\|look-<language>]` |
| The engine of the assistant with a pretend model: questions, permission, trying to get out of its fence and to find the key, extensions and extension files in theirs, files with a question, the internet of a conversation, and the terminal version (half a minute, no key needed). `ON=docker`: extensions with the network and Node, in a container on the Mac | `tools/assistant-test.sh [chat\|escape\|folders\|words\|addon\|address\|file\|files\|options\|terminal\|network\|keys]`; `OWN="a.mcpb b.mcpb" … own`: do real extension files start |
| Switch person with two people, in virtual machines with the real LightDM, labwc, logind and VNC server on the Mac (Docker and QEMU; a minute and a half, the first time ten minutes more; nothing on the Pi changes) | `tools/switch-test.sh` |
| A new name of the Pi: found by it at once, and VNC connects to it with a certificate for that name, in the same virtual machine (half a minute; the name of the Pi itself never changes) | `tools/switch-test.sh name` |
| Who counts as logged in and when a restart asks first, on the Mac | `tools/people-test.py` |
| By which name other computers find the Pi (`pi5.lan` or `pi5.local`), with a pretend network, on the Mac | `tools/netname-test.py` |
| Notifications, lock screen, idle and power button, off-screen | `tools/power-test.sh` |
| More screens, off-screen: labwc plugs pretend screens in and out, with the windows, the lock screen, Super+P, Settings and the login screen (a minute and a half; or only the parts you name). Needs `wtype`: `ON=docker` has it, or take it along with `WTYPE=<file>` | `tools/screens-test.sh` |
| Which arrangement and scale is chosen and kept, with pretend monitors, on this Mac | `tools/screens-test.py` |
| A screen that was turned off always comes back; a virtual one (no monitor) stays on, off-screen | `tools/blank-test.sh` |
| The numbers on the icons in the Dock: notifications, apps that give a number themselves and the unread mails of a pretend mailbox, off-screen (a minute) | `tools/dock-numbers-test.sh` |
| The Wastebasket on the desktop and in the Dock shows when it is full, off-screen | `tools/wastebasket-test.sh` |
| Which app opens a text and an RTF file, with and without LibreOffice, with pretend apps | `tools/open-with-test.sh` |
| Whether messages, buttons and the list of Mail can be read in GTK 3 apps, in every theme (half a minute) | `tools/gtk-test.sh` |
| Files (Nemo): opening folders, our defaults, the Dock, the theme, the clock, the terminal, unpacking, off-screen; where Nemo is not installed it is unpacked for the test, without packing and Dutch | `tools/files-test.sh` |
| The colours of the Terminal and the look of a new Chromium profile, on any computer | `tools/terminal-test.py` |
| Mail starts at someone's first login and later ones (the keyring is there), off-screen | `tools/keyring-test.sh` |
| Dragging desktop icons to places of their own, with a pretend mouse, off-screen | `tools/desktop-icons-test.sh` |
| The media keys of a keyboard (brightness, sound, media, flight mode) and the touchpad settings, off-screen with a pretend screen and player; the key bindings only with `wtype` (`ON=docker` has it). Real keys and touchpad by hand | `tools/keys-test.sh` |
| The shortcuts for windows (halves, quarters, *Show the desktop*), pulling at the edges and corners of a window (`resize`, `resize-app`) and pictures of the title bars and the list of Alt+Tab, off-screen; the same answers are wanted from labwc 0.20 and 0.8.3 (`ON=docker`). On the Pi it needs Docker on the Mac, for `wtype` (a minute and a half) | `tools/windows-test.sh` |
| Almost every screen at once, off-screen, to look at a change of the look: light, dark, large letters, German, a small screen (`SMALL=800x480`: a smaller one); Setup, login and lock also in high contrast (`setup-hc`, `lock-small-big`…); `tools/look.sh` alone names the parts | `tools/look.sh l1 dark1` |
| Music, Pi Lab and the calendar with the keyboard only, off-screen; pictures of My music in `shots/`. The calendar needs `wtype` (borrowed from the container of `tools/docker.sh`) | `tools/keyboard-test.sh` |
| Whether this code is as fluid and light as `develop` (or another commit): frames, rest and memory, on the graphics chip | `tools/measure.sh` |
| The 24 or 12-hour clock and the first day of the week, off-screen (top bar, calendar, Settings, lock and login screen, GTK) | `tools/formats-test.sh` |
| Accessibility: contrast, on-screen keyboard, sticky keys, lock and login, what a screen reader gets (or only the parts you name) | `tools/accessibility-test.sh` |
| Slow keys, on a pretend keyboard (asks for the sudo password) | `tools/accessibility-test.sh slow` |
| Every app really ends when its window is closed; how busy Music is | `tools/close-test.sh`, `tools/close-test.sh load` |
| Music plays, pauses and moves to another speaker, and goes on when its playing part hangs or a station goes silent or its speaker goes away, never on another speaker; the AirPlay helper ends with the shell, and an AirPlay speaker gets sound again after a pause (a pretend one; no sound) | `tools/music-test.sh` |
| Title, artist and progress reach an AirPlay receiver, and the sound to it stays whole, also with a password, a busy Pi, a receiver that goes away or comes later; its volume is never louder than chosen, and follows the knob on the receiver; Music moves to another speaker once, and never back, also when that one turned up later (on this Mac, in Docker, with pretend receivers) | `tools/airplay-titles-test.sh` |
| Another AirPlay speaker with two real receivers, softly: start a station on the first and choose the second. It plays there within about ten seconds, and the list stays still. Also with one of them switched on only after logging in, and while two computers watch over VNC | by hand |
| The slider and the knob of a real Yamaha follow each other; it plays silence and stays below 27 of 161, but what plays on AirPlay stops | `tools/airplay-real-test.sh Name.local` |
| Ejecting, renaming, formatting, checking and repairing (also of real damage), encrypted drives, writing an image (every kind of file) and making, removing and resizing partitions, with everything that must be refused, with the real UDisks, on a file that acts as a drive: in a container on the Mac (Docker must run); the first three also on the Pi itself (asks for the sudo password) | `tools/drives-test.sh`, `tools/drives-test.sh real` |
| The helper of the home folder backup on a file that acts as a disk, in a container on the Mac (Docker must run) | `tools/backup-helper-test.sh` |
| Formatting and renaming on a real USB disk, with ext4, FAT32 and exFAT. **It erases that disk**, and only starts when the model and size are right and there is no file on it (asks for the sudo password) | `tools/drives-test.sh disk <model> <GB>` |
| Camera Studio with a pretend camera, mouse and keyboard, off-screen: photos, videos (also with sound), timelapses, a full disk, closing halfway, a camera taken out, a camera module on the flat cable (`flat`); also dark, with the largest text and in other languages | `tools/camera-test.sh` |
| How many pictures a second Camera Studio records, and how busy the Pi is then | `tools/camera-measure.sh` |
| Camera Studio with the real USB camera and its microphone, off-screen: every size, photo, video, timelapse and the settings of the camera; prints only numbers and keeps nothing (a minute; close the app first) | `tools/camera-real-test.sh` |
| Photos with pretend photos, videos and devices, off-screen: finding, small pictures, editing and going back, importing, albums, mouse and keyboard, the right-click menu, deleting and undo (`deleting`), 6000 photos (`many`: how fluid it is); also dark, with the largest text and in other languages. Installs nothing: what the Pi misses is unpacked for the test | `tools/photos-test.sh` |
| The app Drives, used with a pretend mouse and keyboard and pretend disks, off-screen; also dark, with the largest text and in other languages | `tools/drives-pages-test.sh` |
| Connecting an ejected USB drive again: the root helper and the list of ejected drives with a pretend `/sys`, on the Mac; then the helper on the Pi with a really ejected drive (asks for the sudo password) | `tools/usb-test.py`, `tools/usb-again-test.sh` |
| Copying the system, on files that act as disks, and what is refused. In a container on the Mac (Docker must run), or on the Pi itself (asks for the sudo password) | `tools/copy-test.sh`, `tools/copy-test.sh real` |
| The app Backup (also without a disk) and the page Startup and speed, the proxy server, *Completely off* and Advanced, clicked through with a pretend `sudo` | `tools/boot-pages-test.sh` |
| Forgetting changes at restart (overlay file system), with the real `raspi-config` on pretend files, and its page; no restart | `tools/overlay-test.sh` |
| The same for real: restarts the Pi twice, which forgets what is saved in between (asks for the sudo password) | `tools/overlay-restart-test.sh on`, then `off` |
| What is found out about the computer (runs on any computer, no Pi needed) | `tools/hardware-test.py` |
| The Dock and quick panel show only what the computer has, on this Pi and a pretend Pi 4, off-screen | `tools/hardware-shell-test.sh` |
| The Dock and the quick panel with a pretend mouse and keyboard, off-screen: the search button, Tab, Escape, one step deeper and back, what a screen reader hears, and that the panel stays above the Dock, also on a small screen | `tools/panel-test.sh` |
| Choosing a Wi-Fi network in Settings, off-screen with a pretend NetworkManager: a wrong and a right password, known, open and hidden networks, trouble, the keyboard, what a screen reader hears. The Pi keeps its own connection | `tools/wifi-test.sh` |
| What Settings changes with `raspi-config` (Wi-Fi power, proxy, logs, Advanced…), its sudo rules, and the settings of the bootloader; the real `raspi-config`, in a container on this Mac | `tools/raspi-settings-test.sh` |
| `config.txt` and rotation (runs on any computer, no Pi needed) | `tools/bootconfig-test.py` |
| Your own themes: bad and good theme files, saving, adding and removing one, the shell, apps and login screen follow (`files`: only the files, on your own computer) | `tools/themes-test.sh` |
| *Automatic* changes the desktop, apps and login screen by itself at sunset and sunrise, also with the screen off or locked (a pretend clock, in a container on your own computer) | `tools/daynight-test.sh` |
| The times of sunrise and sunset, for many places (on your own computer) | `tools/sun-test.py` |
| The help of every app: the button, topics and pictures, in English, Dutch and the fallback, without a network | `tools/help-test.sh` |
| Texts without a translation (on the Mac) | `tools/i18n-check.py nl` |

A Pi you can no longer reach because Wi-Fi is off: put its SD card in the Mac and run `tools/sd-wifi.sh`.

## Compass

The round search button of the Dock opens Compass, and you can type at once. Compass also opens with a click on the Lychee logo, or with **Super+Space** or **Alt+Space**. Pressing and releasing only the Super key (Windows or Command key) also works, but in the test window only if the normal desktop does not use that key itself. Over VNC from a Mac it depends on the VNC app whether the Command key gets through.

With nothing typed, Compass shows all apps over the whole screen, with category chips under the search field (only the categories that have apps); a chip shows only that category, and typing searches everything again. A click opens an app; its button with three dots, a right-click or the Menu key shows what it is and keeps it in the Dock. Type to search, choose with the arrow keys and open with Enter; Tab goes to the categories. A click beside the apps or Escape goes back.

Try a page of Settings (`printer`, `wallpaper`) and the name of a file or folder in your home folder; files come a moment later, at the end of the list. Hidden files are not found. Compass works out a sum like `12*7`; Enter copies the result.

## Desktop icons

What is in your desktop folder shows on the background: `~/Desktop`, or the name in your language (`xdg-user-dir DESKTOP` tells which). One click selects, a double click or Enter opens, Escape or a click on the empty desktop deselects; F2 renames and Delete moves to the Wastebasket. Right click on the desktop for a new folder or text file, on an icon to open, rename or throw it away. Select several with Ctrl+click, Shift+click or a box drawn on the empty desktop, and drag them together. Drag files from Files onto the desktop or onto a folder on it, or icons to Files or the Wastebasket. The Wastebasket is the first icon on the desktop, and crumpled paper sticks out of it when something is in it (also in the Dock); Settings → Appearance → Wastebasket → On the desktop takes it away. A new or removed file shows within a few seconds.

Drag an icon to another place and it stays there, and so do all the others; drop one onto another and it goes next to it. The places are in `~/.config/lychee/desktop-icons.json`; right click → Put the icons back in columns removes them. `tools/desktop-icons-test.sh` tries all of this off-screen.

Putting a few things there to try it:

```bash
d=$(xdg-user-dir DESKTOP); mkdir -p "$d/A folder"; echo hello > "$d/A note.txt"
cp /usr/share/applications/chromium.desktop "$d/"     # an app launcher: shows the app's icon and starts it
```

## Quick panel and notifications

Click the pill at the top right with temperature, Wi-Fi, sound and the bell. There you find Wi-Fi, Bluetooth, Do not disturb, dark mode, the volume, one line about the Pi and your notifications, and at the bottom Settings, Lock and Turn off…. What has an arrow opens a page in the same panel; the arrow at its top left, or Escape, goes back. `ipc call quickpanel page wifi` (or `bluetooth`, `sound`, `computer`, `remote`, `power`) opens a page while the panel is open. `tools/panel-test.sh` tests it all with a pretend mouse and keyboard, off-screen.

**Sound:** click the round arrow next to the volume for the list of outputs (HDMI, headphones, Bluetooth). The checked one plays; click another to switch. At the bottom, **AirPlay speakers** adds AirPlay speakers on your network (AirPort Express, many hi-fi receivers) to that list, with the same speakers as Music: Macs, Apple TVs and HomePods only take AirPlay 2, and stay out of both lists (`pw-dump | grep lychee.airplay` shows them marked `2`). To test: turn it on, wait a few seconds, open the list again and choose the AirPlay speaker, then play something in VLC or Chromium. Check too that no Mac, Apple TV or HomePod shows up in the list, and that after choosing one there (when you still had it in an older version) the sound returns to a speaker that can play. Check also that `pgrep -a pipewire` shows a second `pipewire -c …/pipewire-airplay.conf` while the switch is on and not after it is off. It needs `avahi-daemon` running (`systemctl status avahi-daemon`). `qs -p "$(cat ~/.cache/lychee/dir)/shell" ipc call quickpanel page sound` opens the list (after `ipc call quickpanel open`). When the Pi has no other speakers (no monitor, only VNC), PipeWire makes the first AirPlay speaker it finds the output; tested on a Pi 5 with an Apple TV, two Yamaha receivers and two Macs.

The test window has a D-Bus of its own, so notifications from apps in the test window reach Lychee Shell and not the normal desktop. Sending a test notification on the Pi:

```bash
DBUS_SESSION_BUS_ADDRESS=$(cat ~/.cache/lychee/dbus) notify-send "Hello" "A test notification"
```

Careful: turning Wi-Fi off or choosing another network in the test window really changes the Pi's connection. If you work over SSH or VNC over Wi-Fi, you lose the connection.

## Bluetooth and brightness

The **Bluetooth** tile opens the paired devices and the devices nearby. Put a keyboard, mouse or headphones in pairing mode and click it in the list; when the device needs a code or a "yes", the question appears in the quick panel. Paired devices are trusted, so they come back by themselves after a restart. Trying the questions without a device:

```bash
qs -p "$(cat ~/.cache/lychee/dir)/shell" ipc call bluetooth simulate confirm   # or display, pin, passkey, authorize; "" hides it
```

The **brightness** slider only shows with a screen whose backlight the Pi controls, such as the Raspberry Pi touch displays. Without one, point the shell at a fake backlight: a folder with `<name>/max_brightness` and `<name>/brightness` in `LYCHEE_BACKLIGHT_DIR`.

## Another computer

`LYCHEE_COMPUTER=pi4` (or `pi5`, `pi5-display`, `pi3`, `other`) lets the shell and the apps think they run on that computer, to see what they hide. The root helpers do not listen to it. From a terminal on the Pi:

```bash
LYCHEE_COMPUTER=pi4 python3 ~/lychee/apps/settings/settings.py
```

## Another language

Lychee follows the language of Raspberry Pi OS (`sudo raspi-config` → Localisation, later in Settings; then log in again). To look at another language without changing the Pi, start Pi Lab with that language from a terminal on the Pi:

```bash
LANG=nl_NL.UTF-8 python3 ~/lychee/apps/pilab/pilab.py
```

`tools/i18n-check.py` (on the Mac) lists texts without a translation.

## What is where on the Pi

| What | Where |
|---|---|
| The installed package | `/usr/share/lychee`, the session in `/usr/bin/lychee-session`, root helpers in `/usr/libexec/lychee` |
| The files you work on | `~/lychee` (remove it to use the package again) |
| Settings | `~/.config/lychee` (`theme`, `colors`) |
| Session state and logs | `~/.cache/lychee` (`display`, `dbus`, `dir`, `shell.log`) |

## Pi health

The top bar and the quick panel show whether the Pi gets enough power and does not get too hot. When something goes wrong, a warning triangle appears in the top bar with a notification and advice. A click on the line about the Pi in the quick panel also shows the temperature, memory, clock speed, the fan and (on the Pi 5) the power use and the supply voltage.

Faking a problem without a bad power supply:

```bash
qs -p "$(cat ~/.cache/lychee/dir)/shell" ipc call health simulate 0x50005   # too little power, now
qs -p "$(cat ~/.cache/lychee/dir)/shell" ipc call health simulate 0x10000   # too little power earlier
qs -p "$(cat ~/.cache/lychee/dir)/shell" ipc call health real               # back to the real values
```

## Remote access

In the quick panel, click the line about the Pi and then **Remote access** for a short list of switches for SSH, VNC and Raspberry Pi Connect. Below them are the Pi's name, its IP address and your user name (click to copy), with a QR code to connect from your phone or tablet.

- Sharing folders is in Settings → Access from outside, through the helper `lychee-share`. `tools/share-test.sh` tests it with the real Samba and a person made for the test; it asks for the sudo password, so run it in a terminal.
- SSH and VNC are turned on and off with `raspi-config`, through the helper `lychee-access` (sudo without a password, only for these four choices).
- Turning one off asks first: whoever is connected over SSH or VNC at that moment is disconnected. **Careful:** do not turn VNC off while you test over VNC.
- The firewall is in Settings → Access from outside, through the helper `lychee-firewall`. `tools/firewall-test.sh` tests it in Docker on the Mac (half a minute, no password, nothing on the Pi changes). `tools/firewall-real.sh` tests the installed package on the Pi from the Mac, with SSH and VNC connected (half a minute, no password); after a restart, `tools/firewall-real.sh look`. By hand: open a shared folder, play on an AirPlay speaker and look for a printer. See the rules with `sudo nft list table inet lychee`; locked out? `sudo /usr/libexec/lychee/lychee-firewall off` on the Pi itself.
- Wi-Fi networks nearby are in Settings → Wi-Fi and network. By hand, at the screen of the Pi (not over SSH or VNC, since you lose the connection): join a network with a wrong password first, then with the right one, and look that the network is not under *Known Wi-Fi networks* after the wrong one.
- VPN connections are in Settings → VPN, through NetworkManager and the helper `lychee-vpn`. `tools/vpn-test.sh` tests them in Docker on the Mac with a WireGuard and an OpenVPN server of its own (a minute, no password, nothing on the Pi changes). By hand on the Pi: add the file of a real provider, connect, look at a website that shows your address and one that tests for DNS leaks, change Wi-Fi with the VPN on, and disconnect. **Careful:** over SSH or VNC from outside your own network, a VPN that takes all traffic ends your connection.
- Online accounts are in Settings → Online accounts. `tools/accounts-test.sh` tests them in Docker on the Mac with pretend providers (a minute, no password, nothing on the Pi changes). By hand on the Pi, with accounts of your own: add iCloud (with an app-specific password), Google (it goes on in the browser) and a Nextcloud or other mail account; open Mail and Calendar and look that mail and appointments come in; send a mail; turn an account off for one app; log out and in, also with automatic login, and look that both still work; use the button for online accounts in Calendar, which must open Settings; remove an account. Keep pictures of it out of the repository.
- Raspberry Pi Connect is turned on with `rpi-connect on`. If you are not signed in yet, "Sign in in the browser…" opens the sign-in page.
- The QR code is made with `qrencode`.

**A new name in Setup** (backlog item 69), once with a new image, over VNC:

1. In Setup, give the Pi another name (`pi5`). The page says which address works when Setup is done; the last page repeats it.
2. After **Start**, connect VNC to that address, with your user name and password. Then it must work without a restart.
3. Not? Note what the VNC app says, and try the Pi's IP address. If that works, it is the name. If the app says that the identity or certificate changed, it remembers the Pi from before: remove the Pi from the app's list and try again.
4. Restart the Pi and connect to the same address again.

## Market

Market installs and removes software through the root helper `lychee-packages` (sudo without a password, only for its own commands). It never removes `lychee-desktop` or `lychee-pi`. Try what a removal would do without doing it:

```bash
apt-get -s remove <package>       # a dry run: shows what would be removed
```

`tools/update-test.sh` tests the Updates page and automatic updates with pretend commands; `tools/package.sh && tools/auto-update-test.sh` installs the package and runs one real automatic update (asks for the sudo password).

`tools/apps-test.sh` builds the packages and checks with apt dry runs (nothing changes, no password; under a minute) that a new install brings everything, that every way to update brings `lychee-pi` and removes nothing (from what the Pi has now and from the newest published version), that `autoremove` keeps the apps and the Pi's packages, and that the files really move from the one package to the other; `tools/apps-test.sh real` updates the Pi the way Market does and checks the result (asks for the sudo password).

`tools/own-apps-test.sh` tests, in containers on the Mac (Docker must run; half a minute, no password), that Photos, Music, Camera Studio, Pi Lab and Pit Crew are packages of their own: updating from 3.26.0 keeps them all, a removed one goes completely and does not come back with an update, it can be installed again, and Setup removes what you leave out without the internet. It uses the real apt and dpkg, with empty packages for what the apps need.

`tools/market-test.sh` uses Market off-screen with the keyboard and reads it as a screen reader does: the app of the week, **Install** on the cards, one **Update all** button. Installing is only noted, never done (half a minute). `tools/market-start.sh` measures how long Market takes to show its window and its apps, off-screen, without and with the kept list (half a minute; `… <commit>`: also that commit, to compare).

`tools/market-queue-test.sh` tests the queue of Market with pretend commands, off-screen (half a minute, also `ON=docker`): several jobs, one that fails, taking one out, closing and opening Market, another program that is busy with apt, the notification, an update of Lychee itself and restarting meanwhile. Pictures, light and dark, are in `shots/market-queue/`. `tools/market-queue-test.sh apt` does it with the real apt and sudo in a container on the Mac.

`tools/twins-test.py` tests which apps of apt and Flathub count as the same one (on this Mac, at once). `tools/flathub-test.sh` tests the apps from Flathub with the real Flatpak and a small signed Flathub of its own, in a container on the Mac (20 seconds): installing, updating, removing, a full disk, no internet, an app that is not for arm64, a wrong signature and a wrong key. `… real` does it with the real Flathub and one small app (some 700 MB to download). `… window` (`ON=docker`) uses the window of Market with a pretend Flathub, light and dark; pictures in `shots/flathub/`. `ON=docker tools/app-icons-test.sh flathub` checks that the first app shows in the menu at once, with its icon.

`tools/market-guard-test.sh` proves that no test of Market can change the computer it runs on: where the real `sudo`, `apt` or `flatpak` is found first, each one stops before it starts anything (in a container on the Mac, seconds). A new test of Market starts with `guard.only_pretend()` or `guard.only_container()` too; it finds the ones that do not.

`tools/market-file-test.sh` tests installing a package file (`.deb`) with the real apt and sudo, in a container on the Mac: what Market says about good, wrong and harmful packages, that it never goes without a password, and that a file that changed is refused (seconds). `tools/market-file-test.sh page` uses the page *From a file* off-screen on the Pi with a pretend sudo, so nothing is installed (half a minute).

The top bar shows the updates icon when `apt` has updates; Market's **Check again** fetches the lists of software at once.

## An image for an SD card

`tools/build-image.sh` builds an image with Raspberry Pi OS Lite and Lychee Desktop. It runs on a 64-bit Pi, as root, with a built package:

```bash
tools/package.sh                  # on the Mac: build the packages on the Pi, into build/
# then on the Pi, with both packages (side by side) and this repository there:
sudo tools/build-image.sh lychee-desktop_<version>_all.deb ~/images        # .img.zst
sudo tools/build-image.sh --xz lychee-desktop_<version>_all.deb ~/images   # .img.xz, smaller but much slower
```

Write it to the SD card with Raspberry Pi Imager ("Use custom"). Imager then offers no settings for a user or Wi-Fi (see [Image](technical-design.md#54-image)), so the Pi starts **Setup**: language, keyboard and time zone, Wi-Fi, theme, and your name and password; then it logs you in. Use `tools/boot.sh sd` and `tools/boot.sh ssd` to switch between the card and the SSD.

### Setup without writing a card

Setup can be tried in a window, without changing anything: the root helper only says what it would do (`--dry-run`), and the Wi-Fi list shows made-up networks.

```bash
python3 ~/lychee/apps/setup/setup.py --demo             # from the first step
python3 ~/lychee/apps/setup/setup.py --demo --step 2    # from the Wi-Fi step (0-4)
```

The helper on its own: `lychee-setup needed` says whether a Pi still needs Setup (exit code 0); `lychee-setup --dry-run user anna "Anna" Kiwi` shows what it would do (`… Kiwi 1.5 high`: with the largest letters and high contrast). It refuses everything else on a Pi where someone can log in.

## Screenshots for the documentation

The pictures in `docs/screenshots` are taken by one script, off-screen, with its own copy of the code, HOME and D-Bus session, so your desktop on the Pi is not touched. It uses pretend devices, networks, printers and people, and shows the user "pi".

```bash
tools/docs-shots.sh                          # all pictures
tools/docs-shots.sh desktop settings-users   # only these
```

The pictures in the help of the apps (`apps/<app>/help/images`) come from the same script: it takes the window alone, in English and in Dutch.

```bash
tools/docs-shots.sh help-pictures                # all of them
tools/docs-shots.sh help-market-updates          # one
```

The pictures of Market are taken in the container on the Mac, never on a Pi in use (a test of Market once removed an app there); the container has the software catalogue with its icons:

```bash
tools/docker.sh start
ON=docker tools/docs-shots.sh market market-updates market-file market-sources market-queue market-flathub help-market-recommended help-market-updates
```

A new picture is a new name in the script. Before a picture goes into the repository, look at it for anything private: names of Wi-Fi networks or servers in your network, IP addresses and your user name. The script already replaces the Wi-Fi name in the quick panel and hides media servers in Music.

To open a part of the shell by hand, use its IPC:

```bash
qs -p "$(cat ~/.cache/lychee/dir)/shell" ipc call compass open
qs -p "$(cat ~/.cache/lychee/dir)/shell" ipc call shelf type "term"
qs -p "$(cat ~/.cache/lychee/dir)/shell" ipc call calendar toggle
qs -p "$(cat ~/.cache/lychee/dir)/shell" ipc call quickpanel open
qs -p "$(cat ~/.cache/lychee/dir)/shell" ipc call theme set Kiwi
```

The login screen can be tried in a window (`apps/greeter/greeter.py --demo`, the password is `demo`).

## More screens by hand

With a real monitor or projector on the second HDMI port: plug it in while the desktop runs (it comes to the right, with text of a fitting size), arrange the two in Settings → Screens, unplug it (its windows come over) and plug it in again (the arrangement is back). Press **Super+P** a few times, lock the screen with both connected, and restart with both.

## Switch person by hand

`tools/switch-test.sh` tests it with the real login system, but in a machine without a graphics chip, HDMI sound, Bluetooth or USB. So once on the Pi itself, at its screen, with the package installed (not only `~/lychee`: the VNC part is a service) and the Pi restarted after that. Save your work first.

1. Settings → People and login: add a second person, a standard user. Lock the screen (**Super+L**): the button **Switch person** is at the bottom right. Without a second person it is not there.
2. Open a text with something you did not save, let Music play, and choose **Switch person** on the lock screen. The login screen comes, with *Logged in* behind your name and the other person chosen, and the music plays on (try HDMI, a USB, Bluetooth and AirPlay speaker). Log in as yourself: it never stopped. Then choose **Switch person** again.
3. Log in as the other person: now your music pauses. Play music there: it must come out of the same speaker (try HDMI, a USB or Bluetooth speaker). Put in a USB stick: it opens on this desktop only.
4. Press **Ctrl+Alt+F7**, **F8**, **F1** and so on: your desktop may only show its lock screen, never your windows. The same keys bring you back.
5. Choose Turn off… in the quick panel: it says that you are still logged in. Do not go on. Do the same on the login screen, and press the power button of the Pi once there.
6. Lock, **Switch person**, and log in as yourself: your text and windows are there without a second password, and the sound works.
7. A wrong password on the login screen: nothing opens.
8. Wait until the screen turns off while the other person is logged in; move the mouse: it comes back, locked for whoever was there.
9. VNC (on a Pi without a monitor all of this goes over VNC: after each login, connect again as that person): connect as yourself while your desktop is on the screen, then switch to the other person. You may see the login screen, which says that the connection ends and which user name comes next, and are disconnected when the other person is in. Try the same with Raspberry Pi Connect (screen sharing).
10. Log out as the other person: the login screen comes, and you can go back to your desktop.
11. With automatic login on (Settings → People and login): restart, then repeat steps 2, 3 and 6.
12. With two desktops open, `free -m` in the Terminal says how much memory is left (*available*).
