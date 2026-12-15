# LycheeOS — technische opzet

*Versie 0.2 · 15 december 2026 · status: route A gekozen*

LycheeOS is een desktopdistributie voor de Raspberry Pi 4 en nieuwer, gebaseerd op Debian. Hij is bedoeld voor thuisgebruikers en beginners (gebruiksgemak) en voor makers en hobbyisten (tools zoals Pi Lab). Dit document beschrijft hoe we hem bouwen: de basis, de onderdelen, de structuur van de code en de volgorde van het werk.

Ontwerp en mock-ups: [LycheeOS — concept en mock-ups](https://claude.ai/artifact/Sxy8yPUpuwjBitMoq8neu1)

---

## 1. Uitgangspunten

1. **Zo dicht mogelijk bij Raspberry Pi OS waar het om hardware gaat.** Dezelfde kernel, firmware, camerastack en compositor die het Raspberry Pi-team zelf test. Wij bouwen alleen de laag erboven: shell, apps, thema's.
2. **Eigen gezicht, geen eigen loodgieterswerk.** Netwerk, geluid, Bluetooth en pakketbeheer gebruiken we zoals Debian ze levert. Ons werk zit in wat de gebruiker ziet en aanraakt.
3. **Licht genoeg voor een Pi 4 met 4 GB.** Effecten (zoals vervaagd glas) schakelen zichzelf terug op zwakkere hardware.
4. **Alles in eigen Debian-pakketten.** Elke aanpassing is een `.deb` uit onze eigen pakketbron. Een installatie is dan altijd bij te werken met gewone updates, en het image is niets meer dan "Debian + onze pakketten".

---

## 2. Basis

| Onderdeel | Keuze | Toelichting |
|---|---|---|
| Distributie | **Debian 13 "trixie", arm64** | Huidige stabiele Debian; ook de basis van Raspberry Pi OS sinds oktober 2025. Alleen 64-bit. |
| Hardware-pakketten | **Pakketbron van Raspberry Pi** (`archive.raspberrypi.com`) | Kernel (`linux-image-rpi-*`), firmware, `rpi-eeprom`, `libcamera`/`rpicam-apps`, `raspi-config` (zonder scherm te gebruiken als backend). |
| Compositor | **labwc** (Wayland) | Standaard in Raspberry Pi OS sinds eind 2024, getest op de GPU van de Pi 4 en 5, en zo snel als X11 op oudere Pi's. |
| Eigen pakketbron | **`apt.lycheeos.org`**, ondertekend | Gebouwd met `aptly` of `reprepro`. Bevat alle LycheeOS-pakketten. |
| Ondersteunde hardware | Pi 4, Pi 400, Pi 5, Pi 500, CM4, CM5 | Minimaal 2 GB, **aanbevolen 4 GB of meer**. Opstarten van SD, USB-SSD of NVMe. |

### Waarom niet KDE Plasma of GNOME?

Eerder noemde ik Plasma als snelle route. Na nader onderzoek raad ik dat af als basis:

- Er zijn actuele meldingen van **grafische fouten met Plasma 6 onder Wayland op de Pi 4 en 5** (zwart scherm bij het overzicht, OpenGL-fouten in KWin).
- Plasma en GNOME zijn zwaar voor een Pi 4 en lastig ver genoeg aan te passen om op de mock-ups te lijken. Je vecht dan tegen hun eigen ontwerp.
- labwc is klein en stabiel, en het Raspberry Pi-team onderhoudt het voor deze hardware. Wij zetten er onze eigen shell bovenop.

---

## 3. Architectuur

```
┌──────────────────────────────────────────────────────────────┐
│  Apps:   Pi Lab · Welkom · Instellingen · Kompas · Werkplaats │  ← eigen (Qt 6 / QML)
│          Bestanden · Browser · Terminal · Teksteditor …       │  ← bestaande apps, in ons thema
├──────────────────────────────────────────────────────────────┤
│  Lychee Shell:  bovenbalk-pillen · plank (dock) · snelpaneel │  ← eigen (Qt 6 / QML + layer-shell)
│                 meldingen · vergrendelscherm · inlogscherm   │
├──────────────────────────────────────────────────────────────┤
│  Thema's: Lychee · Blueberry · Kiwi  (GTK, Qt, labwc, iconen)│  ← eigen
├──────────────────────────────────────────────────────────────┤
│  labwc (Wayland) · PipeWire · NetworkManager · BlueZ ·       │  ← Debian / Raspberry Pi
│  Flatpak · systemd · btrfs + snapper                         │
├──────────────────────────────────────────────────────────────┤
│  Kernel · firmware · EEPROM  (Raspberry Pi-pakketbron)       │  ← Raspberry Pi
└──────────────────────────────────────────────────────────────┘
```

### 3.1 Lychee Shell

De vaste delen van het bureaublad, geschreven in **QML** bovenop **[Quickshell](https://quickshell.org/about)**: een opensource-bouwdoos (Qt 6) voor Wayland-shells. Quickshell regelt het loodgieterswerk (panelen via layer-shell, systeemvak, meldingen, vergrendelscherm, koppelingen met netwerk, geluid en Bluetooth); wij schrijven alleen het ontwerp. Shells op basis van Quickshell, zoals DankMaterialShell en Noctalia, draaien al op labwc.

- Quickshell zit in Debian *testing* (0.3.0, ook voor arm64), nog niet in trixie. We bouwen het zelf voor trixie en zetten het in onze pakketbron.
- Quickshell laadt QML-bestanden opnieuw zodra ze veranderen: aanpassingen zijn direct op het scherm te zien, zonder herstart. Ideaal om in kleine stapjes te werken.
- Vervaagd glas (blur) vereist een protocol dat labwc nog niet ondersteunt. We gebruiken daarom een effen, halfdoorzichtige achtergrond; dat is ook beter voor de Pi 4.

| Onderdeel | Wat het doet | Gebruikt |
|---|---|---|
| Bovenbalk-pillen | Logo (opent Kompas), datum en tijd, status (temperatuur, Wi-Fi, geluid, meldingen) | NetworkManager (D-Bus), PipeWire/WirePlumber, `vcgencmd`/sysfs voor temperatuur |
| Plank (dock) | Vastgezette apps, open vensters, zoekveld | `wlr-foreign-toplevel` (labwc ondersteunt dit) |
| Snelpaneel | Wi-Fi, Bluetooth, donker/licht, focus, volume, helderheid, Pi-status | NetworkManager, BlueZ, PipeWire, `ddcutil`/backlight |
| Meldingen | Meldingen van apps | Eigen `org.freedesktop.Notifications`-dienst |
| Vergrendel- en inlogscherm | In dezelfde stijl | `greetd` met eigen QML-inlogscherm; vergrendelen via `ext-session-lock` |

Waarom Qt/QML: vloeiende animaties op de GPU van de Pi, volledige controle over het uiterlijk (de mock-ups zijn 1-op-1 na te bouwen), en dezelfde techniek voor shell en apps.

### 3.2 Eigen apps

Allemaal **QML voor de interface**. De logica schrijven we in **Python (PySide6)** waar dat makers helpt meebouwen (Pi Lab, Welkom), en in **C++** waar snelheid telt (Shell, Kompas).

| App | Doel | Backend |
|---|---|---|
| **Welkom** | Eerste start: taal, Wi-Fi, account, uiterlijk, privacy | Vervangt `piwiz`; maakt de gebruiker aan, stelt locale en tijdzone in |
| **Kompas** | Zoeken en starten (Super-toets) | `.desktop`-bestanden, `plocate` of `localsearch` voor bestanden, instellingenpagina's, rekenmachine, eenheden |
| **Instellingen** | Alle instellingen op één plek, met eigen Raspberry Pi-pagina | NetworkManager, BlueZ, PipeWire, `raspi-config nonint` (I²C, SPI, SSH, camera), `rpi-eeprom-update`, snapper |
| **Pi Lab** | GPIO-pinnen, sensoren, camera, voorbeelden | `gpiozero` + `lgpio`, `smbus2` (I²C-scan), `picamera2` |
| **Werkplaats** | Apps installeren uit een beperkte, gecontroleerde selectie | Flatpak (Flathub) + apt via PackageKit; eigen lijst met aanbevolen apps |

### 3.3 Bestaande apps (in ons thema)

| Taak | App | Opmerking |
|---|---|---|
| Bestanden | `pcmanfm-qt` (later eventueel eigen) | Licht, Qt, past bij ons thema |
| Browser | Chromium (Raspberry Pi-build) | Met hardwareversnelde video; Firefox optioneel |
| Terminal | `foot` of `qterminal` | Licht en Wayland-native |
| Teksteditor | `featherpad` of eigen | |
| Code | Thonny (beginners), VS Code via Werkplaats | |

### 3.4 Thema's

Drie kleurthema's, overal gelijk toegepast:

| Thema | Accent | Donker accent | Zacht |
|---|---|---|---|
| **Lychee** (standaard) | `#B8304F` | `#8E1F3B` | `#FBE4EA` |
| **Blueberry** | `#3559C7` | `#233C8C` | `#E1E8FA` |
| **Kiwi** | `#11806A` | `#0B5E4E` | `#DDEFEA` |

Elk thema bestaat uit:
- **QML-thema** voor Shell en eigen apps (één `Theme.qml`, de kleuren van hierboven)
- **GTK 3/4-thema** (CSS) zodat Chromium en andere GTK-apps meedoen
- **Qt Widgets-stijl** (Kvantum) voor `pcmanfm-qt` en andere Qt-apps
- **labwc-thema** voor vensterranden
- **Achtergrond** in drie varianten, plus een **icoonthema** (eigen, ronde lijnstijl)
- **Lettertypen**: Inter (interface), Space Grotesk (titels), JetBrains Mono (code)

Wisselen van thema schrijft één instelling; Shell en apps luisteren mee en schakelen direct om.

**Uitbreiding (later):** het doel is 5 à 6 thema's, bijvoorbeeld een oranje variant. Een thema is daarom puur een set kleuren plus achtergrond in één bestand, zodat er makkelijk nieuwe bij kunnen.

---

## 4. Systeem, updates en herstel

| Onderwerp | Aanpak |
|---|---|
| Bestandssysteem | Opstartpartitie FAT32 (eis van de Pi-firmware) + **btrfs** voor de rest, met subvolumes `@` en `@home` |
| Herstelpunten | **snapper**: automatisch een snapshot vóór elke `apt`-update (apt-hook) en eens per dag |
| Terugdraaien | Instellingen › Herstelpunten → kies een moment → standaard-subvolume omzetten → herstarten. *Nog te bewijzen in een proefopstelling (zie §8).* |
| Updates | `unattended-upgrades` voor veiligheidsupdates ('s nachts); overige updates met één knop in Instellingen |
| Firmware | `rpi-eeprom-update`, zichtbaar in Instellingen |
| Prestatieprofielen | **Stil**: cpufreq `powersave`, ventilator later aan · **Gebalanceerd**: `ondemand` · **Snel**: `performance` + lichte overklok in `config.txt` (herstart nodig, waarschuwing bij slechte koeling) |
| Identiteit | `/etc/os-release` met `ID=lycheeos`, `ID_LIKE=debian`, eigen versienaam per release |

---

## 5. Image bouwen

**Tool: [rpi-image-gen](https://github.com/raspberrypi/rpi-image-gen)**, de opvolger van `pi-gen` van Raspberry Pi zelf (BSD-licentie). Je stelt een image samen uit **lagen** (YAML) en het bouwt met `mmdebstrap`. Dat past goed bij ons model "Debian + onze pakketten".

Lagen:

| Laag | Inhoud |
|---|---|
| `lychee-base` | Debian trixie + Raspberry Pi-pakketbron + onze pakketbron + sleutels, btrfs-indeling, `os-release`, opstartscherm (Plymouth) |
| `lychee-desktop` | labwc, Lychee Shell, greetd, PipeWire, NetworkManager, BlueZ, Flatpak, standaard-apps |
| `lychee-theme` | De drie thema's, lettertypen, iconen, achtergronden |
| `lychee-maker` | Pi Lab, Thonny, Python-bibliotheken (gpiozero, picamera2, smbus2) |

Varianten: **LycheeOS** (alles) en later eventueel **LycheeOS Lite** (zonder maker-laag).

### Bouwomgeving

- rpi-image-gen bouwt op een **Debian- of Raspberry Pi OS-systeem op arm64**.
- **Eenvoudigst**: een Raspberry Pi 5 (8 GB) met NVMe-SSD als bouwmachine.
- **Op je Mac**: als die een Apple-chip heeft (M1 of nieuwer), draait een arm64-Linux-VM (bijvoorbeeld met UTM of OrbStack) zonder emulatie, dus snel genoeg.
- **Automatisch**: GitHub Actions met arm64-runners bouwt bij elke wijziging een test-image.

---

## 6. Structuur van de code

Eén repository (`lycheeos/`), elk onderdeel met zijn eigen Debian-pakket:

```
lycheeos/
├── image/                  rpi-image-gen-configuratie en lagen
│   ├── config/lycheeos.yaml
│   └── layer/              lychee-base, lychee-desktop, lychee-theme, lychee-maker
├── shell/                  Lychee Shell (C++/QML)          → lychee-shell
├── apps/
│   ├── welcome/            Welkom (QML + Python)            → lychee-welcome
│   ├── kompas/             Kompas (C++/QML)                 → lychee-kompas
│   ├── settings/           Instellingen (QML + Python)      → lychee-settings
│   ├── pilab/              Pi Lab (QML + Python)            → lychee-pilab
│   └── werkplaats/         Werkplaats (QML + Python)        → lychee-werkplaats
├── themes/                 Lychee, Blueberry, Kiwi          → lychee-theme-*
├── branding/               logo, Plymouth, achtergronden    → lychee-branding
├── meta/                   metapakketten                    → lycheeos-desktop, lycheeos-maker
├── repo/                   scripts voor apt.lycheeos.org
├── docs/                   dit document en verder
└── .github/workflows/      pakketten en images bouwen
```

---

## 7. Stappenplan

**Werkwijze:** de eigenaar programmeert niet zelf; Claude schrijft de code en de eigenaar test en beslist. Daarom eerst snel iets werkends op een echte Pi, en pas daarna een eigen image.

| Fase | Doel | Resultaat | Indicatie |
|---|---|---|---|
| **0a. Werkplaats op de Pi** | Snel iets werkends in handen | Raspberry Pi OS (trixie, heeft al labwc) + Quickshell + de eerste Lychee Shell (bovenbalk en plank) via één installatiescript. Claude zet wijzigingen via SSH op de Pi en kan schermafbeeldingen terughalen. | 1–2 avonden |
| **0b. Bouwstraat** | Een eigen, opstartbaar image | rpi-image-gen-lagen, eigen pakketbron, naam en opstartscherm | 2–3 weken |
| **1. Thema's** | Overal de LycheeOS-look | Drie thema's voor GTK, Qt en labwc, iconen, achtergronden, lettertypen | 3–4 weken |
| **2. Shell** | Het bureaublad van de mock-ups | Bovenbalk-pillen, plank, snelpaneel, meldingen | 6–8 weken |
| **3. Eerste indruk** | Prettige start | Welkom-app, Kompas, inlog- en vergrendelscherm | 4–6 weken |
| **4. Maker** | Pi-functies | Instellingen met Raspberry Pi-pagina, Pi Lab | 6–8 weken |
| **5. Onderhoud** | Veilig bijwerken | Herstelpunten, automatische updates, Werkplaats | 4–6 weken |
| **6. Beta** | Testen met anderen | Publieke beta op lycheeos.org, testmatrix voor alle Pi-modellen | – |

Indicaties gaan uit van één ontwikkelaar met hulp van Claude, naast ander werk. Fase 1 kan deels gelijk met fase 2 lopen.

---

## 8. Risico's en open punten

| # | Punt | Aanpak |
|---|---|---|
| 1 | **Terugdraaien met btrfs op de Pi.** De Pi heeft geen GRUB; terugdraaien moet via het standaard-subvolume of een A/B-opstelling met `tryboot`. | Proefopstelling in fase 0. Werkt het niet goed, dan A/B-partities met de `tryboot`-functie van de firmware. |
| 2 | **Prestaties van vervaagd glas** (blur) op de Pi 4 | Meten in fase 2; op de Pi 4 standaard een effen, halfdoorzichtige variant. |
| 3 | **Onderhoud van een eigen shell** | Klein houden: alleen wat in de mock-ups staat. Geen plugin-systeem in versie 1. |
| 4 | **Chromium-theming** via GTK is beperkt | Accepteren; eventueel een eigen Chromium-thema-extensie. |
| 5 | **Merk en naam** | lycheeos.org registreren; officiële check bij EUIPO/BOIP. In teksten "voor Raspberry Pi" schrijven, niet "Raspberry Pi OS". |
| 6 | **Licentie** | Voorstel: eigen code onder **GPL-3.0** (past bij Qt en de rest van het systeem); logo en naam blijven merk. |

### Beslissingen die nog open staan

- [x] **labwc + eigen shell (route A)**, gebouwd op Quickshell — besloten 15 december 2026
- [ ] Welke Pi wordt de testmachine, en is hij via SSH bereikbaar?
- [ ] Thema's uitbreiden naar 5–6 (later)
- [ ] Minimale eis: **2 GB** of **4 GB** werkgeheugen?
- [ ] Bouwmachine: **Pi 5**, **VM op de Mac** of **GitHub Actions**?
- [ ] Licentie: **GPL-3.0**?
- [ ] Versienamen: lycheerassen of fruit op alfabet?

---

## Bronnen

- [rpi-image-gen (GitHub)](https://github.com/raspberrypi/rpi-image-gen) en [aankondiging door Raspberry Pi](https://www.raspberrypi.com/news/introducing-rpi-image-gen-build-highly-customised-raspberry-pi-software-images/)
- [Trixie, de nieuwe versie van Raspberry Pi OS](https://www.raspberrypi.com/news/trixie-the-new-version-of-raspberry-pi-os/)
- [Raspberry Pi OS stapt over op Wayland en labwc](https://www.tomshardware.com/raspberry-pi/latest-raspberry-pi-os-moves-the-desktop-over-to-wayland)
- [Quickshell](https://quickshell.org/about) · [Debian-pakket](https://tracker.debian.org/pkg/quickshell) · [DankMaterialShell (ondersteunt labwc)](https://github.com/AvengeMedia/DankMaterialShell)
- [Debian-wiki: Plasma 6](https://wiki.debian.org/Plasma%206)
- [KDE-forum: zwart scherm met Plasma Wayland op aarch64 (Pi 4/5)](https://discuss.kde.org/t/blackscreen-on-opening-overview-and-tiling-manager-with-a-wayland-session-on-aarch64/43446)
