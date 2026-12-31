pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Translations for the shell. Texts in the code are English; I18n.tr() looks
// them up in i18n/<language>.json, a flat list of "English": "translation".
// The language follows the system (LANGUAGE, LC_ALL, LC_MESSAGES, LANG), so
// Lychee speaks the language chosen in Raspberry Pi OS. Missing texts stay English.
//
//   I18n.tr("Do not disturb")
//   I18n.tr("%1 °C").arg(t)
//   I18n.trn("1 new notification", "%1 new notifications", n)
Singleton {
    id: root

    // "nl_NL.UTF-8" → ["nl_NL", "nl"]; English needs no file
    readonly property var languages: {
        const raw = Quickshell.env("LANGUAGE") || Quickshell.env("LC_ALL") || Quickshell.env("LC_MESSAGES") || Quickshell.env("LANG") || "";
        const out = [];
        for (const part of raw.split(":")) {
            const full = part.split(".")[0].split("@")[0];
            if (!full || full === "C" || full === "POSIX") continue;
            const base = full.split("_")[0];
            for (const l of [full, base]) if (l !== "en" && !l.startsWith("en_") && !out.includes(l)) out.push(l);
            if (base === "en") break;   // English chosen before any other language
        }
        return out;
    }
    readonly property string language: languages.length ? languages[0].split("_")[0] : "en"

    property var table: ({})

    // Read the first file that exists: i18n/nl_NL.json, then i18n/nl.json
    Process {
        running: root.languages.length > 0
        command: ["sh", "-c", 'for f in "$@"; do [ -f "$f" ] && exec cat "$f"; done', "sh"]
            .concat(root.languages.map(l => Quickshell.shellDir + "/i18n/" + l + ".json"))
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text) return;
                try { root.table = JSON.parse(text); } catch (e) { console.warn("i18n:", e); }
            }
        }
    }

    function tr(text) {
        const t = table[text];
        return typeof t === "string" && t !== "" ? t : text;
    }

    // Plural: the file holds the singular as key and the forms as value:
    // [one, many], or [one, a few, many] for Polish and Czech
    function pluralIndex(n) {
        if (language === "ru" || language === "uk") {   // "one" is also 21, 31…
            if (n % 10 === 1 && n % 100 !== 11) return 0;
            return n % 10 >= 2 && n % 10 <= 4 && !(n % 100 >= 12 && n % 100 <= 14) ? 1 : 2;
        }
        if (n === 1) return 0;
        if (language === "pl") return n % 10 >= 2 && n % 10 <= 4 && !(n % 100 >= 12 && n % 100 <= 14) ? 1 : 2;
        if (language === "cs" || language === "sk") return n >= 2 && n <= 4 ? 1 : 2;
        return 1;
    }

    function trn(one, other, n) {
        const t = table[one];
        const forms = Array.isArray(t) && t.length >= 2 ? t : [one, other];
        return forms[Math.min(pluralIndex(n), forms.length - 1)].replace("%1", n);
    }
}
