# The installer on a USB stick

What makes Lychee Desktop start from a USB stick on a PC and install itself. `tools/build-iso.sh` builds the ISO from it; how it works is in the [technical design](../docs/technical-design.md#55-installer-on-a-usb-stick).

| Folder | What |
|---|---|
| `calamares/` | The settings of Calamares, the program that installs: its pages, how it divides a disk, its look |
| `live/` | Files that are only on the stick, in their places: the installer's icon and starter, and its own step in Calamares. `lychee-installed` takes them off the installed computer |
| `boot/` | The menu when the computer starts from the stick; its look is in [`boot/`](../boot) of the repository |
| `i18n/` | The sentences of Calamares that it has no translation for, in the languages of Lychee (Qt's translation files; `tools/installer-pages-test.sh` shows some) |
| `repaint/` | Changes the fixed colours and icons of Calamares while the ISO is built |
| `packages.list` | Packages of the stick, next to Lychee itself |
| `look.py` | Makes the colours and pictures of the installer from the themes of Lychee |
