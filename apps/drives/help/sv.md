# Hjälp för Diskar

## Vad du ser
<!-- pages: drives -->
Till vänster finns Pi:ns diskar. **Anslutna diskar** är USB-diskar, minnen och minneskort som du kan ta ut eller formatera. **I den här Pi:n** finns diskar som är inbyggda eller används av systemet. En inbyggd disk som systemet inte använder kan också öppnas, byta namn och formateras; du kan bli ombedd att ange lösenordet, och den kan inte matas ut. En disk som systemet använder går bara att titta på.

Till höger, överst, ser du det lediga utrymmet med knapparna **Öppna**, **Byt namn…**, **Mata ut**, **Kontrollera** och **Formatera…**. Har disken mer än en del får varje del en egen rad. **Detaljer** visar det tekniska: modell, enhet, filsystem, mapp och hur disken är indelad.

- **Öppna** visar filerna.
- **Mata ut** skriver de sista filerna så att du tryggt kan ta ut disken. Gör alltid det först.
- **Anslut igen** hämtar tillbaka en disk som du har matat ut och som sitter kvar i Pi:n.
- En krypterad disk öppnas med sitt lösenord: välj **Öppna…**.

## Ändra namnet
**Byt namn…** ger en disk ett annat namn. Filerna blir kvar. Disken stängs en kort stund, så stäng först filer som är öppna på den.

Ett namn kan ha 11 tecken med FAT32 och exFAT, och 16 med ext4; med FAT32 är det alltid med versaler.

## Kontrollera och reparera
**Kontrollera** letar efter fel på en disk, till exempel när filer inte längre går att öppna eller när disken har tagits ut utan att matas ut. Inget på disken ändras. Den stängs en kort stund, så stäng först filer som är öppna på den. En stor disk kan ta många minuter.

Finns det fel kan du välja **Reparera…**. Det ändrar disken, och skadade filer kan gå förlorade: kopiera först dina filer till en annan disk, om du fortfarande kan öppna dem.

- **exFAT**, **FAT32** och **ext4** kan kontrolleras och repareras.
- **NTFS** hör till Windows: bara Windows kan kontrollera det ordentligt.

## Formatera
**Formatera…** gör en disk tom och klar att använda. **Det raderar allt på hela disken** och kan inte ångras, så titta först på märket, storleken och namnen.

- **exFAT** fungerar på Windows, Mac och Linux: det bästa valet för de flesta diskar.
- **FAT32** fungerar även på gamla enheter, men inte med filer över 4 GB.
- **ext4** är bara för Linux: bäst för en disk som sitter kvar i den här Pi:n.

## En disk med lösenord
Slå på **Kryptera med ett lösenord** när du formaterar. Då kan ingen läsa det du sparar på disken utan lösenordet, inte ens om du tappar bort den. **Glömmer du lösenordet är dina filer borta**: ingen kan återställa det.

När du ansluter disken väljer du **Öppna…** och skriver lösenordet. **Lås** stänger den igen, precis som när du matar ut den.

- En sådan disk använder ext4 och öppnas bara i Linux, som på den här Pi:n, inte i Windows eller på en Mac.
- Att öppna den kräver upp till 1 GB minne. På en Pi med lite minne går det kanske inte med en disk som har gjorts på en större Pi.

## Skriva en avbild till ett kort
**Skriv en avbild…** lägger en avbild på ett kort eller ett USB-minne, till exempel ett system för en Raspberry Pi som du har laddat ner. **Det raderar allt på hela disken**. Diskar ser först om filen är hel och får plats, och frågar först därefter. Du skriver ditt lösenord, och efter skrivningen läses allt igen och jämförs.

Stoppar du halvvägs går disken inte att använda förrän du skriver en avbild igen eller formaterar den.

- Det fungerar med .img och .iso, också packade som .xz, .zst, .gz, .bz2 eller .zip.
- Vill du ställa in namn, lösenord eller wifi i förväg? Det kan Raspberry Pi Imager.

## Dela in en disk i partitioner
En partition är en del av en disk som fungerar som en egen disk. Välj en disk: bilden visar alla dess partitioner och det tomma utrymmet, från början till slut. Klicka på ett block; under det står vad du kan göra med det. Det som gäller hela disken står under **Hela disken**.

- **Ny partition…** skapar en i tomt utrymme. De andra förblir som de är.
- **Ta bort…** raderar en partition med allt på den, efter en fråga.
- **Ändra storlek…** gör en ext4-partition större eller mindre; dina filer finns kvar. Större kan den bara bli om det finns tomt utrymme direkt bakom. Kopiera viktiga filer till en annan disk först.

Pi:n kan inte ändra storleken på exFAT, FAT32, NTFS och krypterade partitioner. Kopiera då filerna, ta bort partitionen och skapa en ny.

## En disks hälsa
Många diskar håller koll på sig själva (SMART). När en disk meddelar något ser du det under **Detaljer** vid **Hälsa**. Meddelar den att den snart kan gå sönder visas det överst: kopiera genast dina filer till en annan disk, till exempel med appen Säkerhetskopia. USB-minnen, minneskort och vissa USB-kabinett meddelar ingenting; då finns inte raden.

## När du ansluter en disk
En notis, öppna mappen direkt eller ingenting: det väljer du i Inställningar, på sidan **Standardappar**. Knappen **När du ansluter en disk…** längst ner till vänster tar dig dit.
