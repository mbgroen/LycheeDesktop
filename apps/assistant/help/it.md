# Aiuto di Pit Crew

## Chiedere qualcosa
<!-- pages: chat -->
Scrivi la domanda in basso e premi Invio; Maiusc+Invio inizia una nuova riga. La risposta appare mentre viene scritta, e **Ferma** la interrompe. A sinistra ci sono le tue conversazioni. **Nuova conversazione** (Ctrl+N) ne inizia una vuota; il cestino ne elimina una, ma i file nella tua cartella restano.

## Consentire qualcosa
<!-- pages: chat -->
Pit Crew può creare e modificare file nella tua cartella ed eseguirvi comandi. Prima chiede e mostra esattamente che cosa vuole fare.

- **Consenti**: solo questa volta.
- **Consenti sempre in questa conversazione**: qui non lo chiede più, finché non fai clic su **Chiedi di nuovo**.
- **Rifiuta**: non succede.

Nel dubbio rifiuta e chiedi a Pit Crew a che cosa serve.

## Ottenere una chiave
<!-- pages: setup -->
Scegli un fornitore e fai clic su **Crea una chiave…**. Sul sito crei un account e una chiave. Copia la chiave, incollala in Pit Crew e fai clic su **Controlla e salva**. Non dare mai una chiave ad altri.

- **OpenRouter** è gratis: basta un account. Hai circa 50 domande al giorno, e un compito può richiederne diverse. Il fornitore può cambiare questo numero.
- **Anthropic** e **OpenAI** fanno pagare ciò che usi. Un abbonamento alla loro app non vale per questo.

Un modello gratuito a volte è occupato o lento; scegline allora un altro. Alcuni funzionano solo se, nelle impostazioni della privacy sul sito di OpenRouter, permetti che le tue domande servano a migliorarli.

## Che cosa può vedere
<!-- pages: setup -->
Pit Crew vede solo i file nella cartella che scegli, non gli altri tuoi file, e non ha internet. Ciò che legge viene inviato al fornitore. Tieni quindi password e cose private di altri fuori da quella cartella, e conserva una copia dei file che non puoi perdere.

## Aggiungere un'estensione
<!-- pages: extensions -->
Un'estensione permette a Pit Crew di fare qualcosa di nuovo. Fai clic su **Aggiungi un'estensione** e incolla ciò che il suo sito web indica per altri assistenti: un comando, un indirizzo web o un pezzo di impostazioni. Inserisci la chiave se serve, scegli cosa può fare e fai clic su **Controlla e aggiungi**. Pit Crew la avvia una volta e mostra cosa sa fare. Se non riesce, non viene conservato nulla.

L'interruttore la attiva e la disattiva. Fai clic su un'estensione per modificarla o rimuoverla. Alcune hanno prima bisogno di un programma: per un comando che inizia con `npx`, installa il pacchetto `npm`.

## Cosa può fare un'estensione
<!-- pages: extensions -->
Un'estensione è un programma di qualcun altro, perciò è isolata. Vede solo le cartelle che scegli e usa la rete solo se lo permetti. Le sue chiavi sono nel portachiavi. Pit Crew chiede prima di usare un'estensione; **Consenti sempre in questa conversazione** vale allora per una sola cosa che l'estensione sa fare, non per tutte.

Un'estensione con un indirizzo web funziona sul computer di qualcun altro, e ciò che Pit Crew chiede va lì. Aggiungi quindi solo un'estensione di cui ti fidi.
