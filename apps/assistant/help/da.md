# Hjælp til Pit Crew

## Spørge om noget
<!-- pages: chat -->
Skriv dit spørgsmål nederst, og tryk på Enter; Skift+Enter begynder en ny linje. Svaret vises, mens det skrives, og **Stop** afbryder det. Til venstre er dine samtaler. **Ny samtale** (Ctrl+N) begynder en tom; papirkurven sletter en, men filerne i din mappe bliver.

## Tillade noget
<!-- pages: chat -->
Pit Crew kan oprette og ændre filer i din mappe og køre kommandoer der. Det spørger først og viser præcis, hvad det vil gøre.

- **Tillad**: kun denne gang.
- **Tillad altid dette i denne samtale**: det spørger ikke om dette her igen, før du klikker på **Spørg igen**.
- **Afvis**: det sker ikke.

Afvis, hvis du er i tvivl, og spørg Pit Crew, hvad det er til.

## Få en nøgle
<!-- pages: setup -->
Vælg en udbyder, og klik på **Lav en nøgle…**. På hjemmesiden opretter du en konto og en nøgle. Kopiér nøglen, indsæt den i Pit Crew, og klik på **Tjek og gem**. Giv aldrig en nøgle til andre.

- **OpenRouter** er gratis: en konto er nok. Du får omkring 50 spørgsmål om dagen, og én opgave kan bruge flere. Udbyderen kan ændre tallet.
- **Anthropic** og **OpenAI** tager penge for det, du bruger. Et abonnement på deres egen app gælder ikke her.

En gratis model er nogle gange optaget eller langsom; vælg så en anden. Nogle virker kun, når du i privatlivsindstillingerne på OpenRouters hjemmeside tillader, at dine spørgsmål bruges til at forbedre dem.

## Hvad det kan se
<!-- pages: setup -->
Pit Crew ser kun filerne i den mappe, du vælger, ikke dine andre filer, og har ikke selv internet. Det, det læser, sendes til udbyderen. Hold derfor adgangskoder og andres private ting ude af mappen, og gem en kopi af filer, du ikke kan undvære.

## Tilføje en udvidelse
<!-- pages: extensions -->
En udvidelse giver Pit Crew noget nyt, det kan gøre. Klik på **Tilføj en udvidelse**, og indsæt det, som dens websted angiver til andre assistenter: en kommando, en webadresse eller et stykke indstillinger. Udfyld nøglen, hvis den skal bruge en, vælg, hvad den må, og klik på **Tjek og tilføj**. Pit Crew starter den én gang og viser, hvad den kan. Hvis det mislykkes, gemmes intet.

Kontakten slår den til og fra. Klik på en udvidelse for at ændre eller fjerne den. Nogle har først brug for et program: til en kommando, der begynder med `npx`, skal du installere pakken `npm`.

## Tilføje en udvidelsesfil
<!-- pages: extensions -->
Nogle udvidelser er en fil, der ender på `.mcpb`. Dobbeltklik på den i Filer, eller klik på **Tilføj en udvidelse** og så på **Vælg en fil…**. Du ser, hvem der siger at have lavet den, og hvad den kan; ingen har kontrolleret det. Udfyld indstillingerne, og klik på **Tjek og tilføj**. En nyere fil af samme udvidelse erstatter den gamle og beholder dine indstillinger.

Kræver den Node, installerer Pit Crew det med ét klik. Nogle filer er kun til Mac eller Windows; så siger Pit Crew det. Beder en indstilling om en skjult fil, som en nøgle til SSH, så skriv, hvor den ligger, for eksempel `~/.ssh/id_ed25519`: så må udvidelsen kun læse den fil.

## Hvad en udvidelse må
<!-- pages: extensions -->
En udvidelse er et program fra en anden, så den er afskærmet. Den ser kun de mapper, du vælger, og bruger kun netværket, når du tillader det. Dens nøgler er i nøgleringen. Pit Crew spørger, før det bruger en udvidelse; **Tillad altid dette i denne samtale** gælder så for én ting, udvidelsen kan, ikke for dem alle.

En udvidelse med en webadresse kører på en andens computer, og det, Pit Crew spørger om, går dertil. Tilføj derfor kun en udvidelse, du har tillid til.

## I terminalen
<!-- pages: terminal -->
Pit Crew virker også i en terminal, og fra en anden computer over SSH: skriv `pitcrew`. Samtalerne, modellen og udvidelserne er de samme som i vinduet. `pitcrew -c` fortsætter din seneste samtale, og `pitcrew "dit spørgsmål"` spørger om noget med det samme. Nederst står de taster, du kan bruge. På selve Pi'en sætter du ind med **Ctrl+V** eller et højreklik; over SSH med tasterne i dit eget terminalprogram.

Når Pit Crew beder om tilladelse, så tryk på **1** for at tillade det, **2** for altid at tillade det i denne samtale eller **3** for at afvise. Over SSH kan nøgleringen være låst: skriv så adgangskoden til den, som regel den, du logger ind med. Du tilføjer udvidelser i vinduet.
