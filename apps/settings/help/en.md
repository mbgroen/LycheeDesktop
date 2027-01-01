# Settings help

## Finding your way
Settings starts with the overview: this Pi, what needs attention (such as updates, or a disk that is almost full), and how your network, sound and appearance are set now. Click one of those to change it.

![The overview of Settings](images/overview.png)

- **Type what you are looking for** in *Search settings*, for example "wifi" or "password". Enter opens the first result. The search field is above the list on every page.
- Compass (**Super+Space**) finds these pages too: type the word there and open the page at once.
- Click a page to open it. All the groups stay on the left, and the open one shows its pages.
- **Overview**, at the top of the list, takes you back to where you started.

With the keyboard: the arrow keys choose a page, Enter opens it, **Alt+Left** goes back, **Ctrl+F** searches and **F1** opens this help. The **?** button opens the help about the page you are on.

## Appearance
<!-- pages: appearance -->
- **Light or dark**: *Automatic* is dark from sunset to sunrise. The place is the city of your time zone; a time zone without a city is dark from 20:00 to 7:00.
- **Theme**: colours the top bar, the Dock, windows and apps, with a wallpaper to match.
- **Text size** and **Background**: the landscape of the theme, or your own picture from the Pictures folder.
- **Dock**: *Put back the standard apps* undoes your changes to the Dock. To add or remove an app, right-click it in the Dock.
- **Wastebasket**: choose whether it shows in the Dock or on the desktop. Files always shows it.

![The Appearance page](images/appearance.png)

## Your own themes
**Change the colours…** (on the page Appearance) makes a theme of your own from the one you have now:

1. Start with the **theme colour**: slide *Colour*, *Strength* and *Lightness*, or type a colour code such as `#B8304F`. All other colours move along.
2. Not right yet? Click another dot and change that colour too. It then no longer moves along. *Day* and *Night* show both landscapes.
3. Type a name and choose **Save as my theme**. The theme shows next to the built-in ones and is used at once. To change it later, choose *Change the colours…* again and keep the name.

![Changing the colours of a theme](images/theme-editor.png)

What the colours are for:

- **Theme colour**: buttons and what is chosen. White text has to be readable on it.
- **Dark shade** and **light shade**: coloured text, and the quiet background behind it.
- **Sky**, **sun** and **hills**: the landscape by day. At night, in dark mode, it has its own colours, with a moon.

The cross on the picture of your theme removes it.

**Share a theme**: *Save the theme to a file* makes a theme file that you can give to someone. **Add a theme** adds such a file. It holds only a name and colours, so trying one is safe.

## Screens
<!-- pages: screens -->
Choose the **resolution**, the **size of text and buttons** and the **rotation** of each screen. With two screens, drag them to where they stand on your desk, choose the **main screen** (with the top bar and Dock), or **mirror** them so both show the same, for example for a projector.

A screen you plug in works at once, next to the others and with text of a fitting size (★). What you change is **remembered for these screens**: at home, at work and with a projector it can be different. After a change you are asked whether the picture is good; without an answer it goes back after 15 seconds.

**Super+P**, or the key with a screen, switches between the screens side by side, the same on every screen, only the other screen and only the Pi's own. **Arrange automatically** starts afresh.

On a Raspberry Pi 4, **4K at 60 pictures a second** makes a 4K screen on the first HDMI connector smoother.

## Wi-Fi and network
<!-- pages: network -->
Under **Wi-Fi networks nearby** you choose a network: click it and type its password. A lock means that it needs a password; for a network that is *known*, the Pi still has it. The **quick panel** at the top right of the screen shows the same networks. Below them are:

- the **name** of the Pi, and its **address**, with a code you can scan with your phone;
- the Wi-Fi networks the Pi knows: the first one in the list that is nearby is used; you can forget them, or join a **hidden network**;
- the **Wi-Fi country**;
- **Wi-Fi saves power**: turn this off when the Wi-Fi drops out;
- a **fixed address**, for a Pi that works as a server. With a wrong address you can only reach the Pi again with a screen and keyboard.
- an **address of its own**, for a cable straight to another computer, and a **proxy server**, when your school or company asks for one.

