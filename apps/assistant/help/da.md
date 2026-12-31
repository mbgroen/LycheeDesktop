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

## Hvad en udvidelse må
<!-- pages: extensions -->
En udvidelse er et program fra en anden, så den er afskærmet. Den ser kun de mapper, du vælger, og bruger kun netværket, når du tillader det. Dens nøgler er i nøgleringen. Pit Crew spørger, før det bruger en udvidelse; **Tillad altid dette i denne samtale** gælder så for én ting, udvidelsen kan, ikke for dem alle.

En udvidelse med en webadresse kører på en andens computer, og det, Pit Crew spørger om, går dertil. Tilføj derfor kun en udvidelse, du har tillid til.
