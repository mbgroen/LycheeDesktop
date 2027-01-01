# Getting started with the Lychee Desktop image

This guide takes you from a new SD card or SSD to the Lychee desktop. On the first start, the Pi shows **Setup**: a few questions about your language, keyboard, Wi-Fi, theme and account. There are three ways to reach Setup:

| You have… | How you reach Setup | Read |
|---|---|---|
| a screen and a keyboard on the Pi | on the screen | steps 1, 3, 5 |
| no screen, but a network cable or the Wi-Fi file | VNC over your own network | steps 1, 2, 3, 4A, 5 |
| no screen and no cable | VNC over the Pi's own Wi-Fi network, `Lychee-Setup` | steps 1, 3, 4B, 5 |

You need:

- a Raspberry Pi 4, 400, 5, 500, CM4 or CM5;
- an SD card or SSD of 16 GB or more;
- without a screen: a computer, tablet or phone with a VNC app (step 4).

## 1. Write the image

There are two ways. With **our list in Raspberry Pi Imager** you fill in your account and Wi-Fi while writing the card, and Imager downloads the image itself. With **Use custom** you download the image yourself and Setup asks on the Pi.

### With our list: settings from Imager

This needs Raspberry Pi Imager **2.0 or newer** (older versions seem to accept the settings, but the Pi ignores them) and Lychee Desktop 1.20.0 or newer.

