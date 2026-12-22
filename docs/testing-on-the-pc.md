# Testing on a PC

The PC trial (backlog PC1) runs on a real laptop, so battery, lid and sleep can be tested too. Debian 13 is put on it from a distance: the laptop runs Ubuntu, is reached over SSH and has the netinst disc in its drive.

## Rehearsal: can the installer be reached?

Before anything is wiped, the laptop restarts once into the Debian installer, joins Wi-Fi, accepts a login and goes back to Ubuntu. Nothing is partitioned or installed. The scripts are in `tools/pc-rehearsal/`.

It needs: UEFI without Secure Boot, GRUB, a Wi-Fi network with a WPA2 password that works before anyone logs in, the mains adapter, and your public key in `~/.ssh/authorized_keys` on the laptop.

1. Copy the scripts, from this repository on your own computer:

   ```bash
   scp -r tools/pc-rehearsal user@laptop:
   ```

2. On the laptop, make the installer. It reads the Wi-Fi name and password from Ubuntu's saved connection into a file only root can read, and adds a GRUB entry. A normal restart still gives Ubuntu.

   ```bash
   sudo sh pc-rehearsal/on-laptop.sh prepare
   ```

3. Restart into the installer, once:

   ```bash
   sudo sh pc-rehearsal/on-laptop.sh restart
   ```

4. After a few minutes, log in with your key. The installer has its own SSH host key, so do not let it into your list of known computers:

   ```bash
   ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null root@laptop
   ```

   Look around (`ip addr`, `grep lychee /var/log/syslog`) and go back with `reboot -f`. Do not start the installer's menu.

5. Back in Ubuntu, take it all away, including the file with the Wi-Fi password:

   ```bash
   sudo sh pc-rehearsal/on-laptop.sh remove
   ```

Done on the test laptop (Dell Latitude E6420) on 22 December 2026: the installer joined Wi-Fi, took the key login, reached the Debian mirror with the disk read-only, and `reboot -f` brought Ubuntu back. The hardware watchdog is there.

### What brings it back

| What goes wrong | What happens |
|---|---|
| No Wi-Fi, a question nobody can answer, no login possible | Restart after 10 minutes |
| Nothing goes wrong but nobody comes | Restart after 30 minutes |
| The installer hangs | The chipset's hardware watchdog restarts it within a minute |
| The kernel crashes | Restart after 30 seconds (`panic=30`) |
| Anything else | The entry is used once: switching off and on gives Ubuntu |

Disks are kept read-only, and reaching the installer's disk step restarts the computer. Not covered: a kernel that hangs before the installer's first script runs; then only the power button helps.

### Trying it without a laptop

`tools/pc-rehearsal/qemu-test.sh user@laptop disc.iso` builds the installer on the laptop with no password in it and runs it in QEMU with a cable instead of Wi-Fi: the login, the read-only disk, the watchdog and the restart without a network.
