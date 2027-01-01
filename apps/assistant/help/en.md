# Pit Crew help

## Asking something
<!-- pages: chat -->
Type your question at the bottom and press Enter; Shift+Enter starts a new line. The answer appears while it is being written, and **Stop** ends it. Your conversations are on the left. **New conversation** (Ctrl+N) starts an empty one; the bin throws one away, but the files in your folder stay.

## Allowing something
<!-- pages: chat -->
Pit Crew can make and change files in your folder and run commands there. It asks first and shows exactly what it wants to do.

- **Allow**: only this time.
- **Always allow this in this conversation**: it does not ask this again here, until you click **Ask again**.
- **Refuse**: it does not happen.

When in doubt, refuse, and ask Pit Crew what it is for.

## Getting a key
<!-- pages: setup -->
Choose a provider and click **Make a key…**. On the website you make an account and a key. Copy the key, paste it in Pit Crew and click **Check and save**. Never give a key to someone else.

- **OpenRouter** is free: an account is enough. You get about 50 questions a day, and one task can take several. The provider can change that number.
- **Anthropic** and **OpenAI** ask money for what you use. A subscription to their own app does not count for this.

A free model is sometimes busy or slow; then choose another one. Some only work when you allow, in the privacy settings on the website of OpenRouter, that your questions are used to improve them.

## What it can see
<!-- pages: setup -->
Pit Crew only sees the files in the folder you choose, not your other files, and it has no internet itself. What it reads is sent to the provider. So keep passwords and private things of others out of that folder, and keep a copy of files you cannot miss.

## Adding an extension
<!-- pages: extensions -->
An extension gives Pit Crew something new it can do. Click **Add an extension** and paste what its website gives for other assistants: a command, a web address or a piece of settings. Fill in its key if it needs one, choose what it may do and click **Check and add**. Pit Crew starts it once and shows what it can do. If that fails, nothing is kept.

The switch turns it on and off. Click an extension to change or remove it. Some need a program first: for a command that begins with `npx`, install the package `npm`.

## Adding an extension file
<!-- pages: extensions -->
Some extensions are a file that ends in `.mcpb`. Double-click it in Files, or click **Add an extension** and then **Choose a file…**. You see who says to have made it and what it can do; nobody has checked that. Fill in its settings and click **Check and add**. A newer file of the same extension takes the place of the old one and keeps your settings.

If it needs Node, Pit Crew installs that with one click. Some files are only for a Mac or Windows; then Pit Crew says so. When a setting asks for a hidden file, such as a key for SSH, type where it is, for example `~/.ssh/id_ed25519`: then the extension may read only that file.

## What an extension may do
<!-- pages: extensions -->
An extension is a program of someone else, so it is shut in. It only sees the folders you choose, and only uses the network when you allow it. Its keys are in the keyring. Pit Crew asks before it uses an extension; **Always allow this in this conversation** then counts for one thing the extension can do, not for all of them.

An extension with a web address works on the computer of someone else, and what Pit Crew asks goes there. So only add an extension that you trust.

## In the terminal
<!-- pages: terminal -->
Pit Crew also works in a terminal, and from another computer over SSH: type `pitcrew`. The conversations, the model and the extensions are the same as in the window. `pitcrew -c` goes on with your last conversation, and `pitcrew "your question"` asks something at once. The keys you can use are at the bottom. On the Pi itself you paste with **Ctrl+V** or a right-click; over SSH, with the keys of your own terminal program.

When Pit Crew asks for permission, press **1** to allow it, **2** to always allow it in this conversation or **3** to refuse. Over SSH the keyring can be locked: then type its password, usually the one you log in with. You add extensions in the window.
