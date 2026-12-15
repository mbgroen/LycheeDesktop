# LycheeOS

Een vrolijke, eenvoudige desktop voor de Raspberry Pi 4 en nieuwer, gebaseerd op Debian.

- **Voor thuisgebruikers en beginners:** alles werkt zonder terminal, met een rustig en modern bureaublad.
- **Voor makers en hobbyisten:** Pi Lab maakt GPIO-pinnen, sensoren en de camera begrijpelijk.
- **Fruitig:** kies je kleurthema, zoals Lychee, Blueberry of Kiwi.

> **Status:** vroege ontwikkeling (fase 0a). Lychee Shell draait als eigen bureaublad op een Raspberry Pi met Raspberry Pi OS: bovenbalk, plank, Kompas en snelpaneel.

![LycheeOS in het thema Lychee](docs/screenshots/sessie.png)

## Techniek in het kort

| Laag | Keuze |
|---|---|
| Basis | Debian 13 "trixie" (arm64) + de pakketbron van Raspberry Pi |
| Compositor | labwc (Wayland), net als Raspberry Pi OS |
| Shell | Lychee Shell: eigen QML-ontwerp op [Quickshell](https://quickshell.org/about) |
| Apps | Welkom, Kompas, Instellingen, Pi Lab, Werkplaats (QML + Python) |
| Images | [rpi-image-gen](https://github.com/raspberrypi/rpi-image-gen) |

Meer hierover: [docs/technische-opzet.md](docs/technische-opzet.md).
Zelf testen op een Pi: [docs/testen-op-de-pi.md](docs/testen-op-de-pi.md).
Ontwerp en mock-ups: [LycheeOS — concept en mock-ups](https://claude.ai/artifact/Sxy8yPUpuwjBitMoq8neu1).

## Hoe we werken

Zie [docs/werkwijze.md](docs/werkwijze.md): branches, pull requests en hoe een wijziging op de test-Pi komt.

## Ondersteunde hardware

Raspberry Pi 4, 400, 5, 500, CM4 en CM5. Aanbevolen: 4 GB werkgeheugen of meer.

*LycheeOS is een onafhankelijk project en niet verbonden aan Raspberry Pi Ltd. Raspberry Pi is een handelsmerk van Raspberry Pi Ltd.*
