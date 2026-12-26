# Aide de Sauvegarde

## Mes fichiers
<!-- pages: home -->
Ce sont vos documents, images, musiques et les réglages de vos applications (votre dossier personnel). Connectez une clé ou un disque USB, cliquez dessus sous **Étape 1 : choisissez un disque** puis sur **Sauvegarder maintenant**. La sauvegarde va dans le dossier *Lychee backup* ; le reste du disque est conservé. **Choisir un autre disque…** permet d’en prendre un autre.

- Les fichiers supprimés sont aussi retirés de la sauvegarde. Les fichiers temporaires et la corbeille sont ignorés.
- **Restaurer…** récupère des fichiers. Les plus récents sur l’ordinateur sont gardés, et rien n’est supprimé.
- Cliquez sur **Éjecter** avant de retirer le disque.
- Vous pouvez aussi choisir un deuxième disque interne. Attention : si l’ordinateur tombe en panne ou est volé, cette sauvegarde est perdue aussi.

## L’ordinateur entier
<!-- pages: system -->
Copie tout sur un autre disque sur lequel l’ordinateur peut démarrer : le système, vos applis et les fichiers de tout le monde. Pour passer à un disque plus grand ou plus rapide, ou en avoir un de secours.

- Choisissez le disque. Sa marque, sa taille et son contenu actuel vous aident à prendre le bon. **Tout ce qu’il contient est effacé**, donc votre mot de passe est demandé.
- Un disque trop petit, ou que le système utilise, ne peut pas être choisi.
- Vous pouvez travailler pendant la copie. Si vous l’arrêtez, on ne peut pas démarrer sur ce disque.
- *Raspberry Pi* : la copie peut aller sur un SSD, un disque USB ou une carte mémoire. Choisissez ce qu’il essaie d’abord dans Paramètres → Démarrage et vitesse.
- *PC ou portable* : choisissez le disque dans le menu de démarrage de l’ordinateur lui-même, souvent avec F12, F11, F8 ou Échap. La copie ne change rien à l’ordre de démarrage.
- L’ancien et le nouveau disque peuvent rester connectés ensemble.

## Un ordinateur ou deux
- **Cet ordinateur** : la copie est identique, y compris le nom, les clés SSH et les connexions VPN. C’est ce qu’il faut pour changer de disque ou en avoir un de secours. N’utilisez pas les deux en même temps.
- **Un deuxième** : la copie reçoit une nouvelle identité sur le réseau et de nouvelles clés SSH. Les connexions VPN sont gardées mais ne démarrent pas toutes seules, car une clé ne sert souvent qu’à un ordinateur à la fois. Donnez un autre nom au deuxième ordinateur dans Paramètres → Wi-Fi et réseau.

Le pare-feu est le même dans les deux. Si l’ordinateur oublie les changements à chaque redémarrage (Paramètres → Démarrage et vitesse), désactivez cela avant de copier.

## Ce qui ne peut pas être copié
Sauvegarde le vérifie avant d’effacer quoi que ce soit. Sur un PC, on ne peut pas copier un système

- qui démarre avec un ancien BIOS au lieu d’UEFI ;
- sur un disque chiffré, ou divisé avec LVM ou RAID ;
- qui partage son disque avec d’autres partitions, comme Windows, ou dont les dossiers personnels sont sur une partition à part.

L’espace d’échange (swap) devient un fichier dans la copie. Le système sur la clé USB ou le DVD d’installation ne peut pas être copié non plus : installez-le d’abord.