## VPN
<!-- pages: vpn -->
With a VPN this Pi goes to the internet through the server of a VPN provider, or reaches the network of your work or home from elsewhere. One can be connected at a time.

Download the file of your provider (WireGuard, `.conf`, or OpenVPN, `.ovpn`) and click **Choose a file…**. Does it come with separate certificates? Keep them in the same folder. After adding it, click **Connect**; a shield in the top bar shows that it is on. With WireGuard you can also fill in everything **By hand…**.

- Commands in the file are never run; Settings says which ones it left out.
- Your keys and password are stored so that only the system can read them. You can delete the file afterwards.
- When all traffic goes through the VPN, nothing goes around it while it is connected. If the connection is lost, your traffic goes the ordinary way again.
- With OpenVPN you choose whether all traffic goes through it, or only that for the network of the VPN.
- What you turned on in **Remote access** can also be reached through the VPN. The firewall stops the rest.

## Online accounts
<!-- pages: accounts -->
Sign in once, and **Mail** and **Calendar** use the account. Choose the kind under **Add an account**:

- **Google**: you sign in in your browser. Settings never sees your password.
- **iCloud**: mail and calendar together, with an app-specific password. Make one at account.apple.com, under Sign-In and Security. The password of your Apple Account does not work.
- **Nextcloud**: the calendars, with an app password from Settings → Security in your Nextcloud.
- **Other mail** and **Other calendar**: any provider with IMAP or CalDAV. The mail servers are found by themselves; for that only the part after the @ goes to the list of Thunderbird. Not found? Use **Servers by hand…**.

The password is tried first, and only over a secure connection. It is kept in the keyring of this Pi, not in a file. For an account with both you can choose **Use it in Mail** and **Use it in Calendar**.

Changed your password? Click **New password…**. Removing an account takes it off this Pi; your mail and appointments stay with the provider.

Microsoft (Outlook, Hotmail) is not there: Microsoft wants a sign-in that Mail does not have. Read that mail in the browser. Contacts and files of an account are not used.

## Mail: unread mail and settings
**Not read yet** is a mail in bold letters with a coloured line in front. A mail counts as read once you open it. To keep it for later, click it with the right mouse button and choose **Mark as Unread**.

The settings are in Mail itself: click the button with the three lines and then **Preferences**.

- **Automatically select next message** is off here. When it is on, Mail opens the newest mail by itself, and that one then counts as read.
- **Display conversation preview** shows the first words of every mail in the list.
- **Watch for new mail when closed** also tells you about new mail when the window is closed. Mail then keeps running and uses some memory.
- **Accounts**, in the same menu, has your signature and how much old mail is downloaded.

**Are the pictures in a mail not shown?** That is on purpose: loading them tells the sender that you read the mail. Click **Show** if you trust the sender.

## Access from outside
<!-- pages: access -->
- **SSH** and **VNC**: use this Pi from another computer, with a terminal or with the whole desktop.
- **Share folders**: open a folder of this Pi on a Mac or PC. First choose a **password for sharing** (another one than your login password), then **Choose a folder…** and whether others may only look or also change files.

On a Mac the Pi shows in the Finder under *Network*; on Windows, type `\\` and the name of the Pi in the address bar of Explorer.

**Does VNC no longer connect, or does your VNC app say that this is another Pi?** That app may still remember the Pi from before a new installation or a new name. Remove the Pi from its list and connect to the name on the page **Network**. If you changed nothing, do not accept the warning.

**Copying and pasting over VNC** works both ways, when your VNC app shares its clipboard. If nothing arrives, look for *clipboard* in the settings of that app. Some older apps only pass on Western European letters, and no emoji.

![The Remote access page](images/access.png)

## Firewall
<!-- pages: firewall -->
On the page *Access from outside*.

