# Aide de Pit Crew

## Poser une question
<!-- pages: chat -->
Tapez votre question en bas et appuyez sur Entrée ; Maj+Entrée commence une nouvelle ligne. La réponse apparaît pendant qu'elle s'écrit, et **Arrêter** l'interrompt. Vos conversations sont à gauche. **Nouvelle conversation** (Ctrl+N) en commence une vide ; la corbeille en supprime une, mais les fichiers de votre dossier restent.

## Ajouter des fichiers et des images
<!-- pages: chat -->
Cliquez sur le trombone, faites glisser des fichiers sur la conversation ou collez une image copiée. Vous les voyez au-dessus de votre question et vous les retirez avec la croix. Pit Crew ne reçoit qu'une copie de ces fichiers, pas le dossier où ils se trouvent, et ne peut pas les modifier. Ce que vous ajoutez est envoyé au fournisseur du modèle. Si vous supprimez la conversation, les copies disparaissent aussi.

## Autoriser quelque chose
<!-- pages: chat -->
Pit Crew peut créer et modifier des fichiers dans votre dossier et y exécuter des commandes. Il demande d'abord et montre exactement ce qu'il veut faire.

- **Autoriser** : seulement cette fois.
- **Toujours autoriser ceci dans cette conversation** : il ne le demande plus ici, jusqu'à ce que vous cliquiez sur **Redemander**.
- **Refuser** : cela n'a pas lieu.

En cas de doute, refusez et demandez à Pit Crew à quoi cela sert.

## Options d'une conversation
<!-- pages: options -->
Avec **Options**, vous choisissez ce qui vaut pour cette conversation. Une nouvelle conversation commence de nouveau avec les choix standard.

- **Modèle** : le modèle de cette conversation. Tous les modèles ne peuvent pas regarder des images.
- **Internet** : **Désactivé** : rien dans la conversation ne peut l'utiliser. **Extensions seulement** : le choix standard ; Pit Crew n'a pas lui-même internet. **Activé** : les commandes peuvent aussi l'utiliser, et pourraient envoyer ce que Pit Crew peut lire. Regardez donc bien ce qu'il demande.
- **Réflexion** : plus longue, elle aide pour les questions difficiles, mais prend plus de temps et peut coûter plus.
- **Extensions** : celles qui participent.

Après un changement, Pit Crew redemande l'autorisation pour ce qui était toujours autorisé.

## Obtenir une clé
<!-- pages: setup -->
Choisissez un fournisseur et cliquez sur **Créer une clé…**. Sur le site, vous créez un compte et une clé. Copiez la clé, collez-la dans Pit Crew et cliquez sur **Vérifier et enregistrer**. Ne donnez jamais une clé à quelqu'un d'autre.

- **OpenRouter** est gratuit : un compte suffit. Vous avez environ 50 questions par jour, et une tâche peut en demander plusieurs. Le fournisseur peut changer ce nombre.
- **Anthropic** et **OpenAI** font payer ce que vous utilisez. Un abonnement à leur propre application ne compte pas ici.

Un modèle gratuit est parfois occupé ou lent ; choisissez-en alors un autre. Certains ne fonctionnent que si vous autorisez, dans les réglages de confidentialité du site d'OpenRouter, l'utilisation de vos questions pour les améliorer.

## Ce qu'il peut voir
<!-- pages: setup -->
Pit Crew ne voit que les fichiers du dossier que vous choisissez et ceux que vous ajoutez à une question, pas vos autres fichiers. Il n'a pas lui-même internet, sauf si vous l'activez pour une conversation. Ce qu'il lit est envoyé au fournisseur. Gardez donc les mots de passe et les affaires privées d'autrui hors de ce dossier, et conservez une copie des fichiers auxquels vous tenez.

## Ajouter une extension
<!-- pages: extensions -->
Une extension permet à Pit Crew de faire quelque chose de nouveau. Cliquez sur **Ajouter une extension** et collez ce que son site web donne pour d'autres assistants : une commande, une adresse web ou un morceau de réglages. Saisissez sa clé s'il en faut une, choisissez ce qu'elle peut faire et cliquez sur **Vérifier et ajouter**. Pit Crew la démarre une fois et montre ce qu'elle sait faire. Si cela échoue, rien n'est gardé.

L'interrupteur l'active et la désactive. Cliquez sur une extension pour la modifier ou la supprimer. Certaines ont d'abord besoin d'un programme : pour une commande qui commence par `npx`, installez le paquet `npm`.

## Ajouter un fichier d'extension
<!-- pages: extensions -->
Certaines extensions sont un fichier qui se termine par `.mcpb`. Double-cliquez dessus dans Fichiers, ou cliquez sur **Ajouter une extension** puis sur **Choisir un fichier…**. Vous voyez qui dit l'avoir créée et ce qu'elle peut faire ; personne ne l'a vérifié. Remplissez ses réglages et cliquez sur **Vérifier et ajouter**. Un fichier plus récent de la même extension remplace l'ancien et garde vos réglages.

Ensuite, c'est une extension à part entière dans la liste. Cliquez sur **Paramètres** à côté d'elle pour modifier ses paramètres plus tard ou la supprimer. Vous n'avez plus besoin du fichier lui-même.

Si elle a besoin de Node, Pit Crew l'installe en un clic. Certains fichiers sont réservés à Mac ou à Windows ; Pit Crew le dit alors. Si un réglage demande un fichier caché, comme une clé pour SSH, saisissez son emplacement, par exemple `~/.ssh/id_ed25519` : l'extension ne peut alors lire que ce fichier.

## Ce qu'une extension peut faire
<!-- pages: extensions -->
Une extension est un programme de quelqu'un d'autre, elle est donc isolée. Elle ne voit que les dossiers que vous choisissez et n'utilise le réseau que si vous l'autorisez. Ses clés sont dans le trousseau. Pit Crew demande avant d'utiliser une extension ; **Toujours autoriser ceci dans cette conversation** vaut alors pour une seule chose que l'extension sait faire, pas pour toutes.

Une extension avec une adresse web fonctionne sur l'ordinateur de quelqu'un d'autre, et ce que demande Pit Crew y est envoyé. N'ajoutez donc qu'une extension en laquelle vous avez confiance.

## Dans le terminal
<!-- pages: terminal -->
Pit Crew fonctionne aussi dans un terminal, et depuis un autre ordinateur par SSH : tapez `pitcrew`. Les conversations, le modèle et les extensions sont les mêmes que dans la fenêtre. `pitcrew -c` continue votre dernière conversation, et `pitcrew "votre question"` pose tout de suite une question. Les touches utilisables sont affichées en bas. Sur le Pi lui-même, on colle avec **Ctrl+V** ou un clic droit ; par SSH, avec les touches de votre propre programme de terminal. Avec **F6**, vous choisissez les options de la conversation, et avec **Ctrl+O**, vous ajoutez un fichier.

Quand Pit Crew demande la permission, appuyez sur **1** pour autoriser, **2** pour toujours autoriser dans cette conversation ou **3** pour refuser. Par SSH, le trousseau peut être verrouillé : tapez alors son mot de passe, en général celui de votre session. Les extensions s'ajoutent dans la fenêtre.
