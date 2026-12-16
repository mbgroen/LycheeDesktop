# Lychee Desktop

Een vrolijk, eenvoudig bureaublad voor **Raspberry Pi OS**, op de Raspberry Pi 4 en nieuwer. Je installeert het naast het gewone Raspberry Pi-bureaublad en wisselt met één knop.

- **Voor thuisgebruikers en beginners:** alles werkt zonder terminal, met een rustig en modern bureaublad.
- **Voor makers en hobbyisten:** Pi Lab maakt GPIO-pinnen, sensoren en de camera begrijpelijk.
- **Fruitig:** kies je kleurthema, zoals Lychee, Blueberry of Kiwi.

> **Status:** vroege ontwikkeling. Lychee Desktop draait als eigen bureaublad op Raspberry Pi OS, met bovenbalk, plank, Kompas, snelpaneel, meldingen en Pi Lab, en is te installeren met `apt`.

## Installeren

Op een Raspberry Pi met Raspberry Pi OS trixie:

```bash
curl -fsSL https://mbgroen.github.io/LycheeDesktop/installeer.sh | sudo sh
```

Daarna kies je Lychee Desktop op het inlogscherm, of in het menu: *Voorkeuren → Wissel naar Lychee Desktop*. Updates komen mee met `sudo apt update && sudo apt upgrade`.

![Lychee Desktop in het thema Lychee](docs/screenshots/sessie.png)

## Techniek in het kort

| Laag | Keuze |
|---|---|
| Basis | Raspberry Pi OS (trixie, 64-bit) |
| Compositor | labwc (Wayland), uit Raspberry Pi OS |
| Shell | Lychee Shell: eigen QML-ontwerp op [Quickshell](https://quickshell.org/about) |
| Apps | Welkom, Instellingen, Pi Lab, Werkplaats (QML + Python) |
| Installeren | Debian-pakket `lychee-desktop` uit een eigen pakketbron |

Meer hierover: [docs/technische-opzet.md](docs/technische-opzet.md).
Zelf testen op een Pi: [docs/testen-op-de-pi.md](docs/testen-op-de-pi.md).
Ontwerp en mock-ups: [concept en mock-ups](https://claude.ai/artifact/Sxy8yPUpuwjBitMoq8neu1).

## Hoe we werken

Zie [docs/werkwijze.md](docs/werkwijze.md): branches, pull requests en hoe een wijziging op de test-Pi komt.

## Ondersteunde hardware

Raspberry Pi 4, 400, 5, 500, CM4 en CM5. Aanbevolen: 4 GB werkgeheugen of meer.

## Licentie

Lychee Desktop is vrije software: je mag het gebruiken, aanpassen en verder verspreiden onder de voorwaarden van de [GNU General Public License](LICENSE), versie 3 of (naar keuze) een latere versie. Dat geldt voor de code én voor de afbeeldingen, zoals achtergronden, logo en iconen.

De naam **Lychee Desktop** en het logo horen bij dit project. Verspreid je een aangepaste versie, geef die dan een eigen naam en logo, zodat niemand denkt dat het dit project is.

*Lychee Desktop is een onafhankelijk project en niet verbonden aan Raspberry Pi Ltd. Raspberry Pi is een handelsmerk van Raspberry Pi Ltd.*
