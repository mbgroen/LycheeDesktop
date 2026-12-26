# Testing on a PC

The PC trial (backlog PC1) runs on a real laptop, so battery, lid and sleep can be tested too. Debian 13 is put on it from a distance: the laptop runs Ubuntu, is reached over SSH and has the netinst disc in its drive.

## Installing Debian from a distance

The laptop restarts once into the Debian installer, which joins Wi-Fi, takes a login over SSH and then waits. Only after `lychee-go erase` does it erase anything; without that it goes back to Ubuntu, so everything up to that point is also a rehearsal. The result is Debian 13 without a desktop. The scripts are in `tools/pc-install/`.

It needs: Ubuntu with UEFI without Secure Boot, one disk with an EFI partition of at least 500 MB, a Wi-Fi network with a WPA2 password that works before anyone logs in, the mains adapter, and your public key in `~/.ssh/authorized_keys` on the laptop.

1. Copy the scripts, from this repository on your own computer:

   ```bash
   scp -r tools/pc-install user@laptop:
   ```

2. On the laptop, make the installer. It asks for the password you want on Debian. The Wi-Fi name and password go from Ubuntu's saved connection straight into the installer on the EFI partition, without being shown; other users of that Ubuntu could read it there, so do not leave it longer than needed. A normal restart still gives Ubuntu.

   ```bash
   sudo sh pc-install/on-laptop.sh prepare
   ```

3. Restart into the installer, once:

   ```bash
   sudo sh pc-install/on-laptop.sh restart
   ```

4. After a few minutes, log in with your key. The installer has its own SSH host key, so do not let it into your list of known computers:

   ```bash
   ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null root@laptop
   ```

   `lychee-go` shows whether it is ready, and on which computer and disk. `reboot -f` goes back to Ubuntu; there, `sudo sh pc-install/on-laptop.sh remove` takes everything away.

5. **This erases the whole disk.** Within 30 minutes, with the model that `lychee-go` showed:

   ```bash
   lychee-go erase "Latitude E6420"
   ```

   Follow it with `tail -f /var/log/syslog`. It restarts by itself into Debian.

6. Log in to Debian with your key and your own user name. When all is well, take the installer away, with the Wi-Fi password in it:

   ```bash
   sudo lychee-online finish
   ```

Debian gets your user (with `sudo`, no root login), your key, the Wi-Fi network, and swap a little larger than the memory. It does not sleep when the lid is closed or nobody uses it, and Wi-Fi does not save power. That is for Debian without a desktop: in a Lychee session Settings → Power and lock decides, and there closing the lid lets it sleep. Choose *Do nothing* there when you want to keep reaching it over the network with the lid closed.

### What brings it back

The installer is on the EFI partition, which is not erased. At `lychee-go erase` it becomes what the computer starts, until Debian has shown that it can be reached.

| What goes wrong | What happens |
|---|---|
| Before the go-ahead: no network or login for 10 minutes, or no go-ahead for 30 | Restart into Ubuntu |
| A question or an error during the install | It stops there; SSH still works |
| No network for 30 minutes during the install | Restart into the installer, reachable again; `lychee-go erase` starts over |
| The power fails or the kernel crashes during the install | The same |
| The installer hangs | The chipset's hardware watchdog restarts it within a few minutes |
| Debian does not start | The next restart gives the installer |
| Debian starts, but is not on the network for 10 minutes | Restart into the installer |

The disc must stay in the drive: the installer reads parts of itself from it. Not covered: a broken disc or drive, a kernel that hangs before its first script runs (switch it off and on), and a Wi-Fi network that is gone.

### The test laptop

Dell Latitude E6420 (Intel i5-2520M, Intel graphics, Wi-Fi Intel 6205, 16 GB, 250 GB SSD, UEFI). Debian 13.8 was put on it this way on 22 December 2026, over Wi-Fi, in eight minutes, and it came back by itself after two restarts. The emergency installer has been taken off it.