The **firewall** stops other computers from connecting to this one. What you turn on in **Remote access** (SSH, VNC, shared folders) stays reachable, and so do printers and speakers. A server that you installed yourself cannot be reached while the firewall is on. Did you set up a firewall of your own? Then it stays as it is, and the switch does not work.

## Sound
<!-- pages: sound -->
Choose where sound comes out and which microphone is used, set the volume, the balance between left and right, and the volume of each app while it plays. **Alert sound** plays when a notification arrives.

![The Sound page](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**To add a device**, put it in pairing mode (see its manual) and click **Pair** next to it. If it asks for a code, the question shows at the top right of the screen.

For a device you already have you can connect or disconnect it, give it another name, or **Forget** it. To use a forgotten device again, pair it again.

## Mouse and keyboard
<!-- pages: input -->
Set how fast the pointer moves and how quickly you must double-click, choose natural scrolling (as on a phone) and swap the buttons for left-handed use. For the keyboard: how soon and how fast a held key repeats. The keyboard **layout** is under *Language and time*.

When there is a **touchpad**, it has its own speed and scrolling: tap to click (two fingers: right-click), tap and drag, how you right-click when you press it down, ignoring it while you type, and turning it off while a mouse is plugged in. Scroll with two fingers. Pinching to zoom works in apps that support it, such as the browser; swiping with three or four fingers to switch windows is not possible.

**Keys for brightness, sound and media** on a keyboard work by themselves and show a short picture of what changed. The media keys control what is playing, such as Music or a video in the browser. The flight-mode key turns Wi-Fi and Bluetooth off and on again.

**Copy and paste** works the same everywhere: select text and press **Ctrl+C** to copy, **Ctrl+X** to cut and **Ctrl+V** to paste, or right-click for a menu (with the keyboard: the Menu key or Shift+F10). In the terminal it is **Ctrl+Shift+C** and **Ctrl+Shift+V**. What you copied stays when you close the program it came from, until you copy something else or log out. A password cannot be copied out of its field, and what a password manager copies is not kept.

## Keyboard shortcuts
<!-- pages: shortcuts -->
On the page *Mouse and keyboard*.

Click a shortcut and press the new keys. **Esc** cancels and **Backspace** turns the shortcut off. Use Super, Ctrl or Alt together with another key. Under **Start an app** you give an app its own shortcut.

Some handy ones: **Super+Space** opens Compass, **Super+D** shows the desktop, **Super+L** locks the screen.

## Printers
<!-- pages: printers -->
Printers on your network or on USB are found by themselves. Click **Add a printer…**, then **Add** next to yours. Here you also print a **test page**, make a printer the **default**, see its ink and cancel print jobs.

Not in the list? Check that the printer is on, and connected with USB or to the same network as the Pi.

## Default apps
<!-- pages: defaults -->
Choose which app opens web pages, mail, music, video, pictures and text. Under **One file type** you can choose another app for one kind of file. RTF files open in LibreOffice Writer when it is installed, and otherwise in **Text editor**.

Below that you choose what happens **when you plug in a drive**: a notification, opening it in Files, or nothing. The drives themselves are in the app **Drives**: opening, ejecting, renaming and formatting.

## Notifications
<!-- pages: notifications -->
- **Do not disturb**: no pop-ups and no sound. Messages wait in the quick panel at the top right.
- **Show on the lock screen**: anyone who sees the screen can then read the app and title.
- **Apps**: turn off the notifications of one app. An app appears here after its first notification.
- **Numbers in the Dock**: an icon shows how many new notifications its app has, until you open the app or the quick panel. Mail shows its unread mails, as Mail last saw them. There are no numbers with *Do not disturb*, or for an app that is turned off here.

## People
<!-- pages: users -->
Add people, remove them, change names and passwords, and put people in **groups** that give them extra rights. To change anything, an administrator first clicks **Unlock** with their own password. An *administrator* can change the whole Pi; a *standard user* can use it, but not change its settings.

## Login
<!-- pages: system -->
On the page *People*.

Change your **password**, and choose whether the Pi asks for it when it starts. *Ask for the password anyway* starts the Pi by itself, but with the lock screen.

Does somebody else want to use the Pi for a while? Lock the screen and choose **Switch person** at the bottom right. Your programs stay open and nobody else can get at them; music plays on until somebody else has logged in. On the login screen, choose your own name to go on where you were. Before the Pi restarts or turns off, it says who is still logged in.

Do you watch with **VNC**? Then the connection ends when the other person logs in. Connect again with the user name and password of whoever is on the screen.

## Power and lock
<!-- pages: power -->
Choose after how long the screen turns off, when your password is asked, and what the **power button** does. Holding the button down for a few seconds always switches the Pi off. **Super+L** locks the screen at once.

A Pi without a monitor, used over VNC, has nothing to turn off: its screen stays on and still locks at the chosen time.

With **Completely off after shutting down** the Pi uses almost no power when it is off. Do not use it with an add-on board that needs power all the time.

## Accessibility
<!-- pages: accessibility -->
Makes the Pi easier to see, hear and type on.

- **Seeing**: high contrast, larger text, a larger pointer, and a magnifier: hold **Super** (the Windows key) and scroll. **Less motion** turns animations off.
- **Listening**: the screen reader Orca reads aloud what you reach with Tab and the arrow keys. It is installed the first time you turn it on.
- **Typing**: an on-screen keyboard; *sticky keys* let you press Shift, Ctrl or Alt before the other key instead of together; *slow keys* count a key only when you hold it a moment. **Always with a touch screen** brings the keyboard by itself.

## About this Pi
<!-- pages: about -->
The model of your Pi, its memory and the versions of the system and Lychee Desktop. **Open Market** takes you to the updates, for the system and the apps.

## Language and time
<!-- pages: region -->
Choose the **language** for menus, dates and numbers, the **keyboard**, the **time zone** and the Wi-Fi country. The date and time are set in the calendar under the clock.

**Clock** is 24-hour (14:30) or 12-hour (2:30 PM), and **First day of the week** is Monday, Saturday or Sunday. *Automatic* does what your language does. Both work at once: in the top bar, the calendar and on the lock and login screen. GNOME Calendar follows the 12 or 24 hours too, but starts its week as your language does.

## Startup and speed
<!-- pages: boot -->
For what happens when the Pi starts:

- start to the desktop or to a text screen, with a picture or with text;
- **Keep the logs after a restart**, to find out why the Pi crashed;
- **Started from**: the drive the Pi runs from now;
- **Try first**: whether the Pi first tries the SD card, the SSD or a USB drive;
- updating the **bootloader**, the Pi's own start program;
- a faster processor (only with good cooling), and extra hardware such as a sound card, infrared receiver or clock module.

Most changes work after a restart.

## Performance
<!-- pages: performance -->
On the page *Startup and speed*.

See the temperature, give USB devices more power on a Pi 5 (only with the official 27 W power supply or one of 5 A), or set up a case fan.

**Forget changes at restart** brings the Pi back to how it was at every restart, for example in a classroom. Everything you save after turning it on is lost at the next restart, also documents and photos in your home folder. Files on a USB drive stay. Turn it off on the same page; that takes a restart too.

## Advanced
<!-- pages: advanced risky -->
What only a few people need. Leave a setting as it is when you do not know what it does.

The first part is harmless: logging in over a serial cable, the names of network adapters, starting or installing over the network, and an old television. **Start from the network** only does something when no drive has a system on it.

Under **Can do harm** a mistake can cost you the system, so each setting says what can go wrong and asks once more. Make a backup first.

- **Reset the bootloader** helps when the Pi starts badly after a change to its start program.
- **Test versions (beta)** gives updates that are not finished. You cannot simply go back to the old versions.
- **Administrator without a password** lets every program change the whole Pi. Turning it on takes your password; turning it off does not.
