# Installing Lychee Desktop on a PC

This guide puts Lychee Desktop on a PC or laptop with a USB stick. You can try it from the stick first: nothing on the computer changes until you install. This is a beta.

You need:

- a PC or laptop with a 64-bit Intel or AMD processor, 2 GB of memory (4 GB is better) and 20 GB of free disk space;
- a USB stick of 4 GB or more. **Everything on it is erased**;
- a backup of what you want to keep on the computer. No network is needed.

## 1. Make the USB stick

1. Download the installer (`lychee-setup.iso`) from the newest [release](https://github.com/mbgroen/LycheeDesktop/releases).
2. Write it to the stick with [balenaEtcher](https://etcher.balena.io/) (Windows, Mac, Linux), or with Raspberry Pi Imager (**Use custom**; choose **No** when it offers settings). Copying the file to the stick does not work.

A Mac or Windows may say afterwards that it cannot read the stick. That is right: choose **Eject**, not *Format*.

## 2. Start from the stick

1. Put the stick in the computer and turn it on.
2. Press the key for the start menu of your computer at once, a few times, and choose the USB stick:

   | Make | Key |
   |---|---|
   | Dell, Lenovo | F12 |
   | HP | F9 (or Esc) |
   | Acer | F12 |
   | Asus | Esc or F8 |
   | MSI | F11 |

3. In the menu of the stick, choose **Try or install Lychee Desktop**. Does the screen stay black? Start again and choose **Simple graphics, if the screen stays black**: slower, but it works on more computers. The installed computer then starts that way too.

Secure Boot can stay on.

A virtual machine can start from `lychee-setup.iso` itself, as a DVD; so can a computer, from a DVD you burn it on.

## 3. Try it

The desktop opens, with the installer in front. Close the installer to look around first: check that Wi-Fi (in the quick panel), sound and the touchpad work. What you change is forgotten when you turn the computer off. **Install Lychee** on the desktop opens the installer again.

A Wi-Fi network that you join here goes along to the installed computer.

## 4. Install

1. Choose your language and click **Next**.
2. Choose where Lychee comes:
   - **Erase disk**: everything on that disk is erased, and Lychee is the only system.
   - **Install alongside**: Lychee comes next to the system that is there, such as Windows. Click the part of the disk that may become smaller, and drag to divide the space. When the computer starts, a menu lets you choose.
   - **Replace a partition**: one part of the disk is erased and used for Lychee.

   With more than one disk, look at the name and size at the top: that is the disk that changes.
3. Check the summary and click **Install**. From here the disk is changed.
4. After a few minutes it is ready. Click **Done** to restart, and take the stick out when the screen goes black. Without the mark at **Restart now**, you stay on the desktop of the stick.

Next to Windows: first turn off *Fast startup* and, when it is on, BitLocker (*Device encryption*) in Windows, or its part cannot be made smaller. This has not been tried yet with a real Windows.

## 5. Setup

On its first start the computer shows **Setup**: your language (the one of the installer is filled in), keyboard, time zone, Wi-Fi, theme, and your name and password. Then you log in, and Lychee is ready. Updates come in Market.

## When something does not work

- **The start menu of the computer itself** (F12 and the like) calls Lychee *debian*. That is right: Secure Boot needs that name.
- **The computer does not start from the stick.** Look in the settings of the computer (often F2 or Del while it starts) whether starting from USB is allowed. Write the stick again; the menu of the stick has **Check the installer for errors**.
- **No Wi-Fi.** A few older Broadcom chips need a driver that is not on the stick. Use a cable or another Wi-Fi stick. Installing works without a network.
- **The installer does not see the disk.** Some PCs have their disks in *RAID* or *Intel RST* mode. Set it to *AHCI* in the settings of the computer. An installed Windows may then not start any more.
- **Not offered:** encrypting the disk, and dividing it by hand. For those, install Debian 13 without a desktop with [Debian's own installer](https://www.debian.org/distrib/) and then [add Lychee](../README.md#on-a-pc-beta).
