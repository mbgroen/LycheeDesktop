# Hulp bij Back-up

## Mijn bestanden
<!-- pages: home -->
Dit zijn je documenten, foto's, muziek en de instellingen van je apps (je persoonlijke map). Sluit een USB-stick of -schijf aan, klik die aan onder **Stap 1: kies een schijf** en klik op **Nu back-up maken**. De back-up komt in de map *Lychee backup*; wat er verder op de schijf staat, blijft staan. Met **Kies een andere schijf…** kies je een andere schijf.

- Bestanden die je hebt verwijderd, gaan ook uit de back-up. Tijdelijke bestanden en de prullenbak worden overgeslagen.
- **Terugzetten…** haalt bestanden terug. Nieuwere bestanden op de computer blijven staan, en er wordt niets verwijderd.
- Kies **Uitwerpen** voordat je de schijf eruit haalt.
- Je kunt ook een tweede, ingebouwde schijf kiezen. Let op: gaat de computer stuk of wordt hij gestolen, dan ben je die back-up ook kwijt.

## De hele computer
<!-- pages: system -->
Hiermee kopieer je alles naar een andere schijf waarvan de computer kan starten: het systeem, je apps en de bestanden van iedereen. Gebruik het om over te stappen op een grotere of snellere schijf, of om een reserve te hebben.

- Kies de schijf. Het merk, de grootte en wat er nu op staat helpen je de goede te kiezen. **Alles wat erop staat wordt gewist**, dus er wordt om je wachtwoord gevraagd.
- Een schijf die te klein is of die het systeem gebruikt, kun je niet kiezen.
- Je kunt doorwerken tijdens het kopiëren. Als je het stopt, kan van die schijf niet gestart worden.
- *Raspberry Pi*: de kopie kan op een SSD, een USB-schijf of een geheugenkaart. Bij Instellingen → Starten en snelheid kies je wat hij eerst probeert.
- *PC of laptop*: kies de schijf in het startmenu van de computer zelf, vaak met F12, F11, F8 of Esc. De kopie verandert niets aan de startvolgorde van de computer.
- De oude en de nieuwe schijf mogen tegelijk aangesloten blijven.

## Eén computer of twee
- **Deze computer**: de kopie is precies hetzelfde, ook de naam, de SSH-sleutels en de VPN-verbindingen. Dat is goed voor overstappen en voor een reserveschijf. Gebruik ze niet allebei tegelijk.
- **Een tweede**: de kopie krijgt een nieuwe identiteit op het netwerk en nieuwe SSH-sleutels. VPN-verbindingen blijven bewaard maar starten niet vanzelf, want een sleutel werkt vaak voor één computer tegelijk. Geef de tweede computer een andere naam bij Instellingen → Wifi en netwerk.

De firewall is in beide gelijk. Vergeet de computer wijzigingen bij elke herstart (Instellingen → Starten en snelheid)? Zet dat dan uit voordat je kopieert.

## Wat niet gekopieerd kan worden
Back-up kijkt hiernaar voordat er iets wordt gewist. Op een PC kan een systeem niet gekopieerd worden

- dat start met een oud BIOS in plaats van UEFI;
- op een versleutelde schijf, of een schijf die met LVM of RAID is ingedeeld;
- dat de schijf deelt met andere partities, zoals Windows, of dat de persoonlijke mappen op een eigen partitie heeft.

Wisselgeheugen (swap) wordt een bestand in de kopie. Ook het systeem op de USB-stick of dvd van het installatieprogramma kan niet gekopieerd worden: installeer het eerst.