1. Open [Raspberry Pi Imager](https://www.raspberrypi.com/software/) and choose **App Options** → **Content Repository** → **Edit** → **Use custom URL**. Fill in `https://mbgroen.github.io/LycheeDesktop/imager.json` and choose **Apply & Restart**. Imager remembers it. (Choose the Raspberry Pi list there again to get the other systems back.)
2. Choose your Pi (4 or 5), then **Lychee Desktop** with the version you want, then your card. There is the latest full release and, when there is a newer one, a *(beta)* to try what is coming. Older versions are only with *Use custom*. On the Pi, Market → Updates says which version it runs.
3. In Imager's settings:
   - **User:** choose a user name **and a password**. You need the password to log in on the screen and over VNC; with only an SSH key you cannot log in there. Imager does not ask for your full name; add it afterwards in Settings → People.
   - **Wi-Fi:** your network and country.
   - **Time zone, keyboard and computer name** as you like. Choosing a capital city also fills in the keyboard of that country. For another one, open the list *Keyboard layout* and type its code, such as `us`: the list is longer than what you see.
   - **SSH:** SSH and VNC are on in the Lychee image whether you choose this or not. You can turn them off later in Settings → Access from outside.
4. Write the card, put it in the Pi and start it (step 3 below). Setup does not appear: the login screen does, with your account. Over the network, connect VNC to the computer name you chose (`<name>.local`).

Imager does not ask for a language: the Pi starts in English. Choose yours in **Settings → Language and time**, and a theme in **Settings → Appearance**. Without a user in Imager's settings, Setup starts as described below.

### With Use custom

1. Download the image (`lychee-desktop-….img.zst`) from the newest [release](https://github.com/mbgroen/LycheeDesktop/releases).
2. Open [Raspberry Pi Imager](https://www.raspberrypi.com/software/):
   - **Device:** choose your Pi.
   - **Operating system:** scroll down and choose **Use custom**, then pick the file you downloaded.
   - **Storage:** choose your card.
3. Imager offers no settings for an image you chose yourself: Setup asks for all of that on the first start.
4. Write the card. Don't put it in the Pi yet if you want to use the Wi-Fi file (step 2).

## 2. The Wi-Fi file (optional)

A new card knows no Wi-Fi network. When the Pi has no screen and no cable, the easiest way in is to put your Wi-Fi details on the card itself, in a small text file called `lychee-wifi.txt`. The Pi reads it on its first start and joins your network. You then reach Setup over your own network (step 4A).

Without this file, the Pi opens a Wi-Fi network of its own instead (step 4B). Both work; the file just saves you switching networks halfway.

### Where the file goes

The card has two parts. Your computer can only open the small one, called **bootfs**. That is where the file goes, right at the top, not in a folder. Lychee already put an example there for you: **`lychee-wifi-example.txt`**. It looks like this:

```text
Lychee Desktop: Wi-Fi for the first start

To let a new Pi join your Wi-Fi by itself, copy this file to
lychee-wifi.txt (in this same place) and fill in your network:

country = GB
name = My network
password = my password
...
```

### Step by step

1. After Imager has written the card, take it out and put it back in your computer. A drive called **bootfs** appears (in Finder on a Mac, in File Explorer on Windows). If your computer offers to *format* a drive, say **no**: that is the other part of the card, which only the Pi can read.
2. Open **bootfs** and find `lychee-wifi-example.txt`.
3. Make a copy of it in the same place and name the copy **`lychee-wifi.txt`**.
   - **Windows:** right-click the file → Copy, right-click empty space → Paste, then right-click the copy → Rename. Windows often hides `.txt`; if it does, type only `lychee-wifi`, or you end up with `lychee-wifi.txt.txt`. To be sure, turn on View → Show → File name extensions.
   - **Mac:** select the file and choose File → Duplicate, then click the name of the copy to rename it.
4. Open `lychee-wifi.txt` in a plain text editor: **Notepad** on Windows, **TextEdit** on a Mac. Not Word or Pages.
5. Change the three lines with your own details:

   ```text
   country = NL
   name = My network
   password = my password
   ```

   Change the example lines themselves: don't add your lines below them. The Pi uses the first `country`, `name` and `password` line it finds. The other text in the file may stay; the Pi ignores it.
6. Save the file (TextEdit: if it asks, keep it as plain text, `.txt`).
7. Eject the card properly (Mac: the eject button next to bootfs; Windows: *Safely remove*), put it in the Pi and go on with step 3.

### The three lines

| Line | What to fill in |
|---|---|
| `country` | The two letters of the country the Pi is in, for example `NL`, `BE`, `DE`, `GB`, `US`. The Wi-Fi chip may only use the channels that are allowed there. Without it, the Pi may not see your network. |
| `name` | The name of your Wi-Fi network, exactly as your phone shows it, with the same capitals and spaces. At most 32 characters. |
| `password` | The Wi-Fi password, with the same capitals. Leave it empty (`password =`) for a network without a password. |

Good to know:

- Spaces around `=` don't matter, and a colon works too (`name: My network`). Quotes around a value are allowed and left out (`name = "My network"`).
- `ssid` works as another word for `name`.
- The Pi joins networks with a normal home password (WPA2 or WPA3 Personal). Networks where you log in with a user name as well (at work or school, eduroam) and hidden networks are not supported by the file: use a cable or the Pi's own network instead.
- Once the Pi has read the file, it **removes it**, also when joining did not work, because it holds your password. The network stays saved on the Pi.
- The file is only read on a Pi that still needs Setup. After Setup, change Wi-Fi in the quick panel at the top right, or in Settings → Wi-Fi and network.
- Did joining not work (a typo, the network out of reach)? Then the Pi opens its own network after a minute (step 4B), and you choose your network in Setup.

## 3. Start the Pi

Put the card in the Pi and plug it in. The first start takes a minute or two longer than usual: the Pi makes the card as big as it is, and may restart once by itself.

- **With a screen:** Setup appears on the screen. Go on with step 5.
- **Without a screen:** wait about two minutes, then go on with step 4.

## 4. Reach Setup over VNC

VNC shows the Pi's screen in a window on another device, and lets you use it with your own mouse and keyboard.

**Install a VNC app first**, while you still have internet:

- **Computer (Windows, Mac, Linux):** [RealVNC Viewer](https://www.realvnc.com/en/connect/download/viewer/) (free, no account needed) or TigerVNC.
- **Tablet or phone:** RealVNC Viewer from the App Store or Google Play.

Until Setup is done, VNC on the Pi has **no password**: there is nobody to log in as yet. Your VNC app may warn that the connection is not encrypted. That is expected during Setup: choose **Continue**.

### 4A. Over your own network (cable or Wi-Fi file)

1. Make sure your computer, tablet or phone is on the same network as the Pi (your home Wi-Fi).
2. Open the VNC app and type **`raspberrypi.local`** in the address bar at the top, then press Enter.
3. Accept the warning about encryption (see above). Setup appears in the window.

If the VNC app can't find `raspberrypi.local`: some networks and older Windows versions don't know such names. Open your router's web page, look for a device called *raspberrypi* in the list of connected devices and use its address instead, for example `192.168.1.23`.

### 4B. Over the Pi's own network, `Lychee-Setup`

When the Pi has no network a minute after it starts, it opens a Wi-Fi network of its own.

1. On your computer, tablet or phone, open the list of Wi-Fi networks. Wait until **`Lychee-Setup`** appears (about a minute after the Pi has started; refresh the list if needed).
2. Join it. The password is **`lychee-setup`** (all small letters, with a hyphen).
3. Your device may say that this network has **no internet**. That is right: the network only leads to the Pi.
   - **Android** may ask whether to stay connected: choose **Yes** / *Keep Wi-Fi connection*.
   - **Mac, Windows, iPhone** may switch back to your own network by themselves. If the connection keeps dropping, turn off *Auto-join* / *Connect automatically* for your own network for a few minutes.
4. Open the VNC app and connect to **`10.42.0.1`**. Accept the warning about encryption. Setup appears in the window.
5. In Setup, you choose your own Wi-Fi network in step 3 of Setup. **Read the next part first**, because the connection drops at that moment.

**What happens when you choose your network in Setup:** the Pi's Wi-Fi chip can do one thing at a time, so it closes `Lychee-Setup` to join your network. Your VNC window loses the connection. That is expected:

1. Wait a few seconds.
2. Put your computer, tablet or phone back on **your own Wi-Fi network** (turn *Auto-join* back on if you turned it off).
3. In the VNC app, connect to **`raspberrypi.local`** (see 4A). Setup is still where you left it.

If the Pi could not join your network (a wrong password, for example), `Lychee-Setup` comes back after a minute: join it again, connect to `10.42.0.1` and choose your network once more.

`Lychee-Setup` is only there until Setup is done. Its password is the same on every Pi, so finish Setup soon after you start: until then, anyone nearby could join it too.

## 5. Setup

Are the letters too small? **Readability**, at the bottom left, makes them larger and the contrast higher. The choice goes along to your account.

Setup has six steps:

1. **Language:** the language of the whole Pi.
2. **Keyboard and time zone.**
3. **Wi-Fi and network:** the name of this Pi, your country and your network. The name is filled in with the one your router has for the Pi; change it when you have more than one. Setup shows how other computers find it, such as `pi-kitchen.local`, or with the domain of your own network. If you came in through `Lychee-Setup`, a pink note says so: see 4B for what happens next. With a cable, you can skip this step.
4. **Theme:** Lychee, Blueberry, Kiwi, Orange or Plum.
   Without a screen, Setup also asks how big your VNC window is. Choose the size that fits; it changes at once.
5. **Your apps:** every app is on. Turn off the ones you do not want; Setup then removes them, which needs no internet connection. **Do you want one back later?** Install it again with Market; for that your Pi does need an internet connection. Our own apps are there under **From Lychee**.
6. **You:** your name, user name and password. Remember the password: you need it to log in, over VNC too.

When you click **Start**, the Pi removes the apps you turned off, makes your account and logs you in.

**Over VNC, the connection closes once at this point.** Connect again to `raspberrypi.local`, or to the new name when you changed it (`pi-kitchen.local`; a name with the domain of your network works after a restart). The old name stops working at that moment. VNC now asks for a user name and password: use the **user name and password you just chose** in Setup. From now on, VNC always asks for them.

## 6. After Setup

- **Updates:** Open **Market → Updates** (or click the updates icon in the top bar) and choose **Update all**, or update only your applications or only the system with the button above that list. Together they cover Raspberry Pi OS, your apps, Lychee Desktop and the Pi's bootloader. Turn on **Install updates automatically** to have them installed every day; the bootloader still waits for **Update all**. When the page asks for it, restart the Pi. You can also run `sudo apt update && sudo apt full-upgrade` in the Terminal.
- **Text and screen size:** change them in Settings → Appearance and Settings → Screens (over VNC, Screens also sets the size of the VNC window).
- **Wi-Fi:** in the quick panel, the pill at the top right; known and hidden networks are in Settings → Wi-Fi and network.
- **More people:** add them in Settings → People and login. To let someone else in while your programs stay open, lock the screen (**Super+L**) and choose **Switch person**.
- **Backup:** plug in a USB drive and choose it in the app Backup, under **My files**, to copy your files to it. Eject the drive before you take it out.
- **From an SD card to an SSD:** connect the SSD and choose it in the app Backup, under **The whole Pi**. Everything on the SSD is erased, so it asks for your password. When the copy is ready, choose the SSD under **Try first** in Settings → Startup and speed and restart. The SD card stays as it was. The page Startup and speed says what the Pi started from.
- **A Pi that forgets everything at restart:** set the Pi up the way you want it, install the updates, and turn on **Forget changes at restart** in Settings → Startup and speed. From the next restart nothing that is saved on the Pi stays, also not in your home folder; use a USB drive for what you want to keep. To install updates or change something for good: turn it off on the same page, restart, make the change, and turn it on again.
- **config.txt:** Settings → Startup and speed has speed profiles and extra hardware. If the Pi no longer starts after a change there, put its SD card or SSD in another computer, open `config.txt` and remove the lines between the two `Lychee Desktop` marks; `config.txt.before-lychee` is the file as it was before the first change.
- **Remote access:** VNC and SSH stay on. You can turn them off in Settings → Access from outside. There you can also share folders with a Mac or PC.
- **Firewall:** off at first. Settings → Access from outside turns it on; what you turned on in Remote access stays reachable.
- **VPN:** download the WireGuard file (`.conf`) or OpenVPN file (`.ovpn`) from your provider and choose it in Settings → VPN. A shield in the top bar shows that it is connected.
- **Mail and calendar:** add your account once in Settings → Online accounts, and Mail and Calendar use it. For iCloud you need an app-specific password from account.apple.com, for Nextcloud an app password from its settings. Mail from Microsoft (Outlook, Hotmail) does not work in Mail; read it in the browser. In Mail, what you have not read is bold with a coloured line in front; its settings are behind the button with the three lines → Preferences.
- **The Pi's own network:** `Lychee-Setup` was only there for Setup. It does not come back.

## If something doesn't work

- **No `Lychee-Setup` network after two minutes:** the Pi may have found a network by itself, through a cable or the Wi-Fi file. Try `raspberrypi.local` on your own network. Also check that your device can see 2.4 GHz networks: `Lychee-Setup` uses channel 6.
- **The Wi-Fi file didn't work:** check the file name (`lychee-wifi.txt`, not `lychee-wifi.txt.txt`), that it is at the top of bootfs, and the network name and password, including capitals. The file is gone after the first start, so make it again if you write the card again. Meanwhile the Pi opens `Lychee-Setup` after a minute, so you can still choose your network in Setup.
- **VNC can't find `raspberrypi.local`:** use the Pi's address from your router instead.
- **VNC no longer connects after Setup, or says that this is another Pi:** with a new name, use that one: `raspberrypi.local` no longer works. Had the Pi that name before, for example before you installed it again? Then your VNC app still remembers the old Pi: remove it from the app's list and connect again. To find out whether it is the name, connect to the Pi's address (Settings → Network) instead.
- **Anything else:** please [open an issue](https://github.com/mbgroen/LycheeDesktop/issues) and describe what you saw.
