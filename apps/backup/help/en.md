# Backup help

## My files
<!-- pages: home -->
These are your documents, pictures, music and the settings of your apps (your home folder). Connect a USB stick or disk, click it under **Step 1: choose a disk** and click **Back up now**. The backup goes into the folder *Lychee backup*; what else is on the drive stays. **Choose another disk…** picks another disk.

- Files you removed are also removed from the backup. Temporary files and the Wastebasket are skipped.
- **Restore…** brings files back. Newer files on the computer are kept, and nothing is removed.
- **Eject** the drive before you take it out.
- A second disk that is built into the computer can be chosen too. Mind: if the computer breaks or is stolen, that backup is lost as well.

## The whole computer
<!-- pages: system -->
This copies everything to another disk that the computer can start from: the system, your apps and the files of everybody. Use it to move to a larger or faster disk, or to have a spare one.

- Choose the disk. Its maker, its size and what is on it now help you to pick the right one. **Everything on it is erased**, so you are asked for your password.
- A disk that is too small, or that the system uses, cannot be chosen.
- You can go on working while it copies. When you stop it, the disk cannot be used to start from.
- *Raspberry Pi*: the copy can be on an SSD, a USB drive or a memory card. Choose what it tries first in Settings → Startup and speed.
- *PC or laptop*: choose the disk in the start menu of the computer itself, often with F12, F11, F8 or Esc. The copy changes nothing in the start order of the computer.
- The old and the new disk can stay connected together.

## One computer or two
- **This computer**: the copy is exactly the same, also its name, its SSH keys and its VPN connections. That is right for moving and for a spare disk. Do not use both at the same time.
- **A second one**: the copy gets a new identity on the network and new SSH keys. VPN connections are kept but do not start by themselves, since a key often works for one computer at a time. Give the second computer another name in Settings → Wi-Fi and network.

The firewall is the same in both. When the computer forgets changes at every restart (Settings → Startup and speed), turn that off before you copy.

## What cannot be copied
Backup looks at this before anything is erased. On a PC it cannot copy a system

- that starts with an old BIOS instead of UEFI;
- on an encrypted disk, or a disk divided with LVM or RAID;
- that shares its disk with other partitions, such as Windows, or has its home folders on a partition of their own.

Swap space becomes a file in the copy. The system on the USB stick or DVD of the installer cannot be copied either: install it first.
