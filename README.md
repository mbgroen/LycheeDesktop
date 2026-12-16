# Lychee Desktop

A cheerful, simple desktop for **Raspberry Pi OS Lite**, on the Raspberry Pi 4 and newer. It is the desktop of the Pi: it brings its own apps and settings, and does not sit next to the Raspberry Pi desktop.

- **For home users and beginners:** everything works without a terminal, on a calm and modern desktop.
- **For makers and hobbyists:** Pi Lab makes GPIO pins, interfaces and sensors easy to understand, with starter projects.
- **Fruity:** pick your colour theme, like Lychee, Blueberry or Kiwi.

> **Status:** early development. Lychee Desktop runs as the desktop of Raspberry Pi OS Lite, with a top bar, shelf, Compass, quick panel, notifications, Pi Lab and Settings, and installs with `apt`. The interface follows the language of Raspberry Pi OS: English and Dutch so far, more languages are welcome (see [Languages](docs/technical-design.md#37-languages)).

![Lychee Desktop in the Lychee theme](docs/screenshots/session.png)

## Installing

On a Raspberry Pi with a fresh Raspberry Pi OS Lite (trixie, 64-bit):

```bash
curl -fsSL https://mbgroen.github.io/LycheeDesktop/install.sh | sudo sh
```

Restart the Pi and it starts in Lychee Desktop. Updates come with `sudo apt update && sudo apt upgrade`. The installer refuses a Pi that already has the Raspberry Pi desktop; a ready-made image follows later.

## Technology in short

| Layer | Choice |
|---|---|
| Base | Raspberry Pi OS Lite (trixie, 64-bit) |
| Compositor | labwc (Wayland), from Raspberry Pi OS |
| Shell | Lychee Shell: our own QML design on [Quickshell](https://quickshell.org/about) |
| Apps | Pi Lab, Settings, Market and a login screen of our own; Setup later (QML + Python) |
| Installing | Debian package `lychee-desktop` from our own package repository |

More about this: [docs/technical-design.md](docs/technical-design.md).
Testing on a Pi yourself: [docs/testing-on-the-pi.md](docs/testing-on-the-pi.md).
Design and mock-ups: [concept and mock-ups](https://claude.ai/artifact/Sxy8yPUpuwjBitMoq8neu1).

## How we work

See [docs/workflow.md](docs/workflow.md): branches, pull requests and how a change gets to the test Pi.

## Supported hardware

Raspberry Pi 4, 400, 5, 500, CM4 and CM5. Recommended: 4 GB of memory or more.

## Licence

Lychee Desktop is free software: you may use, change and share it under the terms of the [GNU General Public License](LICENSE), version 3 or (at your option) any later version. That applies to the code and to the images, such as wallpapers, logo and icons.

The name **Lychee Desktop** and the logo belong to this project. If you share a changed version, please give it a name and logo of its own, so nobody mistakes it for this project.

*Lychee Desktop is an independent project and not affiliated with Raspberry Pi Ltd. Raspberry Pi is a trademark of Raspberry Pi Ltd.*