It now runs Lychee (below), with Wi-Fi in NetworkManager, and logs in by itself. Two files of the trial are in `/var/backups/lychee-trial`.

### Trying it without a laptop

`tools/pc-install/qemu-test.sh disc.iso EFI` does all of this on a pretend computer in QEMU, with a cable instead of Wi-Fi: going back to the old system, a hanging installer, a power cut halfway, the finished Debian, and a Debian without a network. `EFI` is a copy of `/boot/efi/EFI` of an Ubuntu computer.

## Lychee on the test PC

Copy `tools/pc.env.example` to `tools/pc.env` and fill in the PC (that file is not committed). Then build the packages of your working copy there and install them:

```bash
ON=pc tools/package.sh && ON=pc tools/install-test.sh
```

The second one asks for the sudo password, so run it in a Terminal tab. On a PC that has no Lychee yet, use the installer with the packages that were built: `sudo sh ~/lychee-build/src/packaging/install.sh ~/lychee-build/out/lychee-desktop_….deb`. It moves Wi-Fi to NetworkManager at the next restart, without a way back when you can only reach the PC over that Wi-Fi: be near it.

`tools/pc-settings-test.sh` then tests the system settings for real: it changes each one, looks at the system and puts it back, and follows VNC from the desktop to the login screen and back, also with a viewer that must stay connected. It restarts the desktop of the PC three times and also asks for the sudo password. Afterwards VNC and automatic login are on.

`tools/pc-hardware-test.sh` looks at the hardware: a driver for every graphics, network and sound chip, the firmware packages, 3D, Wi-Fi, Bluetooth and sound (it plays silence), and whether the desktop also starts when the graphics chip does not work (off-screen). It changes nothing and needs no password; with `log` it also looks for missing firmware in the log of the kernel and asks for the sudo password.

### Without a PC

| Script | What it tests |
|---|---|
| `tools/pc-package-test.sh` | On a bare Debian in Docker: what `install.sh` refuses, the package repository for each kind of computer, and a dry run of the install (about a minute). With `real` it installs everything in the container (long) |
| `tools/pcconfig-test.py` | The system settings the Debian way and who VNC lets in, in a pretend system on this Mac |
| `tools/netmove-test.py` | Moving the network to NetworkManager, in a pretend system on this Mac |
| `tools/iso-test.py` | The installer on the USB stick, in a virtual machine: with Secure Boot, with a BIOS, next to another system, copied to a second disk with the app Backup (the copy starts alone and next to the old disk), and with simple graphics. GitHub runs it for every release and for a pull request that changes the installer (Actions → Installer for PCs; its pictures of the screen are downloads of the run) |
| `tools/restart-test.py` | Restarts the stick many times in a row in a virtual machine, after one installation, and looks what a slow restart waits for. Needs Linux with KVM (`docs/technical-design.md` §5.5) |
| `tools/vm-screen.py` | Looks at the screen of a virtual machine through VNC, clicks and types: for trying the ISO by hand |

### Sleep and the lid, by hand

`tools/sleep-test.sh` uses a pretend logind, so real sleep is tried by someone at the laptop: asleep it cannot be reached over the network.

1. Open an app. Choose *Turn off…* → *Sleep* in the quick panel. The screen goes dark and the power light blinks or goes out.
2. Press the power button briefly. The lock screen is the first thing you see, never the desktop, and nothing asks to shut down.
3. Unlock, close the lid, wait ten seconds and open it: the same.
4. Connect a monitor and close the lid: the monitor goes on with all windows. Open it: the laptop's screen is back.
5. Close the lid again and unplug the monitor: it sleeps after about ten seconds.
6. In Settings → Power and lock, set the power button to *Sleep* and press it. After waking, Wi-Fi and sound work.

