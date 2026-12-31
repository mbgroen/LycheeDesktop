# Aide de Lecteurs

## Ce que vous voyez
<!-- pages: drives -->
À gauche se trouvent les disques de ce Pi. Les **Lecteurs branchés** sont les disques USB, clés et cartes mémoire que vous pouvez retirer ou formater. **Dans ce Pi** se trouvent les disques internes ou utilisés par le système. Un disque interne que le système n’utilise pas peut aussi être ouvert, renommé et formaté ; votre mot de passe peut être demandé et il ne peut pas être éjecté. Un disque utilisé par le système peut seulement être consulté.

À droite, en haut, vous voyez la place libre, avec les boutons **Ouvrir**, **Renommer…**, **Éjecter**, **Vérifier** et **Formater…**. Quand un disque contient plusieurs parties, chacune a sa propre ligne. **Détails** montre les informations techniques : le modèle, le périphérique, le système de fichiers, le dossier et la division du disque.

- **Ouvrir** montre les fichiers.
- **Éjecter** écrit les derniers fichiers, pour retirer le lecteur sans risque. Faites-le toujours d'abord.
- **Reconnecter** fait revenir un lecteur que vous avez éjecté et qui est encore branché au Pi.
- Un lecteur chiffré s'ouvre avec son mot de passe : choisissez **Ouvrir…**.

## Changer le nom
**Renommer…** donne un autre nom à un lecteur. Les fichiers restent. Le lecteur est fermé un instant : fermez d'abord les fichiers ouverts qu'il contient.

Un nom peut avoir 11 caractères en FAT32 et exFAT, et 16 en ext4 ; en FAT32, il est toujours en majuscules.

## Vérifier et réparer
**Vérifier** cherche des erreurs sur un lecteur, par exemple quand des fichiers ne s'ouvrent plus ou quand il a été retiré sans être éjecté. Rien ne change sur le lecteur. Il est fermé un instant : fermez d'abord les fichiers ouverts qu'il contient. Avec un grand lecteur, cela peut prendre de nombreuses minutes.

S'il y a des erreurs, vous pouvez choisir **Réparer…**. Cela modifie le lecteur, et des fichiers endommagés peuvent être perdus : copiez d'abord vos fichiers sur un autre lecteur, si vous pouvez encore les ouvrir.

- **exFAT**, **FAT32** et **ext4** peuvent être vérifiés et réparés.
- **NTFS** appartient à Windows : seul Windows peut bien le vérifier.

## Formater
**Formater…** rend un lecteur vide et prêt à l'emploi. **Cela efface tout sur le lecteur entier** et c'est irréversible : vérifiez d'abord la marque, la taille et les noms.

- **exFAT** fonctionne avec Windows, Mac et Linux : le meilleur choix en général.
- **FAT32** fonctionne aussi avec de vieux appareils, mais pas avec des fichiers de plus de 4 Go.
- **ext4** est réservé à Linux : idéal pour un lecteur qui reste branché à ce Pi.

## Un lecteur avec mot de passe
Lors du formatage, activez **Chiffrer avec un mot de passe**. Personne ne peut alors lire sans le mot de passe ce que vous enregistrez sur le lecteur, même si vous le perdez. **Si vous oubliez le mot de passe, vos fichiers sont perdus** : personne ne peut le retrouver.

Quand vous branchez le lecteur, choisissez **Ouvrir…** et tapez le mot de passe. **Verrouiller** le referme, tout comme l'éjection.

- Un tel lecteur utilise ext4 et ne s'ouvre que sous Linux, comme sur ce Pi, pas sous Windows ni sur un Mac.
- L'ouverture demande jusqu'à 1 Go de mémoire. Sur un Pi qui en a peu, elle peut échouer avec un lecteur créé sur un Pi plus grand.

## Écrire une image sur une carte
**Écrire une image…** met une image sur une carte ou une clé, par exemple un système pour Raspberry Pi que vous avez téléchargé. **Cela efface tout sur le lecteur entier**. Lecteurs regarde d'abord si le fichier est bon et s'il tient, et ne pose la question qu'ensuite. Vous tapez votre mot de passe et, après l'écriture, tout est relu et comparé.

Si vous arrêtez en cours de route, le lecteur est inutilisable jusqu'à ce que vous écriviez à nouveau une image ou que vous le formatiez.

- Cela marche avec .img et .iso, même compressés en .xz, .zst, .gz, .bz2 ou .zip.
- Vous voulez régler d'avance un nom, un mot de passe ou le Wi-Fi ? Raspberry Pi Imager sait le faire.

## Diviser un lecteur en partitions
Une partition est une partie d'un lecteur qui se comporte comme un lecteur à part. Choisissez un lecteur : le schéma montre toutes ses partitions et l'espace vide, du début à la fin. Cliquez sur un bloc ; en dessous se trouve ce que vous pouvez en faire. Ce qui concerne tout le lecteur est sous **Lecteur entier**.

- **Nouvelle partition…** en crée une dans l'espace vide. Les autres restent telles quelles.
- **Supprimer…** efface une partition avec tout ce qu'elle contient, après une question.
- **Modifier la taille…** agrandit ou réduit une partition ext4 ; vos fichiers restent. Elle ne peut s'agrandir que s'il y a de l'espace vide juste derrière. Copiez d'abord les fichiers importants sur un autre lecteur.

Le Pi ne peut pas modifier la taille d'exFAT, de FAT32, de NTFS ni des partitions chiffrées. Copiez alors les fichiers, supprimez la partition et créez-en une nouvelle.

## La santé d'un disque
Beaucoup de disques se surveillent eux-mêmes (SMART). Quand un disque signale quelque chose, vous le voyez sous **Détails**, à **État de santé**. S’il annonce une panne proche, c’est affiché en haut : copiez aussitôt vos fichiers sur un autre disque, par exemple avec l’application Sauvegarde. Les clés, les cartes mémoire et certains boîtiers USB ne signalent rien ; la ligne n’apparaît alors pas.

## Quand vous branchez un lecteur
Une notification, l'ouverture immédiate du dossier ou rien : vous le choisissez dans Paramètres, à la page **Applis par défaut**. Le bouton **Quand vous branchez un lecteur…**, en bas à gauche, vous y mène.
