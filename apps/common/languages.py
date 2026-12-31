"""The language of the system and the translations of the running app. No Qt."""
import json
import os
import sys
from pathlib import Path

COMMON = Path(__file__).resolve().parent
APP_DIR = Path(sys.argv[0]).resolve().parent

# Texts in the code are English. i18n/<language>.json holds the translations,
# as "English": "translation" (a plural: ["singular", "plural"]). The shared
# texts are in common/i18n, each app has its own i18n folder too. The language
# follows the system (LANGUAGE, LC_ALL, LC_MESSAGES, LANG); qsTr() in QML and
# _() in Python use the same list.

def system_languages():
    raw = (os.environ.get("LANGUAGE") or os.environ.get("LC_ALL")
           or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "")
    out = []
    for part in raw.split(":"):
        full = part.split(".")[0].split("@")[0]
        if not full or full in ("C", "POSIX"):
            continue
        short = full.split("_")[0]
        if short == "en":
            break   # English chosen before any other language
        for lang in (full, short):
            if lang not in out:
                out.append(lang)
    return out


def plural_index(language, n):
    """Which of a translation's plural forms goes with n. Polish, Czech, Slovak,
    Russian and Ukrainian have three (one, a few, many), the other languages
    two. In Russian and Ukrainian "one" is also 21, 31…"""
    if language in ("ru", "uk"):
        if n % 10 == 1 and n % 100 != 11:
            return 0
        return 1 if 2 <= n % 10 <= 4 and not 12 <= n % 100 <= 14 else 2
    if n == 1:
        return 0
    if language == "pl":
        return 1 if 2 <= n % 10 <= 4 and not 12 <= n % 100 <= 14 else 2
    if language in ("cs", "sk"):
        return 1 if 2 <= n <= 4 else 2
    return 1


def load_translations():
    """The texts of the first language of the system that has any, and which
    language that is."""
    for lang in system_languages():
        table = {}
        for folder in (COMMON / "i18n", APP_DIR / "i18n"):
            try:
                table.update(json.loads((folder / (lang + ".json")).read_text()))
            except (OSError, ValueError):
                continue
        if table:
            return table, lang.split("_")[0]
    return {}, "en"


TRANSLATIONS, TRANSLATED_TO = load_translations()


def _(text):
    t = TRANSLATIONS.get(text)
    return t if isinstance(t, str) and t else text
