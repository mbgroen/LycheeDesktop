# Market help

## Finding and installing apps
<!-- pages: picks all internet office graphics media education programming games tools -->
Market is where you get software for your Pi. **Recommended** is a short list of good apps; the groups on the left show the rest, and *Search apps…* finds an app by name or by what it does.

![Market with the recommended apps](images/recommended.png)

Click an app to read about it, then **Install**. **Open** starts an app you have installed. Installing needs an internet connection.

At the top of **Recommended** is the **App of the week**: a different one every week. The button on a card installs or opens an app straight away.

You can choose the next app right away: Market does everything one after another. An app whose turn has not come yet says **Waiting**; click that to take it out again. The line at the bottom says what is being done and how many wait; click it for the list, at the top of **Installed**. You can close Market: it goes on, and a notification comes when everything is done. If one does not work, the rest goes on and that app says why. Removing and updating go in the queue too; a package from a file asks for your password and can start when the queue is finished.

## Removing an app
<!-- pages: installed lychee -->
Under **Installed** are the apps you added with Market, also those from a file. Open one and click **Remove**, then **Really remove?** to confirm. Each one says where it came from: a source of software, such as Debian or Raspberry Pi, or a file.

Under **From Lychee** are the apps of Lychee Desktop itself that you can do without: Photos, Music, Camera Studio, Pi Lab and Pit Crew. Did you remove one, or turn it off in Setup? Install it again here. That needs an internet connection. Your own files stay.

## Installing a package from a file
<!-- pages: file -->
Some makers offer their app as a file that ends in **.deb**. Double-click it in Files, or choose **From a file** in Market and then **Choose a file…**.

Market first shows what is in it: the name, the version, who made it, and what else is installed or removed. Then type your password and click **Install**.

- A package can change everything on your Pi, and Debian and Lychee have not checked it. Only install packages from makers you trust.
- On a website, choose the file for **arm64**. A file for **amd64** is for an ordinary PC.
- Removing it: open it under **Installed**, or choose the file again. A package without a place in the menu is there too, under its own name.

## Apps from Flathub
**Flathub** is a large collection of apps, many straight from their makers and newer than those of Debian. Turn on **Show apps from Flathub** to see them between the other apps, with *Flathub* and their size on the card. As long as you do not, and install none of them, nothing of it is fetched.

- The switch is under **Software sources**, which shows when **Advanced** is on.
- When Debian and Flathub both have an app, it is there once. Open it and choose under **Which version**. The one of Debian is chosen first and is often smaller; the one of Flathub is often newer. The two do not share their settings.
- The first app also brings parts that apps from Flathub share, often 1 GB. Market says beforehand how much it is, and whether there is room for it.
- Open an app to see whether Flathub has checked who made it, and what it may use, such as your files or the internet.
- The apps are only for you, not for other people on this Pi, and need no password.
- When you remove one, its settings stay, unless you choose otherwise. Shared parts that no other app needs can go too.

## 3D printing with OrcaSlicer
**OrcaSlicer** turns a 3D model into a file that your printer understands. It comes from Flathub, so you find it once **Show apps from Flathub** is on; then it is also among the recommended apps.

1. The first time, it asks something about SSL certificates: choose **Yes**. Then choose your region, your printer (for example *Bambu Lab*) and your filament. You do not need the *Bambu Network plug-in*.
2. Double-click an STL, 3MF or STEP file in Files, and click **Slice plate**.
3. Click the arrow next to **Print plate**, choose **Export plate sliced file** and click the button. Save the file on a USB stick. Put it in the printer and choose the file on the printer's screen.

- A printer of Bambu Lab reads a stick with FAT32 or exFAT. The app Drives can format a stick that way.
- Sending straight from a Pi to a printer of Bambu Lab is not possible: Bambu Lab wants that to go through Bambu Connect, which does not exist for Linux yet (January 2027). Use the stick, or open the file on a computer with Bambu Studio.

## Updates
<!-- pages: updates -->
Everything that can be updated is here in one place: your apps, the system, Lychee Desktop and the **bootloader** (the Pi's own start program).

![The Updates page](images/updates.png)

- **Update all** installs everything.
- **Install updates automatically** does it every day in the background. The bootloader is only updated when you choose *Update all*.
- Sometimes Market asks you to **restart the Pi** to finish.
- When the Pi forgets changes at every restart (Settings → Startup and speed), updates wait until you turn that off.

## All packages
<!-- pages: packages -->
For those who want it: turn on **Advanced** at the bottom left to search every package, also the ones that are not apps, such as libraries and tools for the terminal. You do not need this for everyday use.

## Software sources
<!-- pages: sources -->
Under **Advanced** too, **Software sources** shows where software and updates come from. The ones Lychee needs say **Required**; the others you can turn off.

**Options**, at Debian and Raspberry Pi, turns parts of those sources on or off: additional software, updates in between, test updates and source code. Each one says what it is for. With **Source code** on, `apt source name` in the Terminal fetches the source code of a package. What every Pi needs is always on.

Some makers have a source of their own, so their app gets updates too:

1. Look on the maker's website for how to install it on **Debian**, and copy the lines for the terminal.
2. Choose **Add a source…**, paste them and click **Check**. Market only reads them and runs nothing.
3. Market shows whose source it is and how many packages it has. Type your password and click **Add**. Then install the app by its name.

- Whoever runs a source can change everything on your Pi, also with every later update. Only add sources of makers you trust.
- **Remove** takes away a source you added here. What you installed from it stays, but gets no more updates.
