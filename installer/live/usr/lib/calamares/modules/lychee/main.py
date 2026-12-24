"""Lychee's own step in Calamares, after the system has been copied to the disk: it takes
the Wi-Fi networks of the stick along, and runs lychee-installed inside the new system."""
import glob
import locale
import os
import subprocess

import libcalamares

SCRIPT = "/usr/share/lychee-installer/lychee-installed"
NETWORKS = "etc/NetworkManager/system-connections"
STEP = "Making the computer start Lychee"
FAILED = "Lychee could not be made ready to start."
# per language: the name of the step and what is said when it fails
TEXTS = {
    "nl": ("De computer Lychee laten starten",
           "Lychee kon niet startklaar worden gemaakt."),
    "cs": ("Nastavuje se spouštění Lychee",
           "Lychee se nepodařilo připravit ke spuštění."),
    "da": ("Gør computeren klar til at starte Lychee",
           "Lychee kunne ikke gøres klar til start."),
    "de": ("Der Computer wird auf den Start von Lychee eingerichtet",
           "Lychee konnte nicht startklar gemacht werden."),
    "es": ("Preparando el arranque de Lychee",
           "No se pudo preparar Lychee para arrancar."),
    "fi": ("Laitetaan tietokone käynnistämään Lychee",
           "Lycheetä ei voitu tehdä käynnistysvalmiiksi."),
    "fr": ("Préparation du démarrage de Lychee",
           "Impossible de préparer le démarrage de Lychee."),
    "it": ("Preparazione dell'avvio di Lychee",
           "Non è stato possibile preparare l'avvio di Lychee."),
    "nb": ("Gjør datamaskinen klar til å starte Lychee",
           "Lychee kunne ikke gjøres klar til start."),
    "pl": ("Przygotowywanie uruchamiania Lychee",
           "Nie udało się przygotować Lychee do uruchomienia."),
    "pt_BR": ("Preparando a inicialização do Lychee",
              "Não foi possível preparar o Lychee para iniciar."),
    "pt": ("A preparar o arranque do Lychee",
           "Não foi possível preparar o Lychee para arrancar."),
    "sv": ("Gör datorn redo att starta Lychee",
           "Lychee kunde inte göras redo att starta."),
}


def _(text):
    for code in libcalamares.utils.gettext_languages() or []:    # "pt_BR" before "pt"
        code = code.split(".")[0].split("@")[0]
        for name in (code, code.split("_")[0]):
            if name in TEXTS:
                return TEXTS[name][(STEP, FAILED).index(text)]
    return text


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
