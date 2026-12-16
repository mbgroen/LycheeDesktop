# Lychee Desktop

Een vrolijk, eenvoudig bureaublad voor **Raspberry Pi OS**, op de Raspberry Pi 4 en nieuwer. Je installeert het naast het gewone Raspberry Pi-bureaublad en wisselt met één knop.

- **Voor thuisgebruikers en beginners:** alles werkt zonder terminal, met een rustig en modern bureaublad.
- **Voor makers en hobbyisten:** Pi Lab maakt GPIO-pinnen, sensoren en de camera begrijpelijk.
- **Fruitig:** kies je kleurthema, zoals Lychee, Blueberry of Kiwi.

> **Status:** vroege ontwikkeling. Fase 0a is klaar: Lychee Desktop draait als eigen bureaublad op een Raspberry Pi met Raspberry Pi OS, met bovenbalk, plank, Kompas, snelpaneel en meldingen. Volgende stap: installeren met `apt`.

![Lychee Desktop in het thema Lychee](docs/screenshots/sessie.png)

## Techniek in het kort

| Laag | Keuze |
|---|---|
| Basis | Raspberry Pi OS (trixie, 64-bit) |
| Compositor | labwc (Wayland), uit Raspberry Pi OS |
| Shell | Lychee Shell: eigen QML-ontwerp op [Quickshell](https://quickshell.org/about) |
| Apps | Welkom, Instellingen, Pi Lab, Werkplaats (QML + Python) |
| Installeren | Debian-pakketten uit een eigen pakketbron (in voorbereiding) |

Meer hierover: [docs/technische-opzet.md](docs/technische-opzet.md).
Zelf testen op een Pi: [docs/testen-op-de-pi.md](docs/testen-op-de-pi.md).
Ontwerp en mock-ups: [concept en mock-ups](https://claude.ai/artifact/Sxy8yPUpuwjBitMoq8neu1).

## Hoe we werken

Zie [docs/werkwijze.md](docs/werkwijze.md): branches, pull requests en hoe een wijziging op de test-Pi komt.

## Ondersteunde hardware

Raspberry Pi 4, 400, 5, 500, CM4 en CM5. Aanbevolen: 4 GB werkgeheugen of meer.

*Lychee Desktop is een onafhankelijk project en niet verbonden aan Raspberry Pi Ltd. Raspberry Pi is een handelsmerk van Raspberry Pi Ltd.*
