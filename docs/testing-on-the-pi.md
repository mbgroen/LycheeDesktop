# Testing on the Pi

You can test Lychee Desktop on a Pi with Raspberry Pi OS in two ways:

- as a **desktop of its own** on the whole screen, chosen when you log in;
- as a **test window** inside the normal desktop: a second labwc with Lychee Shell in it. Handy for a quick look.

The normal Raspberry Pi desktop always stays next to it.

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

## Lychee Desktop as a desktop of its own

```bash
tools/login-session.sh install    # build and install the package, and copy the files you work on
tools/login-session.sh lycheeos   # start in Lychee Desktop from now on
tools/login-session.sh pi         # start in the normal Raspberry Pi desktop again
tools/login-session.sh status     # which desktop is chosen
```

The choice works from the next start, also when the Pi logs in automatically.

On the Pi itself you switch with a button. All apps close, the login system restarts and you are straight in the other desktop (with automatic login, without a password):

- **In Lychee Desktop:** quick panel at the top right → **Pi desktop**. Or type "switch" in Compass.
- **In the Raspberry Pi desktop:** menu → Preferences → **Switch to Lychee Desktop**.
- **In a terminal:** `lychee-switch lycheeos` or `lychee-switch pi`.

Why the login system restarts: the Raspberry Pi OS login screen (pi-greeter) always starts lightdm's default desktop (`user-session`) and ignores the choice per user, and lightdm only reads that setting when it starts. What the switch did is in `~/.cache/lychee/switch.log` on the Pi.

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

## Compass

Compass opens with a click on the search field in the shelf or on the Lychee logo, or with **Super+Space** or **Alt+Space**. Pressing and releasing only the Super key (Windows or Command key) also works, but in the test window only if the normal desktop does not use that key itself. Over VNC from a Mac it depends on the VNC app whether the Command key gets through.

Type to search, choose with the arrow keys and open with Enter. Compass works out a sum like `12*7`; Enter copies the result.

## Quick panel and notifications

Click the pill at the top right with temperature, Wi-Fi, sound and the bell. There you find Wi-Fi (with the list of networks behind the arrow), Do not disturb, the volume, how the Pi is doing and your notifications.

The test window has a D-Bus of its own, so notifications from apps in the test window reach Lychee Shell and not the normal desktop. Sending a test notification on the Pi:

```bash
DBUS_SESSION_BUS_ADDRESS=$(cat ~/.cache/lychee/dbus) notify-send "Hello" "A test notification"
```

Careful: turning Wi-Fi off or choosing another network in the test window really changes the Pi's connection. If you work over SSH or VNC over Wi-Fi, you lose the connection.

## Another language

Lychee follows the language of Raspberry Pi OS (Control Centre → Localisation, then log in again). To look at another language without changing the Pi, start Pi Lab with that language from a terminal on the Pi:

```bash
LANG=nl_NL.UTF-8 python3 ~/lychee/apps/pilab/pilab.py
```

`tools/i18n-check.py` (on the Mac) lists texts without a translation.

## What is where on the Pi

| What | Where |
|---|---|
| The installed package | `/usr/share/lychee`, commands in `/usr/bin` (`lychee-session`, `lychee-switch`), root helpers in `/usr/libexec/lychee` |
| The files you work on | `~/lychee` (remove it to use the package again) |
| Settings | `~/.config/lychee` (`theme`, `colors`, `gtk-theme-pi`) |
| Session state and logs | `~/.cache/lychee` (`display`, `dbus`, `dir`, `shell.log`, `switch.log`) |

## Pi health

The top bar and the quick panel show whether the Pi gets enough power and does not get too hot. When something goes wrong, a warning triangle appears in the top bar with a notification and advice. The quick panel also shows the clock speed, the fan and (on the Pi 5) the power use and the supply voltage.

Faking a problem without a bad power supply:

```bash
qs -p "$(cat ~/.cache/lychee/dir)/shell" ipc call health simulate 0x50005   # too little power, now
qs -p "$(cat ~/.cache/lychee/dir)/shell" ipc call health simulate 0x10000   # too little power earlier
qs -p "$(cat ~/.cache/lychee/dir)/shell" ipc call health real               # back to the real values
```

## Remote access

In the quick panel, the **Remote access** tile opens a short list of switches for SSH, VNC and Raspberry Pi Connect. Below them are the Pi's name, its IP address and your user name (click to copy), with a QR code to connect from your phone or tablet.

- SSH and VNC are turned on and off with `raspi-config`, through the helper `lychee-access` (sudo without a password, only for these four choices).
- Turning one off asks first: whoever is connected over SSH or VNC at that moment is disconnected. **Careful:** do not turn VNC off while you test over VNC.
- Raspberry Pi Connect is turned on with `rpi-connect on`. If you are not signed in yet, "Sign in in the browser…" opens the sign-in page.
- The QR code is made with `qrencode`.
