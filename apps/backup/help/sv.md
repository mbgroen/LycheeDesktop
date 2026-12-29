# Hjälp för Säkerhetskopia

## Mina filer
<!-- pages: home -->
Det är dina dokument, bilder, musik och apparnas inställningar (din hemmapp). Anslut ett USB-minne eller en USB-disk, klicka på den under **Steg 1: välj en disk** och sedan på **Säkerhetskopiera nu**. Kopian hamnar i mappen *Lychee backup*; det övriga på disken finns kvar. Med **Välj en annan disk…** väljer du en annan disk.

- Borttagna filer tas även bort ur kopian. Tillfälliga filer och papperskorgen hoppas över.
- **Återställ…** hämtar tillbaka filer. Nyare filer på datorn behålls och inget tas bort.
- **Mata ut** disken innan du tar ut den.
- Du kan också välja en andra, inbyggd disk. Tänk på att går datorn sönder eller blir stulen förloras även den kopian.

## Hela datorn
<!-- pages: system -->
Kopierar allt till en annan disk som datorn kan starta från: systemet, dina appar och allas filer. Använd det för att byta till en större eller snabbare disk, eller för att ha en i reserv.

- Välj disken. Märke, storlek och innehåll hjälper dig att välja rätt. **Allt på den raderas**, så du får frågan om ditt lösenord.
- En disk som är för liten, eller som systemet använder, kan inte väljas.
- Du kan arbeta vidare medan den kopierar. Om du stoppar går det inte att starta från disken.
- Kopian kan ligga på en SSD, en USB-disk eller ett minneskort. I Inställningar → Start och hastighet väljer du vad den försöker med först.
- Den gamla och den nya disken kan vara anslutna samtidigt.

## En dator eller två
- **Den här datorn**: kopian är exakt likadan, även namnet, SSH-nycklarna och VPN-anslutningarna. Det är rätt när du byter disk eller vill ha en i reserv. Använd inte båda samtidigt.
- **En andra**: kopian får en ny identitet i nätverket och nya SSH-nycklar. VPN-anslutningar finns kvar men startar inte av sig själva, eftersom en nyckel ofta bara fungerar för en dator i taget. Ge den andra datorn ett annat namn i Inställningar → Wi-Fi och nätverk.

Brandväggen är likadan i båda. Glömmer datorn ändringar vid varje omstart (Inställningar → Start och hastighet), stäng av det innan du kopierar.
