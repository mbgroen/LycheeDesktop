# Hjälp för Butik

## Hitta och installera appar
<!-- pages: picks all internet office graphics media education programming games tools -->
Butik är platsen för nya program. **Rekommenderat** är en kort lista med bra appar; grupperna till vänster visar resten, och *Sök appar…* hittar en app efter namn eller användning.

![Butik med rekommenderade appar](images/recommended.png)

Klicka på en app för att läsa mer och sedan på **Installera**. **Öppna** startar en installerad app. Installation kräver internet.

Överst bland **Rekommenderade** finns **Veckans app**: en ny varje vecka. Med knappen på ett kort installerar eller öppnar du en app direkt.

Du kan välja nästa app direkt: Butik gör allt en sak i taget. En app som ännu inte är på tur visar **Väntar**; klicka där för att ta ut den igen. Raden längst ned säger vad som pågår och hur många som väntar; ett klick öppnar listan överst under **Installerade**. Du kan stänga Butik: arbetet fortsätter och du får en avisering när allt är klart. Om en inte fungerar fortsätter resten, och orsaken står vid den appen. Borttagning och uppdateringar hamnar också i kön; ett paket från en fil frågar efter ditt lösenord och kan börja när kön är klar.

## Ta bort en app
<!-- pages: installed lychee -->
Under **Installerade** finns apparna du lagt till med Butik, även de från en fil. Öppna en, klicka på **Ta bort** och sedan **Ta verkligen bort?** för att bekräfta. Vid varje app står varifrån den kommer: en programkälla, som Debian eller Raspberry Pi, eller en fil.

Under **Från Lychee** finns de av Lychee Desktops egna appar som du kan vara utan: Foton, Musik, Camera Studio, Pi Lab och Pit Crew. Har du tagit bort en, eller stängt av den i installationen, installerar du den igen här. Det kräver en internetanslutning. Dina egna filer finns kvar.

## Installera ett paket från en fil
<!-- pages: file -->
En del utvecklare erbjuder sin app som en fil som slutar på **.deb**. Dubbelklicka på den i Filer, eller välj **Från en fil** i Butik och sedan **Välj en fil…**.

Butik visar först vad som finns i den: namnet, versionen, vem som gjort den och vad som mer installeras eller tas bort. Skriv sedan ditt lösenord och klicka på **Installera**.

- Ett paket kan ändra allt på din Pi, och varken Debian eller Lychee har kontrollerat det. Installera bara paket från någon du litar på.
- Välj filen för **arm64** på en webbplats. En fil för **amd64** är för en vanlig pc.
- Ta bort det: öppna det under **Installerade**, eller välj filen igen. Ett paket som inte finns i menyn står också där, under sitt eget namn.

## Uppdateringar
<!-- pages: updates -->
Allt som kan uppdateras finns här: dina program, systemet, Lychee Desktop och **starthanteraren** (programmet som startar Pi:n).

![Sidan Uppdateringar](images/updates.png)

- **Uppdatera allt** installerar allt.
- **Installera uppdateringar automatiskt** gör det varje dag i bakgrunden. Starthanteraren uppdateras bara med *Uppdatera allt*.
- Ibland ber Butik dig att **starta om Pi:n** för att slutföra.
- Om Pi:n glömmer ändringar vid varje omstart (Inställningar → Start och hastighet) väntar uppdateringarna tills du stänger av det.

## Alla paket
<!-- pages: packages -->
För den som vill: slå på **Avancerat** nere till vänster för att söka bland alla paket, även de som inte är appar, som bibliotek och terminalverktyg. Behövs inte till vardags.

## Programkällor
<!-- pages: sources -->
Också under **Avancerat**: **Programkällor** visar varifrån program och uppdateringar kommer. Vid dem som Lychee behöver står det **Krävs**; de andra kan du slå av.

**Alternativ**, vid Debian och Raspberry Pi, slår på eller av delar av de källorna: ytterligare program, uppdateringar emellan, testuppdateringar och källkod. Vid varje står vad den är till för. Med **Källkod** på hämtar `apt source namn` i Terminalen källkoden till ett paket. Det som varje Pi behöver är alltid på.

Vissa utgivare har en egen källa, så att deras app också får uppdateringar:

1. Leta på utgivarens webbplats efter hur den installeras på **Debian** och kopiera raderna för terminalen.
2. Välj **Lägg till en källa…**, klistra in dem och klicka på **Kontrollera**. Butik läser dem bara och kör ingenting.
3. Butik visar vems källa det är och hur många paket den har. Skriv ditt lösenord och klicka på **Lägg till**. Installera sedan appen med dess namn.

- Den som driver en källa kan ändra allt på din Pi, också vid varje senare uppdatering. Lägg bara till källor från utgivare du litar på.
- **Ta bort** tar bort en källa som du har lagt till här. Det du har installerat från den finns kvar, men får inga fler uppdateringar.