`ON=pc tools/sleep-real.sh start` writes down what happens meanwhile (the lock screen, the lid, the screens, Wi-Fi, sound) and `… show` shows it. When nobody is at the laptop, `… alarm` sets the alarm clock of the computer and lets Lychee put it to sleep for 90 seconds (sudo: Terminal tab). If it does not wake, someone must go there.

**Results on the Dell Latitude E6420**

| What | Result |
|---|---|
| Sleep and wake by the alarm clock, started over SSH through Lychee's own way to sleep (24 December 2026, with the code of 31751ed, PC7; `Sleep.qml`, `LockScreen.qml` and `lock.qml` are those of 1.14.0) | Works, tried once. The lock screen covered the desktop before it slept and until the password was typed. 87 seconds in deep sleep (S3), Wi-Fi back 5 seconds after waking. The sound output is there and plays without an error (silence, nobody listened). The kernel reports the screen on; a VNC viewer was connected |
| Steps 1 to 6 above: quick panel, power button, lid, another screen, what is seen first, sound that can be heard | Not tried yet: someone must be at the laptop |

The kernel log says `xHC error in resume … Reinit` for the USB 3 chip: it starts that chip again by itself. USB devices after waking were not tried.

### External screens, by hand

`tools/screens-test.sh` uses pretend screens. They have no maker, size or list of resolutions, so real monitors are tried by someone at the laptop.

1. Connect a monitor. Within two seconds the desktop goes on there, to the right of the laptop; the top bar and Dock stay on the laptop. Text has a normal size on both.
2. In Settings → Screens, drag the monitor to the left, make it the main screen and unplug it. Everything is on the laptop, windows too. Plug it in again: it is as you arranged it. Also after logging out and in, and on another connector or through a dock.
3. Connect another monitor or a television: it gets an arrangement of its own, and the first one still has yours.
4. Choose another resolution and wait: after 15 seconds the old one is back. Choose it again and press *Keep*.
5. Press **Super+P** (or the screen key) four times: mirrored, only the monitor, only the laptop, side by side. In *only the monitor*, unplug it: the laptop's screen comes on.
6. With the monitor connected, close the lid and open it, and unplug the monitor with the lid closed (*Sleep and the lid*, steps 4 and 5).
7. Lock the screen and plug the monitor in and out: both stay locked and the password works.
8. Log out, close the lid with the monitor connected: the login screen comes on the monitor.

### Keys and touchpad, by hand

`tools/keys-test.sh` uses a pretend keyboard, so the real keys and the touchpad are tried by someone at the laptop.

1. Press the keys for brightness, louder, softer and mute. A small picture shows above the Dock and the screen or sound changes, one step per press.
2. Play music in Music, then press play/pause, next and previous (where the keyboard has them).
3. Press the flight mode key or move the wireless switch: Wi-Fi goes off, and on again the second time.
4. Lock the screen: brightness and volume still work.
5. Tap with one and two fingers, scroll with two fingers, tap and drag a window.
6. In Settings → Mouse and keyboard, change the scrolling direction, right-click and tap to click; each works at once. With a mouse plugged in, *Off while a mouse is plugged in* stops the touchpad.

### The off-screen tests in Docker

When the test computers are in use, the off-screen tests also run in a container on this Mac: `tools/docker.sh start`, then for example `ON=docker tools/sleep-test.sh` or `ON=docker tools/power-test.sh`. `DOCKER_PORT=2223` before both gives a container of your own when another session uses the first. It has no systemd, sudo or graphics chip, so it does not replace a test on a real computer.

### The tools on a PC

With `ON=pc` the tools for the test Pi work on the PC of `tools/pc.env`:

```bash
ON=pc tools/to-pi.sh
ON=pc tools/settings-nav-test.sh
```

Not for a PC: `boot.sh`, `prepare-pi.sh`, `login-session.sh install`, `overlay-test.sh`, `overlay-restart-test.sh`, `copy-test.sh` and `apps-test.sh`.
