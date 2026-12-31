# Drives help

## What you see
<!-- pages: drives -->
On the left are the disks of this Pi. **Connected drives** are the USB drives, sticks and memory cards that you can take out or format. **In this Pi** are the disks that are built in or that the system uses. A built-in disk that the system does not use can be opened, renamed and formatted too; you may be asked for your password, and it cannot be ejected. A disk the system uses can only be looked at.

On the right, at the top, you see how much room is free, with the buttons **Open**, **Rename…**, **Eject**, **Check** and **Format…**. When there is more than one thing on a drive, each part has a line of its own. **Details** shows the technical things: the model, the device, the file system, the folder and how the disk is divided.

- **Open** shows the files.
- **Eject** writes the last files and makes the drive safe to take out. Always do this first.
- An encrypted drive opens in Files, with its password.

## Changing the name
**Rename…** gives a drive another name. The files on it stay. The drive is closed for a moment, so first close files that are open on it.

A name can have 11 characters with FAT32 and exFAT, and 16 with ext4; with FAT32 it is always in capitals.

## Checking and repairing
**Check** looks for errors on a drive, for example when files do not open any more, or after the drive was taken out without ejecting it. Nothing on the drive changes. It is closed for a moment, so first close files that are open on it. A large drive can take many minutes.

When there are errors, you can choose **Repair…**. That does change the drive, and damaged files can get lost: copy your files to another drive first, if you can still open them.

- **exFAT**, **FAT32** and **ext4** can be checked and repaired.
- **NTFS** belongs to Windows: only Windows can check it properly.

## Formatting
**Format…** makes a drive empty and ready for use. **This erases everything on the whole drive** and cannot be undone, so check the maker, the size and the names on it first.

- **exFAT** works on Windows, Mac and Linux: the best choice for most drives.
- **FAT32** also works on old devices, but not with files larger than 4 GB.
- **ext4** is only for Linux: the best for a drive that stays connected to this Pi.

## The health of a disk
Many disks keep an eye on themselves (SMART). When a disk tells something, you see it under **Details**, after **Health**. If it says that it may fail soon, that is shown at the top: copy your files to another disk at once, for example with the app Backup. Sticks, memory cards and some USB cases tell nothing; then there is no such line.

## When you plug in a drive
A notification, opening the folder at once, or nothing: you choose that in Settings, on the page **Default apps**. The button **When you plug in a drive…** at the bottom left brings you there.
