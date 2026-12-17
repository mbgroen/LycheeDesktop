# Getting started with the Lychee Desktop image

This guide takes you from a new SD card or SSD to the Lychee desktop. There are three ways to reach Setup:

- **With a screen and keyboard:** start the Pi and follow Setup on the screen.
- **Without a screen, with a cable or a Wi-Fi file:** use VNC over your own network.
- **Without a screen or cable:** use the Pi's own Wi-Fi network.

You need:

- a Raspberry Pi 4, 400, 5, 500, CM4 or CM5;
- an SD card or SSD of 16 GB or more.

## 1. Write the image

1. Download the image (`lychee-desktop-….img.zst`) from the newest [release](https://github.com/mbgroen/LycheeDesktop/releases).
2. Open [Raspberry Pi Imager](https://www.raspberrypi.com/software/):
   - **Device:** choose your Pi.
   - **Operating system:** scroll down and choose **Use custom**, then pick the file you downloaded.
   - **Storage:** choose your card.
3. When Imager offers to apply OS customisation settings, choose **No**. Setup asks for all of that on the first start. If you do set a user there, Setup is skipped and the Pi starts at the login screen.
4. Write the card.

## 2. Wi-Fi, if the Pi has no screen and no cable (optional)

The easiest way: give the Pi your Wi-Fi details on the card itself.

1. Take the card out and put it back in. Your computer shows a drive called **bootfs**.
2. On that drive, copy `lychee-wifi-example.txt` and name the copy `lychee-wifi.txt`.
3. Open `lychee-wifi.txt` in a text editor and fill in three lines:

   ```text
   country = NL
   name = My network
   password = my password
   ```

   `country` is the two letters of your country, for example GB, NL, DE or US.
4. Save the file, eject the card and put it in the Pi.

The Pi joins your network when it starts. It then removes the file, because the file holds your password.

## 3. Start the Pi

Put the card in the Pi and plug it in. The first start takes a minute or two longer than usual, because the Pi makes the card as big as it is.

### With a screen

Setup appears on the screen. Go on with step 4.

### Without a screen, on your own network

This works when the Pi has a cable or the Wi-Fi file from step 2.

1. Install a VNC app on your computer, tablet or phone, for example [RealVNC Viewer](https://www.realvnc.com/en/connect/download/viewer/) or TigerVNC.
2. Connect it to **`raspberrypi.local`**. If your network doesn't know that name, look up the Pi's address in your router.
3. VNC asks for no password yet, because nobody has an account on the Pi yet.

### Without a screen and without a network

1. Wait about a minute after the Pi starts. It then opens a Wi-Fi network of its own, called **Lychee-Setup-** followed by four letters or digits.
2. Join that network with your laptop, tablet or phone. The password is **`lychee-setup`**.
   Your device may say that this network has no internet. That is right: stay connected anyway.
3. Open your VNC app and connect to **`10.42.0.1`**.

## 4. Setup

Setup has five steps:

1. **Language:** the language of the whole Pi.
2. **Keyboard and time zone.**
3. **Wi-Fi:** your country and your network.
   If you came in through the Pi's own network, a pink note says so. When you choose your own network here, the Pi's network closes and VNC loses the connection. Put your computer back on your own network and connect VNC to `raspberrypi.local` again. Setup is still where you left it.
4. **Theme:** Lychee, Blueberry, Kiwi, Orange or Plum.
   Without a screen, Setup also asks how big your VNC window is. Choose the size that fits; it changes at once.
5. **You:** your name, user name and password.

When you click **Start**, the Pi makes your account and logs you in. Over VNC, the connection closes once at this point. Connect again: VNC now asks for the user name and password you just chose.

## 5. After Setup

- **Updates:** Updates come through Market. You can also run `sudo apt update && sudo apt full-upgrade`.
- **Text and screen size:** change them in Settings → Appearance and Settings → Screens.
- **Remote access:** VNC and SSH stay on. You can turn them off in Settings → Remote access.
- **The Pi's own network:** this network was only there for Setup. It does not come back.

## If something doesn't work

- **No `Lychee-Setup-…` network after two minutes:** the Pi may have found a network by itself, through a cable or the Wi-Fi file. Try `raspberrypi.local` on your own network.
- **The Wi-Fi file didn't work:** check the network name and password, including capitals. The Pi then opens its own network after a minute, so you can still choose your network in Setup.
- **VNC can't find `raspberrypi.local`:** use the Pi's address from your router instead.
- **Anything else:** please [open an issue](https://github.com/mbgroen/LycheeDesktop/issues) and describe what you saw.
