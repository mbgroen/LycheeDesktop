"""What can go wrong, in words, for the window and the terminal."""
from languages import _
from words import shown


def problem_text(code, detail=""):
    """What went wrong, in words. detail: the words of goose or the provider."""
    text = {
        "no-goose": _("The package lychee-goose is not installed. Pit Crew needs it."),
        "no-bubblewrap": _("The package bubblewrap is not installed. Without it Pit Crew cannot be shut in, so it does not start."),
        "not-running": _("Pit Crew stopped unexpectedly. Ask your question again."),
        "late": _("Pit Crew does not answer. Close the window and try again."),
        "no-keyring": _("There is no keyring to keep your key in, so it was not saved."),
        "locked": _("The keyring is locked. Try again and type the password of your keyring."),
        "no-key": _("There is no key yet."),
        "key-refused": _("The provider does not accept this key. Check that you copied all of it."),
        "no-credit": _("There is no credit left on your account with the provider."),
        "no-model": _("This key cannot use the chosen model. Choose another one."),
        "privacy": _("This free model only works when you allow it in the privacy settings on the website of OpenRouter. Or choose another model."),
        "day-limit": _("The free questions of today are used up. You can go on tomorrow, or choose another provider."),
        "too-many": _("The provider gets too many questions from your account. Wait a minute and try again."),
        "provider-down": _("The provider has a problem at the moment. Try again later."),
        "no-connection": _("The provider cannot be reached. Check your internet connection."),
        "folder-missing": _("The chosen folder is not there any more. Choose another one."),
        "folder-home": _("Not your whole home folder: your settings and keys are in it too. Choose a folder inside it."),
        "folder-closed": _("You may not write in this folder. Choose another one."),
        "folder-system": _("This folder belongs to the system. Choose one in your home folder or on a drive."),
        "folder-hidden": _("This is a hidden folder, with settings of programs. Choose another one."),
        "no-pictures": _("This model cannot look at pictures. Choose another one in the options of this conversation."),
        "net-missing": _("The package passt is not installed. Without it Pit Crew cannot use the internet."),
        "file-gone": _("This file is not there any more, or it cannot be read."),
        "file-folder": _("This is a folder. Add the files in it, or choose it as the folder of Pit Crew."),
        "file-closed": _("You may not read this file yourself, so Pit Crew cannot either."),
        "file-private": _("Pit Crew does not get files of the system or of its keyring. Copy the file to a folder of your own first."),
        "file-link": _("This is a link to a file in another place. Add that file itself."),
        "file-large": _("This file is too large. At most 100 MB is possible."),
        "file-many": _("You can add at most 10 files to one question."),
    }.get(code) or extension_text(code, detail)
    if text is None:
        return _("It did not work: %s") % (detail or code)
    return text


def extension_text(code, detail=""):
    """What is wrong with an extension, in words; None for another kind of problem."""
    return {
        "ext-empty": _("Type a command or a web address first."),
        "ext-unclear": _("Pit Crew does not understand this. Give a command, a web address or a piece of settings (JSON)."),
        "ext-more": _("There is more than one extension in this text. Add them one at a time."),
        "ext-program": _("The program %s is not on this Pi. Install it first.") % shown(detail),
        "ext-key": _("Fill in %s first.") % shown(detail),
        "ext-network": _("The package passt is not installed. Without it an extension cannot use the network."),
        "ext-inside": _("The program of this extension is in the folder of Pit Crew, so Pit Crew could change it. Move it to another folder."),
        "ext-offline": _("This extension needs the internet, and that is off in this conversation."),
        "ext-ended": _("The extension stopped by itself."),
        "ext-late": _("The extension does not answer."),
        "web-address": _("This web address cannot be used."),
        "web-open": _("This address begins with http, so others could read along. On the internet it must begin with https."),
        "web-none": _("The address cannot be reached. Check the address and your internet connection."),
        "web-key": _("The website does not accept the key, or it wants you to sign in there. Pit Crew cannot do that yet."),
        "web-other": _("This address does not answer as an extension."),
        "mcpb-broken": _("This file cannot be read as an extension. Download it again."),
        "mcpb-large": _("This file is too large."),
        "mcpb-platform": _("This extension is only for %s, so it does not work on a Pi.") % shown(detail),
        "mcpb-other": _("The program in this file is made for another kind of computer."),
        "mcpb-secret": _("This extension puts a key where other programs can read it, so Pit Crew does not start it."),
        "mcpb-space": _("There is not enough space for this extension."),
        "mcpb-version": _("This extension needs %s, and this Pi has another version.") % shown(detail),
        "mcpb-gone": _("The files of this extension are gone. Add it again."),
        "mcpb-number": _("This number cannot be used: %s") % shown(detail),
    }.get(code)
