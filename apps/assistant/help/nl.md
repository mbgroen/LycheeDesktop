# Hulp bij Pit Crew

## Iets vragen
<!-- pages: chat -->
Typ je vraag onderaan en druk op Enter; Shift+Enter begint een nieuwe regel. Het antwoord verschijnt terwijl het wordt geschreven, en met **Stop** breek je het af. Links staan je gesprekken. **Nieuw gesprek** (Ctrl+N) begint een leeg gesprek; de prullenbak gooit er een weg, maar de bestanden in je map blijven staan.

## Iets toestaan
<!-- pages: chat -->
Pit Crew kan bestanden in je map maken en wijzigen en daar opdrachten uitvoeren. Het vraagt het eerst en laat precies zien wat het wil doen.

- **Toestaan**: alleen deze keer.
- **Dit in dit gesprek altijd toestaan**: het vraagt dit hier niet meer, tot je op **Weer vragen** klikt.
- **Weigeren**: het gebeurt niet.

Weiger bij twijfel, en vraag Pit Crew waar het voor is.

## Een sleutel krijgen
<!-- pages: setup -->
Kies een aanbieder en klik op **Een sleutel maken…**. Op de website maak je een account en een sleutel. Kopieer de sleutel, plak hem in Pit Crew en klik op **Controleren en opslaan**. Geef een sleutel nooit aan een ander.

- **OpenRouter** is gratis: een account is genoeg. Je krijgt ongeveer 50 vragen per dag, en één taak kan er meerdere kosten. De aanbieder kan dat aantal veranderen.
- **Anthropic** en **OpenAI** vragen geld voor wat je gebruikt. Een abonnement op hun eigen app telt hiervoor niet.

Een gratis model is soms druk of traag; kies dan een ander. Sommige werken alleen als je in de privacy-instellingen op de website van OpenRouter toestaat dat je vragen worden gebruikt om ze te verbeteren.

## Wat het kan zien
<!-- pages: setup -->
Pit Crew ziet alleen de bestanden in de map die je kiest, niet je andere bestanden, en heeft zelf geen internet. Wat het leest, wordt naar de aanbieder gestuurd. Houd wachtwoorden en privézaken van anderen dus buiten die map, en bewaar een kopie van bestanden die je niet kunt missen.

## Een uitbreiding toevoegen
<!-- pages: extensions -->
Een uitbreiding geeft Pit Crew iets nieuws dat het kan. Klik op **Uitbreiding toevoegen** en plak wat de website ervan voor andere assistenten geeft: een opdracht, een webadres of een stukje instellingen. Vul de sleutel in als die nodig is, kies wat ze mag en klik op **Controleren en toevoegen**. Pit Crew start haar één keer en laat zien wat ze kan. Lukt dat niet, dan wordt er niets bewaard.

Met de schakelaar zet je haar aan en uit. Klik op een uitbreiding om haar te veranderen of te verwijderen. Sommige hebben eerst een programma nodig: installeer voor een opdracht die met `npx` begint het pakket `npm`.

## Een uitbreidingsbestand toevoegen
<!-- pages: extensions -->
Sommige uitbreidingen zijn een bestand dat op `.mcpb` eindigt. Dubbelklik erop in Bestanden, of klik op **Uitbreiding toevoegen** en dan op **Bestand kiezen…**. Je ziet wie zegt het gemaakt te hebben en wat het kan; niemand heeft dat gecontroleerd. Vul de instellingen in en klik op **Controleren en toevoegen**. Een nieuwer bestand van dezelfde uitbreiding komt in de plaats van het oude en houdt je instellingen.

Is Node nodig, dan installeert Pit Crew dat met één klik. Sommige bestanden zijn alleen voor een Mac of Windows; dan zegt Pit Crew dat. Vraagt een instelling om een verborgen bestand, zoals een sleutel voor SSH, typ dan waar het staat, bijvoorbeeld `~/.ssh/id_ed25519`: de uitbreiding mag dan alleen dat bestand lezen.

## Wat een uitbreiding mag
<!-- pages: extensions -->
Een uitbreiding is een programma van iemand anders en wordt daarom afgeschermd. Ze ziet alleen de mappen die jij kiest, en gebruikt het netwerk alleen als jij dat toestaat. De sleutels staan in de sleutelbos. Pit Crew vraagt het eerst voordat het een uitbreiding gebruikt; **Dit in dit gesprek altijd toestaan** geldt dan voor één ding dat de uitbreiding kan, niet voor alles.

Een uitbreiding met een webadres werkt op de computer van iemand anders, en wat Pit Crew vraagt gaat daarheen. Voeg dus alleen een uitbreiding toe die je vertrouwt.

## In de terminal
<!-- pages: terminal -->
Pit Crew werkt ook in een terminal, en vanaf een andere computer via SSH: typ `pitcrew`. De gesprekken, het model en de uitbreidingen zijn dezelfde als in het venster. `pitcrew -c` gaat verder met je laatste gesprek, en `pitcrew "je vraag"` stelt meteen een vraag. Onderaan staan de toetsen die je kunt gebruiken. Op de Pi zelf plak je met **Ctrl+V** of een rechtermuisklik; via SSH met de toetsen van je eigen terminalprogramma.

Vraagt Pit Crew om toestemming, druk dan op **1** om het toe te staan, **2** om het in dit gesprek altijd toe te staan of **3** om te weigeren. Via SSH kan de sleutelbos op slot zitten: typ dan het wachtwoord ervan, meestal dat waarmee je inlogt. Uitbreidingen voeg je toe in het venster.
