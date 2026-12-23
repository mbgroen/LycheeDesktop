"""Lychee's own step in Calamares, after the system has been copied to the disk: it takes
the Wi-Fi networks of the stick along, and runs lychee-installed inside the new system."""
import glob
import locale
import os
import subprocess

import libcalamares

SCRIPT = "/usr/share/lychee-installer/lychee-installed"
NETWORKS = "etc/NetworkManager/system-connections"
DUTCH = {
    "Making the computer start Lychee": "De computer Lychee laten starten",
    "Lychee could not be made ready to start.": "Lychee kon niet startklaar worden gemaakt.",
}


def _(text):
    languages = libcalamares.utils.gettext_languages()
    return DUTCH[text] if languages and languages[0].startswith("nl") else text


def pretty_name():
    return _("Making the computer start Lychee")


def copy_networks(root):
    """Wi-Fi that was set up on the stick, for everyone: its person is not on the new system."""
    for path in glob.glob(f"/{NETWORKS}/*.nmconnection"):
        with open(path) as f:
            lines = [line for line in f if not line.startswith("permissions=")]
        target = os.path.join(root, NETWORKS, os.path.basename(path))
        with open(os.open(target, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f:
            f.writelines(lines)


def language():
    """The language chosen in the installer ("nl", "pt_BR"), as the name of a locale: nl_NL.UTF-8."""
    chosen = (libcalamares.globalstorage.value("localeConf") or {}).get("LANG") or "en_US"
    return locale.normalize(chosen.split(".")[0]).split(".")[0].split("@")[0] + ".UTF-8"


def run():
    storage = libcalamares.globalstorage
    root = storage.value("rootMountPoint")
    try:
        copy_networks(root)
    except OSError as error:        # Setup can ask for the network
        libcalamares.utils.warning(f"The Wi-Fi networks were not copied: {error}")

    command = ["chroot", root, "/usr/bin/env", "-i", "PATH=/usr/sbin:/usr/bin:/sbin:/bin", "HOME=/root", "LANG=C.UTF-8",
               "sh", SCRIPT, language()]
    if storage.value("firmwareType") == "efi":
        command.append("efi")
    else:
        command += ["bios", (storage.value("bootLoader") or {}).get("installPath") or ""]
    done = subprocess.run(command, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    for line in done.stdout.splitlines():
        libcalamares.utils.debug(f"lychee-installed: {line}")
    if done.returncode:
        return _("Lychee could not be made ready to start."), "\n".join(done.stdout.splitlines()[-12:])
    return None
