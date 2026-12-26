# Aiuto di Backup

## I miei file
<!-- pages: home -->
Sono i tuoi documenti, immagini, musica e le impostazioni delle app (la cartella personale). Collega una chiavetta o un disco USB, fai clic su di esso in **Passo 1: scegli un disco** e poi su **Esegui backup ora**. Il backup va nella cartella *Lychee backup*; il resto dell'unità resta. Con **Scegli un altro disco…** scegli un altro disco.

- I file rimossi spariscono anche dal backup. I file temporanei e il cestino sono saltati.
- **Ripristina…** recupera i file. Quelli più recenti sul computer restano e non viene rimosso niente.
- **Espelli** l'unità prima di toglierla.
- Puoi scegliere anche un secondo disco interno. Attenzione: se il computer si guasta o viene rubato, si perde anche quel backup.

## L’intero computer
<!-- pages: system -->
Copia tutto su un altro disco da cui il computer può avviarsi: il sistema, le tue app e i file di tutti. Usalo per passare a un disco più grande o più veloce, o per averne uno di riserva.

- Scegli il disco. La marca, la dimensione e il contenuto attuale aiutano a scegliere quello giusto. **Tutto ciò che contiene viene cancellato**, perciò viene chiesta la tua password.
- Un disco troppo piccolo o usato dal sistema non si può scegliere.
- Puoi lavorare durante la copia. Se la fermi, da quel disco non ci si può avviare.
- *Raspberry Pi*: la copia può stare su un SSD, un'unità USB o una scheda di memoria. In Impostazioni → Avvio e velocità scegli cosa prova prima.
- *PC o portatile*: scegli il disco nel menu di avvio del computer stesso, spesso con F12, F11, F8 o Esc. La copia non cambia l'ordine di avvio del computer.
- Il disco vecchio e quello nuovo possono restare collegati insieme.

## Un computer o due
- **Questo computer**: la copia è identica, anche il nome, le chiavi SSH e le connessioni VPN. Va bene per cambiare disco e come riserva. Non usarli entrambi insieme.
- **Un secondo**: la copia riceve una nuova identità in rete e nuove chiavi SSH. Le connessioni VPN restano ma non partono da sole, perché una chiave spesso vale per un computer alla volta. Dai un altro nome al secondo computer in Impostazioni → Wi-Fi e rete.

Il firewall è uguale in entrambi. Se il computer dimentica le modifiche a ogni riavvio (Impostazioni → Avvio e velocità), disattivalo prima di copiare.

## Che cosa non si può copiare
Backup lo controlla prima di cancellare qualcosa. Su un PC non si può copiare un sistema

- che si avvia con un vecchio BIOS invece di UEFI;
- su un disco cifrato, o diviso con LVM o RAID;
- che condivide il disco con altre partizioni, come Windows, o che ha le cartelle personali su una partizione propria.

Lo spazio di scambio (swap) diventa un file nella copia. Non si può copiare nemmeno il sistema della chiavetta USB o del DVD di installazione: installalo prima.
