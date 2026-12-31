# Aiuto di Unità

## Cosa vedi
<!-- pages: drives -->
A sinistra ci sono i dischi di questo Pi. **Unità collegate** sono i dischi USB, le chiavette e le schede di memoria che puoi estrarre o formattare. **In questo Pi** ci sono i dischi interni o usati dal sistema. Anche un disco interno che il sistema non usa si può aprire, rinominare e formattare; potrebbe essere chiesta la password e non si può espellere. Un disco usato dal sistema si può solo guardare.

A destra, in alto, vedi lo spazio libero, con i pulsanti **Apri**, **Rinomina…**, **Espelli**, **Controlla** e **Formatta…**. Se sull'unità c'è più di una parte, ognuna ha la sua riga. **Dettagli** mostra le cose tecniche: il modello, il dispositivo, il file system, la cartella e com'è diviso il disco.

- **Apri** mostra i file.
- **Espelli** scrive gli ultimi file, così puoi togliere l'unità senza rischi. Fallo sempre prima.
- **Ricollega** fa tornare un'unità che hai espulso e che è ancora nel Pi.
- Un'unità cifrata si apre con la sua password: scegli **Apri…**.

## Cambiare il nome
**Rinomina…** dà un altro nome a un'unità. I file restano. L'unità viene chiusa per un momento, quindi chiudi prima i file aperti che contiene.

Un nome può avere 11 caratteri con FAT32 ed exFAT, e 16 con ext4; con FAT32 è sempre in maiuscolo.

## Controllare e riparare
**Controlla** cerca errori su un'unità, per esempio quando i file non si aprono più o quando è stata tolta senza espellerla. Sull'unità non cambia nulla. Viene chiusa per un momento, quindi chiudi prima i file aperti che contiene. Con un'unità grande possono volerci molti minuti.

Se ci sono errori, puoi scegliere **Ripara…**. Questo cambia l'unità, e i file danneggiati possono andare persi: copia prima i tuoi file su un'altra unità, se riesci ancora ad aprirli.

- **exFAT**, **FAT32** ed **ext4** si possono controllare e riparare.
- **NTFS** è di Windows: solo Windows può controllarlo bene.

## Formattare
**Formatta…** rende un'unità vuota e pronta all'uso. **Questo cancella tutto sull'intera unità** e non si può annullare, quindi controlla prima la marca, la dimensione e i nomi.

- **exFAT** funziona su Windows, Mac e Linux: la scelta migliore per quasi tutte le unità.
- **FAT32** funziona anche su apparecchi vecchi, ma non con file più grandi di 4 GB.
- **ext4** è solo per Linux: il migliore per un'unità che resta collegata a questo Pi.

## Un'unità con password
Quando formatti, attiva **Cifra con una password**. Così nessuno può leggere senza la password quello che salvi sull'unità, neanche se la perdi. **Se dimentichi la password, i tuoi file sono persi**: nessuno può recuperarla.

Quando colleghi l'unità, scegli **Apri…** e scrivi la password. **Blocca** la richiude, come fa l'espulsione.

- Un'unità così usa ext4 e si apre solo su Linux, come questo Pi, non su Windows o su un Mac.
- Per aprirla serve fino a 1 GB di memoria. Su un Pi con poca memoria potrebbe non riuscire con un'unità creata su un Pi più grande.

## Scrivere un'immagine su una scheda
**Scrivi un'immagine…** mette un'immagine su una scheda o una chiavetta, per esempio un sistema per Raspberry Pi che hai scaricato. **Questo cancella tutto sull'intera unità**. Unità guarda prima se il file è a posto e ci sta, e solo dopo chiede. Scrivi la tua password e, dopo la scrittura, tutto viene riletto e confrontato.

Se interrompi a metà, l'unità non si può usare finché non scrivi di nuovo un'immagine o la formatti.

- Funziona con .img e .iso, anche compressi come .xz, .zst, .gz, .bz2 o .zip.
- Vuoi impostare prima un nome, una password o il Wi-Fi? Lo fa Raspberry Pi Imager.

## Dividere un'unità in partizioni
Una partizione è una parte di un'unità che si comporta come un'unità a sé. Scegli un'unità: lo schema mostra tutte le sue partizioni e lo spazio vuoto, dall'inizio alla fine. Fai clic su un blocco; sotto c'è che cosa puoi farne. Ciò che vale per tutta l'unità è sotto **Unità intera**.

- **Nuova partizione…** ne crea una nello spazio vuoto. Le altre restano come sono.
- **Rimuovi…** cancella una partizione con tutto ciò che contiene, dopo una domanda.
- **Cambia dimensione…** ingrandisce o rimpicciolisce una partizione ext4; i tuoi file restano. Può crescere solo se subito dietro c'è spazio vuoto. Copia prima i file importanti su un'altra unità.

Il Pi non può cambiare la dimensione di exFAT, FAT32, NTFS e delle partizioni cifrate. In quel caso copia i file, rimuovi la partizione e creane una nuova.

## La salute di un disco
Molti dischi si controllano da soli (SMART). Quando un disco segnala qualcosa, lo vedi in **Dettagli**, alla voce **Stato di salute**. Se segnala che potrebbe guastarsi presto, è mostrato in alto: copia subito i file su un altro disco, per esempio con l'app Backup. Chiavette, schede di memoria e alcuni box USB non segnalano nulla; allora la riga non c'è.

## Quando colleghi un'unità
Una notifica, aprire subito la cartella o niente: lo scegli in Impostazioni, nella pagina **App predefinite**. Il pulsante **Quando colleghi un'unità…** in basso a sinistra ti porta lì.
