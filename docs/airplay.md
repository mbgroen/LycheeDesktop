# AirPlay speakers

Lychee Desktop can play its sound on AirPlay speakers in your network: AV receivers and speakers with AirPlay (Yamaha, Denon, Marantz, Pioneer, Onkyo and more) and an AirPort Express. Everything the Pi plays can go there, from Music, the web browser (Apple Music, Spotify) or any other app.

**Not yet: Macs, Apple TVs and HomePods.** These only accept AirPlay 2, with a one-time pairing that the Pi's AirPlay part (PipeWire) cannot do. They refuse the Pi whatever their settings say, also with "Everyone" allowed. Music and the quick panel leave them out of their lists: the speaker list only shows the AirPlay 1 speakers that can play. Was such a speaker chosen before? Then the sound goes back to a speaker that can play. AirPlay 2 is on the [roadmap](technical-design.md#7-roadmap).

## Turning it on

1. Click the speaker button in Music's player bar, or open the quick panel (the icons at the top right) and click the arrow next to the volume.
2. Turn on **AirPlay speakers**. After a few seconds the AirPlay speakers in your network appear in the list.
3. Click the speaker you want. The sound goes there about 2 seconds later; AirPlay always waits a little before it plays. A receiver may switch itself on and change to its AirPlay input.

Settings → Sound has the same switch and list. Music, the quick panel and Settings use the same setting, so they show the same speaker. The volume slider in any of them sets the **speaker's own volume**: the receiver turns its own volume up or down. There is one volume, not one on the Pi and another on the speaker.

A speaker that plays for the first time starts at a calm 30%, and the Pi remembers the volume of every speaker. Until a speaker has played since you logged in, the slider is dimmed, as its volume is not known yet.

**The knob on a Yamaha with MusicCast** works together with the slider: turn it while the Pi plays, and the slider follows within about a second. When the playing starts, the softest of the two counts, so a Yamaha never jumps up. The Pi asks the Yamaha for its volume over the network, and only the one you play on. The slider is full at 121 of the 161 steps of the Yamaha, as that is the loudest AirPlay goes; the knob can go further.

Other receivers follow when they show titles and tell their volume over AirPlay; not all do. To be safe, such a receiver that turned louder is only believed after you have changed its volume from the Pi twice.

## A password

Some speakers can be set to ask for an AirPlay password. The first time you choose such a speaker in Music, it asks for the password. Music checks it with the speaker, and the Pi keeps it in `~/.config/lychee/airplay-passwords`, a file only you can read. You only type it once; after that it just plays. When you change the password on the speaker, Music asks for the new one.

## Title and artist on the receiver

A receiver with a display that takes titles over AirPlay shows what plays: the title, the artist and, for a song, how far it is. Nothing needs to be turned on. It works for Music and for every other app that tells the desktop what it plays, such as the web browser, so the title of a video can show there too. When several play, it is the one that started last.

- **Only the title, no artist:** some displays show one line at a time. Look for a button such as *Display* or *Info* on the receiver or its remote.
- **Nothing shows:** not every receiver takes titles. Some stations send no titles; then the name of the station shows.
- **No cover:** Lychee does not send pictures.

## The music never jumps to another speaker

When the sound gets stuck while the speaker is still there, Music starts the same station or song again on that speaker, by itself, within about ten seconds.

When the speaker Music plays on goes away (switched off, out of range, AirPlay turned off) or refuses the Pi, Music stops. It never moves the music on its own to another speaker, which might be in a room where someone sleeps. To play elsewhere, choose that speaker yourself. Music only contacts the speaker you choose; the others hear nothing from the Pi.

## When you hear nothing

- **The speaker is not in the list:** check that AirPlay speakers is on, and that the Pi and the speaker are in the same network. Avahi (`avahi-daemon`) must be running on the Pi; it comes with Lychee Desktop. A Mac, Apple TV or HomePod is left out on purpose (see above).
- **Music says the speaker does not allow this Pi:** the speaker only lets in certain devices. Look in its settings (or its app) for who may use AirPlay, and allow everyone in the network.
- **Silent after pausing for a while:** this can take a second or two longer than usual. PipeWire sometimes forgets to tell the speaker to start; Lychee notices that and does it again.
- **A receiver was switched on after the Pi:** it plays at once. Its titles, and for a Yamaha the knob, can come later: the Pi adds those when nothing has played for half a minute, so that the music never stops for it.
- **Very quiet:** turn the volume up in Music or the quick panel; that is the speaker's own volume.
- **The receiver plays something else:** switch it to its AirPlay or network input.
