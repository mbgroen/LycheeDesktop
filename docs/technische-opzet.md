# Lychee Desktop — technische opzet

*Versie 0.4 · 16 december 2026 · status: bureaublad voor Raspberry Pi OS, fase 0a klaar, hulpprogramma's gepland*

Lychee Desktop is een **bureaublad voor Raspberry Pi OS**, voor de Raspberry Pi 4 en nieuwer. Je installeert het naast het gewone Raspberry Pi-bureaublad en kiest welk van de twee je gebruikt. Het is bedoeld voor thuisgebruikers en beginners (gebruiksgemak) en voor makers en hobbyisten (tools zoals Pi Lab). Dit document beschrijft hoe we het bouwen: de basis, de onderdelen, de structuur van de code en de volgorde van het werk.

Ontwerp en mock-ups: [concept en mock-ups](https://claude.ai/artifact/Sxy8yPUpuwjBitMoq8neu1) (gemaakt toen het project nog LycheeOS heette).

### Wat er veranderde sinds versie 0.2

Eerst was het plan een eigen distributie op basis van Debian. Op 16 december 2026 is besloten om **Raspberry Pi OS zelf als basis** te nemen en er een bureaublad voor te maken. De naam werd daarom **Lychee Desktop**. Gevolgen:

- Kernel, firmware, `raspi-config`, het Control Centre, updates en Raspberry Pi Connect komen gewoon uit Raspberry Pi OS. Dat hoeven wij niet te onderhouden.
- Wat wij leveren is een set Debian-pakketten (`lychee-desktop`) uit onze eigen pakketbron. Een kant-en-klaar image kan later nog, maar is niet meer de kern.
- Onderdelen die een eigen distributie nodig hadden, vervallen of schuiven naar later: btrfs met herstelpunten, een eigen `os-release`, een eigen opstartscherm.

---

## 1. Uitgangspunten

1. **Een bureaublad, geen besturingssysteem.** Raspberry Pi OS blijft eronder en blijft van Raspberry Pi. Wij bouwen alleen de laag die je ziet: shell, apps en thema's.
2. **Naast het gewone bureaublad, niet eroverheen.** Lychee Desktop is een eigen sessie. Het Raspberry Pi-bureaublad blijft werken en je wisselt met één knop.
3. **Niets van Raspberry Pi OS stuk maken.** We passen hun bestanden niet aan als het anders kan. Waar het niet anders kan (zoals de bureaubladkeuze bij het inloggen), doen we het zo klein mogelijk en maken we het terug te draaien.
4. **Licht genoeg voor een Pi 4 met 4 GB.**
5. **Alles in Debian-pakketten.** Installeren, bijwerken en verwijderen gaat met `apt`, net als de rest van Raspberry Pi OS.

---

## 2. Basis

| Onderdeel | Keuze | Toelichting |
|---|---|---|
| Besturingssysteem | **Raspberry Pi OS (trixie), 64-bit** | Debian 13 met de pakketbron van Raspberry Pi. De Desktop-versie; later eventueel ook bovenop Lite. |
| Compositor | **labwc** (Wayland) | Zit al in Raspberry Pi OS en wordt door het Raspberry Pi-team getest op de Pi 4 en 5. Wij starten het met onze eigen instellingen. |
| Shell-bouwdoos | **[Quickshell](https://quickshell.org/about)** 0.3 | Uit Debian **trixie-backports** (officieel Debian), dus niet zelf bouwen. |
| Inloggen | **lightdm** met het inlogscherm van Raspberry Pi OS | Werkt, met één eigenaardigheid: het inlogscherm negeert de bureaubladkeuze per gebruiker (zie §8). |
| Eigen pakketbron | **ondertekende apt-bron** (adres nog te kiezen) | Gebouwd met `aptly` of `reprepro`. Bevat alle Lychee-pakketten. |
| Ondersteunde hardware | Pi 4, Pi 400, Pi 5, Pi 500, CM4, CM5 | Wat Raspberry Pi OS ondersteunt. **Aanbevolen 4 GB of meer.** |

### Waarom niet KDE Plasma of GNOME?

- Er zijn actuele meldingen van **grafische fouten met Plasma 6 onder Wayland op de Pi 4 en 5**.
- Plasma en GNOME zijn zwaar voor een Pi 4 en lastig ver genoeg aan te passen om op de mock-ups te lijken.
- labwc zit al in Raspberry Pi OS en is klein en stabiel. Wij zetten er onze eigen shell bovenop.

---

## 3. Architectuur

```
┌──────────────────────────────────────────────────────────────┐
│  Apps:   Pi Lab · Welkom · Instellingen · Werkplaats          │  ← eigen (Qt 6 / QML)
│          Bestanden · Browser · Terminal · Teksteditor …       │  ← apps van Raspberry Pi OS, in ons thema
├──────────────────────────────────────────────────────────────┤
│  Lychee Shell:  bovenbalk-pillen · plank · Kompas ·          │  ← eigen (QML op Quickshell)
│                 snelpaneel · meldingen · vergrendelscherm     │
├──────────────────────────────────────────────────────────────┤
│  Thema's: Lychee · Blueberry · Kiwi  (QML, GTK, Qt, labwc)   │  ← eigen
├──────────────────────────────────────────────────────────────┤
│  Sessie "Lychee Desktop": labwc met onze instellingen        │  ← eigen
├──────────────────────────────────────────────────────────────┤
│  Raspberry Pi OS: kernel, firmware, labwc, lightdm, PipeWire, │  ← Raspberry Pi
│  NetworkManager, BlueZ, raspi-config, Control Centre, apt    │
└──────────────────────────────────────────────────────────────┘
```

### 3.1 Sessie

Een eigen bureaubladsessie (`session/`) die labwc start met onze instellingen en de shell. Hij neemt de basis van het Raspberry Pi-bureaublad over: toetsenbordindeling, muisaanwijzer, grafische instellingen, schermen (kanshi) en de gebruikelijke hulpprogramma's zoals de wachtwoordvraag. Met de **wisselknop** ga je heen en weer tussen Lychee Desktop en het Raspberry Pi-bureaublad.

### 3.2 Lychee Shell

De vaste delen van het bureaublad, in **QML** op **Quickshell**. Quickshell regelt het loodgieterswerk (panelen, systeemvak, meldingen, koppelingen met netwerk en geluid); wij schrijven het ontwerp. Quickshell laadt QML-bestanden opnieuw zodra ze veranderen, dus aanpassingen zijn meteen te zien.

Vervaagd glas (blur) vereist een protocol dat labwc nog niet ondersteunt; we gebruiken een effen, halfdoorzichtige achtergrond. Dat is ook beter voor de Pi 4.

| Onderdeel | Wat het doet | Stand |
|---|---|---|
| Bovenbalk-pillen | Logo (opent Kompas), datum en tijd, status (temperatuur, Wi-Fi, geluid, meldingen) | ✓ fase 0a |
| Plank | Vastgezette apps, puntje bij open apps, zoekveld | ✓ fase 0a |
| Kompas | Zoeken en starten, rekenen, acties | ✓ fase 0a |
| Snelpaneel | Wi-Fi, Niet storen, volume, Pi-status, meldingen, wisselen, afmelden, aan/uit | ✓ fase 0a |
| Meldingen | Pop-ups en lijst (eigen meldingsdienst) | ✓ fase 0a |
| Bluetooth, helderheid, donker/licht | In het snelpaneel | later |
| Vergrendelscherm | In dezelfde stijl, via `ext-session-lock` | fase 3 |

### 3.3 Eigen apps

**QML voor de interface**; de logica in **Python (PySide6)** waar dat makers helpt meebouwen.

| App | Doel | Backend |
|---|---|---|
| **Welkom** | Eerste start van Lychee Desktop: uitleg, kleurthema kiezen | De eerste start van de Pi zelf (taal, Wi-Fi, account) blijft `piwiz` van Raspberry Pi OS |
| **Instellingen** | Instellingen in onze stijl, met een Raspberry Pi-pagina | NetworkManager, PipeWire, `raspi-config nonint`; voor de rest een knop naar het Control Centre van Raspberry Pi |
| **Pi Lab** | GPIO-pinnen, sensoren, camera, voorbeelden | `gpiozero` + `lgpio`, `smbus2` (I²C-scan), `picamera2` |
| **Werkplaats** | Apps installeren uit een beperkte, gecontroleerde selectie | apt via PackageKit en de lijst van Raspberry Pi's "Recommended Software"; Flatpak optioneel |

### 3.4 Hulpprogramma's voor de Pi

Hier maakt Lychee Desktop het verschil: grafische hulpprogramma's voor wat in Raspberry Pi OS nu via de terminal, `raspi-config` of tekstbestanden gaat. Wat het Control Centre van Raspberry Pi al goed doet, bouwen we niet na; daar linken we naar.

In volgorde van bouwen:

| # | Hulpprogramma | Wat het doet | Backend |
|---|---|---|---|
| 1 | **Pi-gezondheid** | Waarschuwt in het snelpaneel bij te weinig stroom, oververhitting of terugschakelen. Overzicht met temperatuur, kloksnelheid, ventilator en (Pi 5) stroomverbruik. | `vcgencmd get_throttled`, `measure_clock`, `pmic_read_adc`; sysfs |
| 2 | **Toegang op afstand** | SSH, VNC en Raspberry Pi Connect met één schakelaar; IP-adres met QR-code; naam van de Pi; een map delen met Mac of pc. | `raspi-config nonint`, `rpi-connect`, NetworkManager, Samba |
| 3 | **Pi Lab** | Pinnenkaart met live aan/uit, ingang/uitgang/PWM en gpiozero-code; I²C, SPI, serieel en 1-Wire aanzetten; I²C-scan met herkenning van bekende sensoren; HATs herkennen; voorbeelden openen in Geany of VS Code. | `gpiozero` + `lgpio`, `smbus2`, `raspi-config nonint`, `/proc/device-tree/hat` |
| 4 | **Opstarten en opslag** | Opstartvolgorde (SD, USB, NVMe); SD-kaart overzetten naar SSD; firmware bijwerken; config.txt visueel: schermdraaiing, overklokprofielen met koelingswaarschuwing, overlays met uitleg. | `rpi-eeprom-config`, `rpi-eeprom-update`, `/boot/firmware/config.txt` |
| 5 | **Camera Studio** | Live beeld, foto, video en timelapse. | `picamera2` |
| 6 | **Kleinere dingen** | Back-up van je thuismap naar USB; één updateknop (apt, firmware, Lychee); startprojecten voor beginners. | `rsync`, PackageKit |

Pi-gezondheid en Toegang zitten deels in het snelpaneel en deels in **Instellingen**; Pi Lab en Camera Studio zijn eigen apps.

### 3.5 Bestaande apps

We gebruiken de apps van Raspberry Pi OS en geven ze in Lychee Desktop een Nederlandse naam en eigen icoon in de plank en Kompas:

| Taak | App |
|---|---|
| Bestanden | PCManFM |
| Browser | Chromium (Raspberry Pi-build, met hardwareversnelde video) |
| Terminal | LXTerminal |
| Teksteditor | Mousepad |
| Code | Geany; Visual Studio Code als dat geïnstalleerd is |
| Media | VLC |

### 3.6 Thema's

Drie kleurthema's, overal gelijk toegepast:

| Thema | Accent | Donker accent | Zacht |
|---|---|---|---|
| **Lychee** (standaard) | `#B8304F` | `#8E1F3B` | `#FBE4EA` |
| **Blueberry** | `#3559C7` | `#233C8C` | `#E1E8FA` |
| **Kiwi** | `#11806A` | `#0B5E4E` | `#DDEFEA` |

Elk thema bestaat uit een **QML-thema** voor shell en eigen apps (`shell/Theme.qml`, ✓), een **GTK 3/4-thema** voor Chromium en andere GTK-apps, een **Qt Widgets-stijl**, een **labwc-thema** voor vensterranden, een **achtergrond** en **lettertypen** (Inter, Space Grotesk, JetBrains Mono).

Doel: in de Lychee-sessie is alles één geheel. Vensterranden, titelbalken en de knoppen om te sluiten, te verkleinen en te maximaliseren (labwc-thema), en de knoppen, schakelaars en menu's in apps (GTK en Qt) hebben dezelfde kleuren en vormen als de shell, en wisselen mee met het gekozen thema.

De GTK- en Qt-thema's gelden alleen in de Lychee-sessie, zodat het Raspberry Pi-bureaublad er hetzelfde uit blijft zien. Het GTK-thema is één systeeminstelling voor beide bureaubladen. Lychee Desktop onthoudt daarom het Raspberry Pi-thema en zet het terug bij uitloggen en wisselen (`lycheeos-gtk`); een autostart in het Raspberry Pi-bureaublad vangt het op als dat ooit niet gebeurde. Bij een themawissel krijgen ook open apps meteen de nieuwe kleuren.

**Uitbreiding (later):** 5 à 6 thema's, bijvoorbeeld een oranje variant. Een thema is daarom puur een set kleuren plus achtergrond.

Eigen apps lezen de kleuren van het gekozen thema uit `~/.config/lychee/kleuren` (geschreven door `lycheeos-thema`) en wisselen direct mee.

### 3.7 Talen

Alle eigen apps en de shell ondersteunen dezelfde talen als Raspberry Pi OS en volgen de taalinstelling van het systeem. Nederlands is de brontaal. Nieuwe teksten schrijven we daarom vertaalbaar (`qsTr()` in QML); de vertalingen zelf (`.ts`/`.qm`) volgen in een eigen fase. Teksten die Raspberry Pi OS zelf levert, zoals in het Control Centre, zijn al vertaald.

---

## 4. Updates en onderhoud

| Onderwerp | Aanpak |
|---|---|
| Systeem-updates | Van Raspberry Pi OS: hun updater en `apt`. Wij tonen alleen een melding en een knop. |
| Lychee-updates | Via onze pakketbron, gewoon mee met `apt upgrade` |
| Firmware | `rpi-eeprom-update` van Raspberry Pi OS, zichtbaar in Instellingen |
| Prestatieprofielen | Later, via `raspi-config nonint` waar dat kan |
| Herstelpunten | Vervalt voorlopig: Raspberry Pi OS gebruikt ext4. Eventueel later met `timeshift` of in een eigen image. |

---

## 5. Leveren

### 5.1 Pakketten

| Pakket | Inhoud |
|---|---|
| `lychee-shell` | De QML-bestanden van de shell, afhankelijk van `quickshell` |
| `lychee-session` | Sessiebestand, startscript, labwc-instellingen, wisselknop |
| `lychee-theme` | Kleurthema's, achtergronden, lettertypen, logo |
| `lychee-pilab`, `lychee-welcome`, … | De eigen apps |
| `lychee-desktop` | Metapakket: installeert alles hierboven |

Installeren wordt dan:

```bash
# pakketbron toevoegen (eenmalig), daarna:
sudo apt install lychee-desktop
```

Quickshell komt uit Debian trixie-backports. Het installatiescript zet die bron aan; Debian installeert daar alleen uit wat je er expliciet om vraagt.

### 5.2 Installatievormen

Einddoel: Lychee Desktop werkt op **elke** Raspberry Pi OS-installatie, en blijft werken wat je ook kiest.

| Je hebt | Je kiest | Resultaat |
|---|---|---|
| Raspberry Pi OS **met** bureaublad | Lychee erbij | Beide bureaubladen, wisselknop in beide |
| Raspberry Pi OS **Lite** (zonder bureaublad) | Alleen Lychee | Alleen Lychee, met de basisapps die het nodig heeft |
| Raspberry Pi OS **Lite** | Lychee én het Raspberry Pi-bureaublad | Als de eerste rij |
| Beide bureaubladen | Raspberry Pi-bureaublad verwijderen | Alleen Lychee; alles blijft werken |

Het installatiescript vraagt welke vorm je wilt. Daarvoor gelden deze regels:

- `lychee-desktop` hangt **nooit** af van het pakket van het Raspberry Pi-bureaublad zelf (`rpd-…`). Alles wat Lychee nodig heeft, vraagt het zelf: labwc, inlogscherm, wayvnc, PipeWire, NetworkManager, polkit-agent, lettertypen.
- Basisapps (browser, bestanden, terminal, teksteditor) komen in een eigen metapakket `lychee-apps`. Voorlopig de apps die Raspberry Pi OS ook gebruikt; eigen apps vervangen ze later.
- De wisselknop en "Pi-bureaublad" in het snelpaneel verschijnen alleen als dat bureaublad geïnstalleerd is.
- Verwijdert iemand het Raspberry Pi-bureaublad, dan zet Lychee zichzelf als standaardsessie, zodat het inlogscherm niet naar een verdwenen sessie wijst.
- Elke vorm wordt getest op een verse kaart voordat hij in een release komt.

### 5.3 Image (later)

Een kant-en-klaar image "Lychee Desktop voor Raspberry Pi OS" met **[rpi-image-gen](https://github.com/raspberrypi/rpi-image-gen)**, het gereedschap van Raspberry Pi zelf. Op het image staan beide bureaubladen; bij de eerste start vraagt de Welkom-app welk je wilt gebruiken, en of het Raspberry Pi-bureaublad helemaal weg mag. Let op de naam (zie §8): het image mag niet als Raspberry Pi OS zelf gepresenteerd worden.

---

## 6. Structuur van de code

```
LycheeDesktop/
├── shell/                  Lychee Shell (QML op Quickshell)     → lychee-shell
├── session/                sessie, startscript, labwc, wisselknop → lychee-session
├── themes/                 GTK-, Qt- en labwc-thema's           → lychee-theme
├── branding/               logo, achtergronden                  → lychee-theme
├── apps/
│   ├── welcome/            Welkom (QML + Python)                → lychee-welcome
│   ├── settings/           Instellingen (QML + Python)          → lychee-settings
│   ├── pilab/              Pi Lab (QML + Python)                → lychee-pilab
│   └── werkplaats/         Werkplaats (QML + Python)            → lychee-werkplaats
├── debian/                 pakketbeschrijvingen
├── repo/                   scripts voor de pakketbron
├── tools/                  hulpscripts voor de test-Pi
├── docs/                   dit document en verder
└── .github/workflows/      pakketten bouwen
```

`shell/`, `session/`, `branding/`, `tools/` en `docs/` bestaan al.

---

## 7. Stappenplan

**Werkwijze:** de eigenaar programmeert niet zelf; Claude schrijft de code en de eigenaar test en beslist. Kleine stappen, elk met een pull request en een test op de Pi.

| Fase | Doel | Resultaat | Stand |
|---|---|---|---|
| **0a. Werkplaats op de Pi** | Snel iets werkends in handen | Shell met bovenbalk, plank, Kompas, snelpaneel en meldingen; eigen sessie met wisselknop; hulpscripts voor de test-Pi | ✓ klaar |
| **1. Thema's** | Overal de Lychee-look | Vensterranden en -knoppen (labwc), GTK- en Qt-thema's, achtergronden, lettertypen, thema kiezen en onthouden | volgende |
| **0b. Pakketten** | Installeren met `apt` | Debian-pakketten, eigen pakketbron, installatiescript met de installatievormen van §5.2; bestanden naar `/usr/share/lychee` in plaats van `~/lycheeos` | bezig: pakket `lychee-desktop` werkt op een schone Raspberry Pi OS; eigen pakketbron op GitHub Pages, gebouwd en ondertekend door GitHub Actions bij elke push naar `main` |
| **2. Pi-gezondheid en toegang** | Snel nuttig | Stroom- en temperatuurwaarschuwingen in het snelpaneel; SSH, VNC, Connect, IP met QR-code | ✓ klaar (delen via Samba nog niet) |
| **2b. Shell afmaken** | Het bureaublad van de mock-ups | Bluetooth, helderheid, apps vastzetten, vensters in de plank | |
| **3. Eerste indruk** | Prettige start | Welkom-app, vergrendelscherm, eventueel eigen inlogscherm | |
| **4. Maker** | Pi-functies | Pi Lab, Instellingen met Raspberry Pi-pagina, opstarten en opslag, Camera Studio | bezig: Pi Lab met pinnenkaart en aansluitingen |
| **5. Werkplaats** | Apps installeren | Werkplaats, updatemeldingen | |
| **5b. Talen** | Lychee in elke taal van Raspberry Pi OS | Vertalingen voor shell en eigen apps, wisselen met de systeemtaal | |
| **6. Beta** | Testen met anderen | Image met keuze van bureaublad (§5.3), publieke beta, test op Pi 4 en Pi 5, elke installatievorm op een verse kaart | |

---

## 8. Risico's en open punten

| # | Punt | Aanpak |
|---|---|---|
| 1 | **Afhankelijk van Raspberry Pi OS.** Een update van hun labwc, inlogscherm of instellingen kan ons raken. | Zo min mogelijk van hun bestanden aanpassen; na elke grote Raspberry Pi OS-update testen. |
| 2 | **Bureaubladkeuze bij het inloggen.** Het inlogscherm van Raspberry Pi OS (`pi-greeter`) start altijd het standaardbureaublad van lightdm en negeert de keuze per gebruiker. | De wisselknop zet die standaard (`user-session`) en herstart lightdm, via een klein hulpscript met sudo-regel voor alleen deze twee keuzes. Eventueel later een eigen inlogscherm. |
| 3 | **Sleutelbos bij automatisch inloggen.** Chromium vraagt om de sleutelbos te ontgrendelen. | Uitzoeken in fase 3; ook in het Raspberry Pi-bureaublad bekend gedrag. |
| 4 | **Onderhoud van een eigen shell** | Klein houden: alleen wat in de mock-ups staat. Geen plugin-systeem in versie 1. |
| 5 | **Chromium-theming** via GTK is beperkt | Accepteren; eventueel een eigen Chromium-thema. |
| 6 | **Merk en naam.** "Raspberry Pi" is een merk. | Schrijf "Lychee Desktop voor Raspberry Pi OS", nooit alsof het van Raspberry Pi zelf is. Een image niet "Raspberry Pi OS" noemen. Naam Lychee Desktop nog officieel checken (EUIPO/BOIP). |
| 7 | **Licentie** | Besloten: code en afbeeldingen onder **GPL-3.0-or-later** (`LICENSE`); een aangepaste versie verspreid je onder een eigen naam en logo. |

### Beslissingen

- [x] **labwc + eigen shell op Quickshell (route A)** — 15 december 2026
- [x] **Testmachine:** Raspberry Pi 5 (8 GB) met Raspberry Pi OS, via SSH — 15 december 2026
- [x] **Basis Raspberry Pi OS, bureaublad in plaats van eigen distributie** — 16 december 2026
- [x] **Naam: Lychee Desktop** — 16 december 2026
- [x] **Repository en projectmap heten LycheeDesktop** — 16 december 2026
- [x] **Installeren op elke Raspberry Pi OS (met of zonder bureaublad), Raspberry Pi-bureaublad optioneel en verwijderbaar; image met keuze als einddoel** — 16 december 2026
- [x] **Thema's vóór pakketten** (zichtbaar resultaat eerst; de pakketten nemen de thema's dan meteen mee) — 16 december 2026
- [x] **Eigen apps en shell in alle talen van Raspberry Pi OS, volgend op de systeemtaal** — 16 december 2026
- [ ] Adres van de pakketbron (domeinnaam)
- [ ] Thema's uitbreiden naar 5–6 (later)
- [ ] Minimale eis: **2 GB** of **4 GB** werkgeheugen?
- [x] Licentie: **GPL-3.0-or-later**

---

## Bronnen

- [Trixie, de nieuwe versie van Raspberry Pi OS](https://www.raspberrypi.com/news/trixie-the-new-version-of-raspberry-pi-os/)
- [Raspberry Pi OS stapt over op Wayland en labwc](https://www.tomshardware.com/raspberry-pi/latest-raspberry-pi-os-moves-the-desktop-over-to-wayland)
- [Quickshell](https://quickshell.org/about) · [Debian-pakket](https://tracker.debian.org/pkg/quickshell)
- [rpi-image-gen (GitHub)](https://github.com/raspberrypi/rpi-image-gen)
- [pi-greeter (broncode van het inlogscherm)](https://github.com/raspberrypi-ui/pi-greeter)
- [Debian-wiki: Plasma 6](https://wiki.debian.org/Plasma%206)
