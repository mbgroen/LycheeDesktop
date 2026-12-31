# Backlog

What is still to do and what is done. "§" means a section of the [technical design](technical-design.md); how a change is made is in the [workflow](workflow.md).

**How we work:** the owner does not program; Claude writes the code and the owner tests and decides. Small steps, each with a pull request and a test on the Pi.

- **One item per session and per branch, built one after another:** there is one test Pi (`tools/to-pi.sh` overwrites `~/lychee`), and almost every item touches `packaging/VERSION`, the end of the `i18n/nl.json` files and `apps/settings/qml/Main.qml`. Start a session with "build backlog item N"; it needs only the item and the sections it names.
- **The model column is a hint:** Sonnet for ordinary pages, Opus for root helpers, security and anything that writes to disks.
- **An item keeps its number.** A new one gets the next free number. When it is merged, move it to [Done](#done) with its version.

## To do

| # | Item | What | Where | Model | State |
|---|---|---|---|---|---|
<<<<<<< HEAD
| 20 | **AI assistant** | An assistant that can also carry out tasks: read and change files, run commands, use tools (MCP). A window in the Lychee look and a version in the terminal, on one engine: [goose](https://github.com/aaif-goose/goose) (Apache-2.0). The user brings a key of Anthropic or OpenAI; extensions work in both. Optional, never a dependency, and it asks before it changes or runs something. In seven parts: [the plan](#the-ai-assistant). Its name is **Pit Crew**, with *AI agent* as the subtitle, translated in every language (chosen by the owner on 31 December 2026); outside Lychee: *Lychee Pit Crew*. Inside, the code says `assistant` | `apps/assistant` (new), Market, Dock and Compass | Opus (it runs commands and holds keys) | parts 1 to 3 are done (3.25.0), part 4 is next |
=======
| 67 | **Photos** | An app that is first of all a photo library: all photos of the user together in one place, to look through and find again. The photos taken with Camera Studio are in it too. Photos can also be edited, to a certain extent. Still to decide with the owner before building: what the library can do (such as albums, favourites and searching), which edits there are, and whether videos belong in it. To look into: Camera Studio now saves photos in the folder Pictures, where screenshots of Compass go too; and staying fluid with thousands of photos on a Pi | `apps/photos` (new), Camera Studio, Market, Dock and Compass | Opus | planned, first in line |
| 20 | **AI assistant** | An assistant that can also carry out tasks: read and change files, run commands, use tools (MCP). A window in the Lychee look and a version in the terminal, on one engine: [goose](https://github.com/aaif-goose/goose) (Apache-2.0). The user brings a key of Anthropic or OpenAI; extensions work in both. Optional, never a dependency, and it asks before it changes or runs something. In seven parts: [the plan](#the-ai-assistant). Its name is **Pit Crew**, with *AI agent* as the subtitle, translated in every language (chosen by the owner on 31 December 2026); outside Lychee: *Lychee Pit Crew*. Inside, the code says `assistant` | `apps/assistant` (new), Market, Dock and Compass | Opus (it runs commands and holds keys) | part 1 is done (3.20.0), part 2 is next |
>>>>>>> origin/develop
| 24 | **More languages** | Lychee in every Raspberry Pi OS language, following the system language. Done for the shell, all apps and their help: English, Czech, Danish, Dutch, Finnish, French, German, Italian, Norwegian Bokmål, Polish, Portuguese (Portugal, Brazil), Spanish and Swedish (1.19.0), then Greek, Hungarian, Russian, Slovak, Turkish and Ukrainian; still to do: the other Raspberry Pi OS languages (Catalan, Romanian, Chinese, Japanese, Korean, later right-to-left), and a check by native speakers | the `i18n` folders (§3.7) | Sonnet | in progress |
| 28 | **AirPlay 2** | Playing on Macs, Apple TVs and HomePods. These only accept AirPlay 2 with a one-time pairing (they answer 403 to the AirPlay 1 that PipeWire's `module-raop-sink` speaks, whatever "Allow AirPlay for" says). To look into: [OwnTone](https://owntone.github.io/owntone-server/), which pairs with them, as the way the Pi's sound reaches them; its packaging for trixie; and showing them in Music and the quick panel again. For now Music and the quick panel hide them (§3.3, [AirPlay speakers](airplay.md)) | Music, the quick panel (§3.3) | Opus (research first) | planned |
| 66 | **A model on the AI HAT+ 2** | Let the assistant (item 20) use a small language model on the Pi itself, without internet or costs. The [AI HAT+ 2](https://www.raspberrypi.com/products/ai-hat-plus-2/) (Hailo-10H, 8 GB of its own memory, Pi 5) runs models of about 1 to 3 billion parameters through `hailo-ollama`; the earlier AI HAT+ is mainly for camera pictures. Expect simple chat, not tasks: users report that tools work only with some models and that the models can read little text at once, while goose already sent about 18 KB with a first question. It speeds nothing up for Claude or OpenAI. `hailo-h10-all` is in the apt sources of Raspberry Pi OS; whether `hailo-ollama` is too is to be found out. The owner wants it supported but has no board: the choice shows only when the Pi has one (`computer.has`), and it stays "not tested on real hardware" until there is one | `apps/assistant`, `apps/common/hardware.py` | Opus | later, after item 20 |

## The AI assistant

Item 20. Researched on 31 December 2026; the owner chose goose with a window and a terminal version of our own.

**Why goose.** An app of our own can drive it over the open [Agent Client Protocol](https://agentclientprotocol.com/) (ACP): `goose acp`, lines of JSON over stdin and stdout, the way its own desktop app does. Measured twice on the Pi 5 (16 KB memory pages) with a pretend model:

| | goose 1.64.0 | OpenCode 2.7.0 |
|---|---|---|
| Ready for the first question | under 0.5 s | 2 to 3.5 s |
| Memory | 153 to 225 MB | 372 to 559 MB |
| Processor at rest, just after a chat | 0% | about 8% |
| On disk | 200 MB | 268 MB |

An extension that was added over ACP worked at once in goose's own terminal command, because both read the same settings. Not tested yet: a real key, a Pi 4, the keyring, a real `.mcpb` file.

**How it fits together.** `apps/assistant/engine.py` starts goose and speaks ACP. The window (QML) and the terminal version ([Textual](https://textual.textualize.io/), 2.1.2 in Debian) both use it, so models, extensions and conversations are the same in both.

**Rules for every part**

- *It asks first.* goose does everything without asking by default (`auto`); Lychee always sets `approve`. Allowing everything is never the default.
- *It is shut in.* Being asked is not a fence. goose and its extensions run in `bubblewrap`, with only the folder that the user chose to write in. `sudo` does not work in there, which matters because several Lychee helpers need no password (`session/*.sudoers`). The session bus stays outside too, since through it a program could start others outside the fence.
- *Keys stay out of reach.* They are in the keyring, never in a file, a log or on a command line. Without a keyring goose writes them readable in `secrets.yaml`; Lychee does not allow that. The aim is that the key does not enter the fence at all, but is added to the request outside it.
- *Only allowed ways to sign in.* Anthropic: an API key; a Claude subscription is [not allowed](https://code.claude.com/docs/en/legal-and-compliance) in an app of others. OpenAI: an API key, and [ChatGPT Plus or Pro](https://developers.openai.com/siwc/llms-full.txt) for open source apps.
- *A fixed version.* goose comes out almost every week and calls part of what we use "unstable". Lychee installs one version, checked by its SHA-256, and moves on after our tests. goose's own updates and its reports to the makers are off.
- *Each part is complete*: all languages, help, pictures and a test script in `tools/`, with a pretend model, so tests cost nothing. Until part 7 the app is not in Market.

| Part | What | Done when | Model | State |
|---|---|---|---|---|
| 1 | **Engine and fence**: `engine.py`, the fence, keys in the keyring, installing the fixed version of goose. No window yet | On the Pi a question gets an answer; tests show that the assistant cannot use `sudo`, cannot write outside its folder and cannot read the key | Opus | 3.20.0 |
| 2 | **The window**: conversations, the answer while it comes in, asking permission (allow, always allow, refuse), stop, choosing a folder; a key of OpenRouter (free), Anthropic or OpenAI and a model | The owner has a real conversation, and it stays fluid on the Pi 5 | Opus | 3.24.0; the real conversation is still to be had |
| 3 | **Extensions**: add an ordinary MCP by command or web address, test it, switch it on and off, remove it; which folders and network it may use | An MCP added in the window works | Opus | 3.25.0 |
| 4 | **MCPB files**: open a `.mcpb`, see who made it and what it can do, fill in its settings (a form made from its `manifest.json`, secrets to the keyring), install. Says so when a file is only for a Mac. Node comes from Debian (20.19) when one needs it; `uv` files are looked into | At least three of the owner's own files work, such as Zonneplan, UniFi and OpenMediaVault | Opus | planned |
| 5 | **The terminal version**: the command `pitcrew`, the same conversations, models and extensions, permission with one key; also over SSH, where the keyring may be locked | A conversation started in the window goes on in the terminal, and the other way round | Opus | planned |
| 6 | **More models and costs**: signing in with ChatGPT, Ollama on another computer, what a conversation used | Each tried by the owner | Sonnet | planned |
| 7 | **For everyone**: in Market, Dock and Compass; removing it cleanly; tried on a Pi 4 | Installs on a clean image, and a Pi 4 is usable, if a little slower; then 4.0.0 | Sonnet | planned |

**The version.** When part 7 is done, Lychee Desktop 4.0.0 comes out: a new major release (decided by the owner on 31 December 2026). Until then each part raises the second number as usual. Item 66 (the AI HAT+ 2) does not hold it up.

**Found out in part 1** (how it works: [technical design §3.3](technical-design.md#33-our-own-apps))

- *How goose reaches the Pi:* a package of its own, `lychee-goose` (38 MB, 196 MB installed), in our repository. It is built only when `packaging/goose.json` changes, and one version stays.
- *The key stays outside the fence,* for Anthropic and OpenAI: goose gets a pretend key, and the gate puts the real one in. The pretend model searched the environment, files and memory of everything inside the fence and did not find it.
- *Extensions that need the network can have it* while the assistant has none: the extension runs outside goose's fence, and only its lines of JSON come in, over a socket. Tried with a pretend extension on the network of the Pi; part 3 builds it, with a fence for the extension too.
- *Still untested:* a real key (all three providers do answer, and refuse a wrong key), and a keyring that is locked, as after logging in automatically.

**Found out in part 2**

- *Something must work without paying* (the owner, 31 December 2026). That is OpenRouter: an account is enough, about 50 questions a day and 20 a minute. The gate lets only models through whose name ends in `:free`, so it cannot cost money. Which models are free changes often; `FREE` in `assistant.py` says which one to begin with. Google Gemini also has a free tier, but its terms do not allow that for users in Europe. Groq is free too, but allows only about 8000 tokens a minute, which is little for an assistant.
- *A long answer stays fluid* on the Pi 5: 12% of one core, and the window never waited longer than 56 ms, with other tests running at the same time.
- *goose keeps the provider and model with a conversation,* so after opening one the window sets the chosen ones again.

**Found out in part 3**

- *`bubblewrap` alone can only give all of the network or none.* With all of it an extension would reach every service of the Pi on 127.0.0.1. `pasta` (package `passt`, 0.5 MB, Debian) gives it a network of its own; tested in a container, still to be tried on a Pi.
- *`lychee-goose` does not depend on `passt`,* since a new version of that package would add 38 MB to the repository for good; `lychee-desktop` recommends it. An ordinary upgrade does not install a new recommendation, so the window says when it is missing. Add it to `packaging/goose.sh` with the next goose.
- *Most extensions start with `npx` or `uvx`,* which a Pi does not have. `npx` comes with the package `npm`; `uv` is not in Debian. Part 4 looks at both.
- *Signing in on a website (OAuth)* is what many large websites want for their MCP. That is not in this part: only a key works.

## Done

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
| 18 | **Settings within reach** | A button in the bottom row of the quick panel (and in Compass until 3.2.3, where Settings is also one of the apps) | 0.16.0 |
| 19 | **Own themes** | Changing, saving, sharing and importing themes ([themes.md](themes.md)) | 0.17.0 |
| 21 | **Setup on a fresh card** | The release candidate on a freshly written card: Wi-Fi from the file on the boot partition, then Setup from start to finish (language, time zone, the first person) | 1.0.0-rc.1 |
| 31 | **A Wastebasket that shows when it is full** | On the desktop and in the Dock the picture changes when something is in the Wastebasket, also when Files fills or empties it; one count for both (`Trash.qml`) | 1.1.0 |
| 15 | **Date and time formats** | A 24 or 12-hour clock and the first day of the week (Settings → Language and region), for the top bar, calendar, lock and login screen and GTK apps; automatic follows the language | 1.2.0 |
| 23 | **The `lychee-apps` metapackage** | The basic apps in a package of their own, which `lychee-desktop` recommends; on upgrade no app disappears (§5.1) | 1.3.0 |
| 30 | **Placing desktop icons freely** | Drag an icon anywhere on the desktop; from then on every icon stays where it is, also after a restart and on a screen of another size. The right-click menu puts them back in columns (`desktop-layout.js`) | 1.4.0 |
| 32 | **Know the hardware** | One shared piece of code says what this computer has (which Pi, GPIO pins, backlight, touchpad, fan); the shell, the apps and the root helpers ask it, and hide or refuse what does not apply. A pretend computer can be chosen for tests (§2.1) | 1.5.0 |
| 33 | **The `lychee-pi` package** | A package of its own for Pi Lab, Pi health, the boot, `config.txt` and interface helpers with their sudo rules, copying the whole system, and the packages of Raspberry Pi OS. A Pi that updates gets it by itself; plain `apt-get upgrade` waits and loses nothing (§5.1). The home folder backup became a helper of its own, `lychee-backup` | 1.6.0 |
| 34 | **Neutral wording** | Interface text, translations and help say “computer” instead of “Pi”, which reads more calmly; names of Raspberry Pi products and models stay, and Pi Lab too (§2.1) | 1.7.0 |
| 35 | **Login screen for several people** | A list of the people that fits many and long names, chosen by click, the arrow keys or Tab, with names and roles for a screen reader, and who logged in last is chosen. Switching person from the lock screen became item 36 | 1.12.0 |
| 46 | **Media keys and touchpad** | Keys for brightness, sound, microphone, media and flight mode, with a picture on the screen; settings of its own for a touchpad (tapping, right-click, scrolling, ignoring while typing, off with a mouse); Music answers the media keys. No three or four finger gestures: labwc has none. Tested off-screen | 1.15.0 |
| 47 | **More screens** | A second monitor or projector works at once, side by side and with a fitting scale; the arrangement is remembered per set of screens; Super+P and the screen key; a screen can be left unused; a change you cannot read goes back; also on the login screen (§3.6). Tested off-screen with pretend screens; not tried yet with real monitors ([steps](testing-on-the-pi.md#more-screens-by-hand)) | 1.16.0 |
| 48 | **Restarting no longer hangs now and then** | Restarting sometimes took a minute and a half: one of three programs of Debian (Bluetooth media keys, portal for documents, search for network printers) then hung while it stopped. systemd now ends it after 3 or 10 seconds instead of 90 (§5.3) | 1.15.1 |
| 13 | **VPN** | WireGuard and OpenVPN in Settings → Network: add with the provider's file (or WireGuard by hand), connect, disconnect, remove; a shield in the top bar while one is on (`apps/settings/vpn.py`, `lychee-vpn`, §3.4). Commands in a file are never run, and nothing goes around a VPN that takes all traffic. Tested in containers with servers of our own (`tools/vpn-test.sh`). Tried on a Pi by hand (24 December 2026, 1.19.0): a WireGuard connection, and VNC to the Pi on its WireGuard address, with the firewall on. Not tried yet: OpenVPN on a Pi | 1.18.0 |
| 14 | **Firewall** | A switch in Settings → Network: other computers cannot connect, except to SSH, VNC and shared folders when those are on; a firewall somebody set up themselves is left alone (`lychee-firewall`, nftables, §3.4). Tested in containers and on the Pi (`tools/firewall-real.sh`). Tried on the Pi by hand (24 December 2026): a restart with it on, and sharing folders with it on. Not tried yet: AirPlay, IPv6 and the `.local` name | 1.17.0 |
| 26 | **Lychee in Raspberry Pi Imager** | A list on our GitHub Pages (`imager.json`), made from the releases, so Imager shows Lychee Desktop and offers its settings (user, Wi-Fi, SSH, time zone, keyboard, name); VNC asks for a password again for a user from Imager (§5.4). Checked in a container (`tools/imager-test.sh`). Goes live with the first full release from 1.20.0; not tried yet with a real Imager and SD card | 1.20.0 |
| 49 | **The app Backup** | The page Backup of Settings became an app: the home folder to a USB drive and back, and the whole system to another disk that starts, also to the built-in card reader. For this computer or a second one (§3.4). Tested on files that act as disks; a Pi 5 copied to a USB hard disk starts from it (24 December 2026). Not tried yet: writing to a card in the built-in reader | 1.21.0 |
| 37 | **The app Drives** | The page Drives of Settings became an app: every disk with its partitions, names, space and health (SMART, only when the disk tells it), and for drives that the system does not use open, eject, rename (keeps the files) and format. What happens when you plug one in is in Settings → Default apps. A search in Settings opens the apps Drives and Backup. Tested with the real UDisks on files that act as drives, and with pretend disks. No more rights than before | 1.22.0 |
| 39 | **A calmer Settings** | The categories arranged anew (Display, Devices, Network, Apps, People and security, System); VPN and Firewall have pages of their own, and Firewall says what stays reachable. What they do is unchanged | 1.23.0 |
| 40 | **Fix: two buttons run into each other in Remote access** | A choice (`Seg`) is now as wide as its texts; a setting with a control too wide to sit beside its explanation (long language, large text) puts it underneath; where there is still no room the text gets smaller. Looked at in Dutch, German, Finnish and Swedish off-screen and measured in all 14 languages | 2.0.0-rc.2 |
| 41 | **Built-in disks in Drives and Backup** | A second disk in the computer that the system does not use can be opened, renamed and formatted in Drives (with the password of an administrator, no eject), and the home folder can be backed up to it, with a warning that this backup is lost with the computer; the copy of the system already could. Disks are marked *built in*. Tested with pretend disks and in containers | 2.0.0-rc.3 |
| 43 | **Nemo as Files** | Nemo in the place of PCManFM: two folders next to each other, tabs, a tree, packing and unpacking, in the look of our own apps, light and dark (design: §3.5). Folders, the Wastebasket, drives and other apps open in it; a Dock with PCManFM shows Nemo. The switch *Wastebasket in Files* is gone, since Nemo always shows it. GNOME Disks stays out. Every way to update brings Nemo (dry runs on the Pi), except `apt-get upgrade`, which waits as before. Tried on the real screen of a Pi 5, with a USB stick and dragging between two folders. Still to do by hand: a Pi 4 | 2.0.0 |
| 44 | **Horizon** | The look and use of everything renewed, in twelve parts ([below](#the-redesign-horizon)) | 2.0.0 |
| 50 | **A scroll bar that you see** | Beside every page and list of every app, always there while not everything fits, so you see where you are and that there is more (`ScrollLine`, §3.6) | 3.0.0 |
| 51 | **More of raspi-config in Settings** | On the pages where they belong: saving power on Wi-Fi, an address of its own without a router, a proxy server, completely off after shutting down, keeping the logs, the light, 4K at 60 Hz on a Pi 4, and the on-screen keyboard by itself with a touch screen. Not possible: choosing the screen of that keyboard (`wvkbd` cannot do it). Left out: expanding the file system (it happens at the first start) and I²C, SPI, serial and 1-Wire (in Pi Lab) | 3.1.0 |
| 52 | **Settings → Advanced** | The rest of raspi-config. Rarely needed: login over the serial port, names of network adapters, starting from the network, the network install screen, two copies of the bootloader, analogue video. Under *Can do harm*, each with a warning and a second question: resetting the bootloader, test versions (beta) and administrator without a password, which asks for the password first | 3.2.0 |
| 54 | **Say Pi** | Every text, translation and help page says “Pi” instead of “computer” for the device Lychee runs on, now that there is only a version for the Raspberry Pi (undoes 34). “Computer” stays where another one is meant | 3.2.2 |
| 55 | **What plays, on the AirPlay receiver** | A receiver that takes titles shows the title and artist of what plays, from Music and every other app that tells it (MPRIS), and how far a song is: a small relay in `lychee-airplay` adds them to the connection of PipeWire, whose module does not send them ([open request](https://gitlab.freedesktop.org/pipewire/pipewire/-/issues/4043)). Tried first on a Pi 5 with a Yamaha R-N602. An AirPlay speaker that stayed silent when something played again at once after stopping now gets sound. Not done: covers (`image/jpeg`, for receivers with `md` 1). Known: PipeWire 1.4.2 itself spoils one packet (8 ms) every 23.8 seconds; repaired in PipeWire in September 2026 (merge request 2984), not in trixie (§3.3, [AirPlay speakers](airplay.md)) | 3.3.0 |
| 56 | **A package file in Market** | Installing a `.deb` from a disk: a double click in Files or *From a file* in Market shows what is in it and what else it installs or removes, and asks for your password | 3.4.0 |
| 58 | **Automatic follows the sun** | Light and dark change at sunrise and sunset, worked out from the date and the city of your time zone, without a location service; the login screen follows too (§3.6) | 3.5.0 |
| 59 | **Where an app came from** | Market says of what is installed which source it came from (Debian, Raspberry Pi, Lychee or another one) or that it was a file | 3.6.0 |
| 60 | **Software sources in Market** | Under *Advanced*: seeing which sources of apt are used, turning one off, and adding one by pasting the instructions of its maker, which Market checks but never runs | 3.7.0 |
| 61 | **Parts of the Debian and Raspberry Pi sources** | Under *Software sources*, *Options* turns additional software, updates in between, test updates and source code on or off, as in Ubuntu | 3.8.0 |
| 22 | **Camera Studio** | An app for USB cameras: live view, photos with a self-timer, videos with sound and timelapses, and what the camera itself lets you set. Recorded with GStreamer: 1920 × 1080 with 30 pictures a second on a Pi 5 (§3.4). Tested with a pretend camera | 3.9.0 |
| 16 | **Online accounts** | A page in Settings where you sign in once for Mail and Calendar: Google, iCloud, Nextcloud, or any provider with IMAP or CalDAV. It uses GNOME Online Accounts, which both apps already read; passwords are tried first and kept in the keyring (§3.4). Not there: Microsoft (Mail cannot read it reliably), contacts and files. Tested in containers with pretend providers; not tried yet with real accounts ([steps](testing-on-the-pi.md)) | 3.10.0 |
| 36 | **Switch person from the lock screen** | A button on the lock screen, when more than one person can log in, opens the login screen next to your desktop: someone else gets a desktop of their own, yours stays open and locked, and your password brings you back to it, also with automatic login. Sound, Bluetooth and USB drives go to who is at the screen, VNC never shows another's desktop, and restarting or turning off names who is still logged in (§3.2). Tested with two people in virtual machines with the real login system (`tools/switch-test.sh`) | 3.11.0 |
| 63 | **Settings starts with an overview** | No more screen with all pages on cards in between: the list with a search field is always on the left, and Settings opens with this Pi, what needs attention and how things are set now. Tested off-screen on a Pi 5 | 3.12.0 |
| 64 | **The name of the Pi in Setup** | The Wi-Fi and network step of Setup also asks for the name of the Pi, filled in with the one the router has for it, and shows how other computers find it | 3.13.0 |
| 65 | **Camera modules in Camera Studio** | The camera on the flat cable of the Pi works in Camera Studio beside USB cameras, through libcamera (§3.4). Tested with a pretend one; still to try with a real module. Photos of the full size of the sensor are for later | 3.14.0 |
| 38 | **More in Drives** | With the same protection as before: checking and repairing a file system (3.15.0), a drive with a password, made when formatting and opened and locked in Drives (3.16.0), writing an image to a card (3.17.0), and making, removing and resizing partitions (3.19.0). Tested with the real UDisks on files that act as drives; the owner tried it on a real Pi, also another size for a partition; encrypting is still to try. An ejected drive comes back with *Connect again* (3.21.0), and partitions are changed right in the list of a drive (3.22.0), the only place for them since 3.24.2 (`apps/drives`, `apps/common/udisks.py`, §3.4) | 3.24.2 |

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
| 11 | **Files, Chromium, Terminal**: the Terminal in the colours of the theme, Chromium in the Lychee look, Files with the corners of the design | Sonnet | 2.0.0-rc.19 |
| 12 | **Last round**: large text, small screens, German, all pictures, measuring again | Sonnet | 2.0.0 |
| 57 | **The real volume of an AirPlay speaker** | The slider no longer says 100% for a speaker that did not play yet, and such a speaker is never sent the maximum: it starts at the volume it had, or 30%. The slider follows the knob on a Yamaha with MusicCast, and on other receivers that tell their volume. Tested with pretend receivers and a real R-N602 | 3.8.1, 3.8.2 |

**Still to decide.** The labels above the Dock icons and under the top bar icons are glass with dark text (like the top bar pills) for now. The other candidate is the theme colour (`accentDeep`) with white text, which stands out more; the choice is in `Theme.labelInk` and the label backgrounds in `AppButton.qml` and `TopBar.qml`.
