# AirPlay speakers

Lychee Desktop can play its sound on AirPlay speakers in your network: an Apple TV, a HomePod, a Mac, an AirPort Express, and many receivers and speakers of other makes (Yamaha, Denon, Sonos and more). Everything the Pi plays can go there, from Music, the web browser (Apple Music, Spotify) or any other app.

## Turning it on

1. Open the quick panel (the icons at the top right) and click **Sound · …**, or click the speaker button in Music's player bar.
2. Turn on **AirPlay speakers**. After a few seconds the AirPlay speakers in your network appear in the list.
3. Click the speaker you want. The sound goes there, about 2 seconds later; AirPlay always waits a little before it plays.

The quick panel and Music use the same setting, so both always show the same speaker. The volume slider in either place sets the **speaker's own volume**: an Apple TV, Mac or receiver turns its own volume up or down. There is one volume, not one on the Pi and another on the speaker.

## Macs and Apple TVs: allow the Pi

A Mac or Apple TV only lets in AirPlay from devices signed in to your own Apple account, unless you change that once. The Pi uses the older AirPlay protocol, like most AirPlay software for Linux, and that protocol cannot sign in with an Apple account. So the device has to allow devices that are not yours.

**On a Mac:** System Settings › General › AirDrop & Handoff › **AirPlay Receiver** must be on. Under **Allow AirPlay for**, choose **Anyone on the same network** or **Everyone**. "Current User" does not work with the Pi. If the Pi is still refused with "Anyone on the same network", choose "Everyone".

**On an Apple TV:** Settings › AirPlay and HomeKit › **Allow Access**: choose **Everyone** or **Anyone on the same network**, not "Only people sharing this home".

When a Mac or Apple TV refuses the Pi, Music shows it in the list of speakers ("Does not allow this Pi") and, when you choose it, says which setting to change. Music only asks the speaker you choose; the other speakers hear nothing from the Pi.

## A password

You can keep a password on a Mac or Apple TV (**Require password**). The first time you choose such a speaker in Music, it asks for the password. Music checks it with the speaker, and the Pi keeps it in `~/.config/lychee/airplay-passwords`, a file only you can read. You only type it once; after that it just plays. When you change the password on the speaker, Music asks for the new one.

## The music never jumps to another speaker

When the speaker Music plays on goes away (switched off, out of range, AirPlay turned off) or refuses the Pi, Music stops. It never moves the music on its own to another speaker, which might be in a room where someone sleeps. To play elsewhere, choose that speaker yourself.

## When you hear nothing

- **The speaker says it does not allow the Pi:** change the setting above on the Mac or Apple TV.
- **Nothing in the list:** check that AirPlay speakers is on, and that the Pi and the speaker are in the same network. Avahi (`avahi-daemon`) must be running on the Pi; it comes with Lychee Desktop.
- **Very quiet:** turn the volume up in Music or the quick panel; that is the speaker's own volume.
