# Aiuto del Negozio

## Trovare e installare app
<!-- pages: picks all internet office graphics media education programming games tools -->
Nel Negozio trovi il software per il Pi. **Consigliate** è un breve elenco di buone app; i gruppi a sinistra mostrano il resto, e *Cerca app…* trova un'app per nome o funzione.

![Il Negozio con le app consigliate](images/recommended.png)

Clicca un'app per leggerne, poi **Installa**. **Apri** avvia un'app installata. Per installare serve Internet.

In cima ai **Consigliati** c’è l’**App della settimana**: ogni settimana una diversa. Con il pulsante su una scheda installi o apri subito un’app.

## Rimuovere un'app
<!-- pages: installed -->
In **Installate** ci sono le app aggiunte con il Negozio, anche quelle da un file. Aprine una, clicca **Rimuovi**, poi **Rimuovere davvero?** per confermare. Ognuna indica da dove viene: una fonte di software, come Debian o Raspberry Pi, o un file.

## Installare un pacchetto da un file
<!-- pages: file -->
Alcuni autori offrono la loro app come file che finisce in **.deb**. Fai doppio clic su di esso in File, oppure scegli **Da un file** nel Negozio e poi **Scegli un file…**.

Il Negozio mostra prima che cosa contiene: il nome, la versione, l’autore e che cos’altro viene installato o rimosso. Poi scrivi la tua password e fai clic su **Installa**.

- Un pacchetto può cambiare tutto sul tuo Pi, e né Debian né Lychee l’hanno controllato. Installa solo pacchetti di autori di cui ti fidi.
- Su un sito web scegli il file per **arm64**. Un file per **amd64** è per un normale PC.
- Per rimuoverlo: aprilo in **Installate**, o scegli di nuovo il file. Anche un pacchetto che non è nel menu si trova lì, con il suo nome.

## Aggiornamenti
<!-- pages: updates -->
Tutto ciò che si può aggiornare è qui: le app, il sistema, Lychee Desktop e il **bootloader** (il programma di avvio del Pi).

![La pagina Aggiornamenti](images/updates.png)

- **Aggiorna tutto** installa tutto.
- **Installa aggiornamenti automaticamente** lo fa ogni giorno in background. Il bootloader si aggiorna solo con *Aggiorna tutto*.
- A volte il Negozio chiede di **riavviare il Pi** per completare.
- Se il Pi dimentica le modifiche a ogni riavvio (Impostazioni → Avvio e velocità), gli aggiornamenti aspettano finché non lo disattivi.

## Tutti i pacchetti
<!-- pages: packages -->
Per chi vuole: attiva **Avanzato** in basso a sinistra per cercare in tutti i pacchetti, anche quelli che non sono app, come librerie e strumenti per il terminale. Nell'uso quotidiano non serve.
