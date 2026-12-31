# Drives help

## What you see
<!-- pages: drives -->
On the left are the disks of this Pi. **Connected drives** are the USB drives, sticks and memory cards that you can take out or format. **In this Pi** are the disks that are built in or that the system uses. A built-in disk that the system does not use can be opened, renamed and formatted too; you may be asked for your password, and it cannot be ejected. A disk the system uses can only be looked at.

On the right, at the top, you see how much room is free, with the buttons **Open**, **Rename…**, **Eject**, **Check** and **Format…**. When there is more than one thing on a drive, each part has a line of its own. **Details** shows the technical things: the model, the device, the file system, the folder and how the disk is divided.

- **Open** shows the files.
- **Eject** writes the last files and makes the drive safe to take out. Always do this first.
- **Connect again** brings back a drive that you ejected and that is still in the Pi.
- An encrypted drive opens with its password: choose **Open…**.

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

## A drive with a password
Turn on **Encrypt with a password** when you format. Without the password nobody can then read what you keep on the drive, also when you lose it. **If you forget the password, your files are lost**: nobody can recover it.

When you connect the drive, choose **Open…** and type the password. **Lock** closes it again, and so does ejecting.

- Such a drive uses ext4 and opens only on Linux, such as this Pi, not on Windows or a Mac.
- Opening takes up to 1 GB of memory. On a Pi with little memory it may not work with a drive that was made on a bigger Pi.

## Writing an image to a card
**Write an image…** puts an image on a card or stick, such as a system for a Raspberry Pi that you downloaded. **This erases everything on the whole drive**. Drives first looks whether the file is good and fits, and only then asks. You type your password, and after writing everything is read again and compared.

When you stop halfway, the drive cannot be used until you write an image again or format it.

- It works with .img and .iso, also packed as .xz, .zst, .gz, .bz2 or .zip.
- Do you want to set a name, a password or Wi-Fi beforehand? Raspberry Pi Imager can do that.

## Dividing a drive into partitions
A partition is a part of a drive that acts as a drive of its own. Choose a drive: the picture shows all its partitions and its empty space, from its beginning to its end. Click a block; below it is what you can do with it. What is for the whole drive is under **Whole drive**.

- **New partition…** makes one in empty space. The others stay as they are.
- **Remove…** erases one partition with everything on it, after a question.
- **Change size…** makes an ext4 partition bigger or smaller; your files stay. It can only become bigger when there is empty space right behind it. Copy important files to another drive first.

The Pi cannot change the size of exFAT, FAT32, NTFS and encrypted partitions. Copy the files then, remove the partition and make a new one.

## The health of a disk
Many disks keep an eye on themselves (SMART). When a disk tells something, you see it under **Details**, after **Health**. If it says that it may fail soon, that is shown at the top: copy your files to another disk at once, for example with the app Backup. Sticks, memory cards and some USB cases tell nothing; then there is no such line.

## When you plug in a drive
A notification, opening the folder at once, or nothing: you choose that in Settings, on the page **Default apps**. The button **When you plug in a drive…** at the bottom left brings you there.
