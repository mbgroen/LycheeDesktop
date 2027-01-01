# Aide de la Boutique

## Trouver et installer des applis
<!-- pages: picks all internet office graphics media education programming games tools -->
La Boutique est là pour obtenir des logiciels. **Conseillées** est une courte liste de bonnes applis ; les groupes à gauche montrent le reste, et *Chercher des applis…* trouve une appli par son nom ou son usage.

![La Boutique avec les applis conseillées](images/recommended.png)

Cliquez sur une appli pour en savoir plus, puis sur **Installer**. **Ouvrir** lance une appli installée. L’installation demande une connexion Internet.

En haut des **Recommandées** se trouve l’**Application de la semaine** : une autre chaque semaine. Le bouton d’une carte installe ou ouvre une appli directement.

Vous pouvez choisir tout de suite l’application suivante : la Boutique fait tout l’un après l’autre. Une application dont ce n’est pas encore le tour indique **En attente** ; cliquez dessus pour la retirer. La ligne en bas dit ce qui est en cours et combien attendent ; un clic ouvre la liste, en haut de **Installées**. Vous pouvez fermer la Boutique : le travail continue et une notification arrive quand tout est terminé. Si l’une échoue, le reste continue et la raison est indiquée près de cette application. Les suppressions et les mises à jour passent aussi par la file ; un paquet venant d’un fichier demande votre mot de passe et peut commencer quand la file est terminée.

## Supprimer une appli
<!-- pages: installed lychee -->
Sous **Installées** se trouvent les applis ajoutées avec la Boutique, y compris celles d’un fichier. Ouvrez-en une, cliquez sur **Supprimer**, puis sur **Vraiment supprimer ?** pour confirmer. Chacune indique d’où elle vient : une source de logiciels, comme Debian ou Raspberry Pi, ou un fichier.

Sous **De Lychee** se trouvent les applis de Lychee Desktop dont vous pouvez vous passer : Photos, Musique, Camera Studio, Pi Lab et Pit Crew. Si vous en avez supprimé une, ou l’avez désactivée lors de la configuration, réinstallez-la ici. Il faut pour cela une connexion Internet. Vos fichiers restent.

## Installer un paquet depuis un fichier
<!-- pages: file -->
Certains auteurs proposent leur appli sous forme de fichier se terminant par **.deb**. Double-cliquez dessus dans Fichiers, ou choisissez **Depuis un fichier** dans la Boutique, puis **Choisir un fichier…**.

La Boutique montre d’abord ce qu’il contient : le nom, la version, l’auteur et ce qui sera aussi installé ou supprimé. Tapez ensuite votre mot de passe et cliquez sur **Installer**.

- Un paquet peut tout modifier sur votre Pi, et ni Debian ni Lychee ne l’ont vérifié. N’installez que des paquets d’auteurs de confiance.
- Sur un site web, choisissez le fichier pour **arm64**. Un fichier pour **amd64** est destiné à un PC ordinaire.
- Pour le supprimer : ouvrez-le sous **Installées**, ou choisissez à nouveau le fichier. Un paquet absent du menu s’y trouve aussi, sous son propre nom.

## Applis de Flathub
**Flathub** est une grande collection d’applis, dont beaucoup viennent directement de leur éditeur et sont plus récentes que celles de Debian. Activez **Montrer les applis de Flathub** pour les voir parmi les autres, avec *Flathub* et leur taille sur la carte. Tant que vous ne le faites pas et n’en installez aucune, rien n’en est téléchargé.

- L’interrupteur est sous **Sources de logiciels**, qui apparaît quand **Avancé** est activé.
- Quand Debian et Flathub ont tous deux une appli, elle n’apparaît qu’une fois. Ouvrez-la et choisissez sous **Quelle version**. Celle de Debian est choisie d’abord et souvent plus petite ; celle de Flathub est souvent plus récente. Les deux ne partagent pas leurs réglages.
- La première appli apporte aussi des éléments que les applis de Flathub partagent, souvent 1 Go. La Boutique dit d’avance combien et s’il y a la place.
- Ouvrez une appli pour voir si Flathub a vérifié qui l’a faite, et ce qu’elle peut utiliser, comme vos fichiers ou Internet.
- Ces applis sont seulement pour vous, pas pour les autres personnes de ce Pi, et ne demandent pas de mot de passe.
- Quand vous en supprimez une, ses réglages restent, sauf si vous en décidez autrement. Les éléments partagés dont aucune autre appli n’a besoin peuvent partir aussi.

## Imprimer en 3D avec OrcaSlicer
**OrcaSlicer** fait d’un modèle 3D un fichier que votre imprimante comprend. Il vient de Flathub : vous le trouvez donc une fois **Montrer les applis de Flathub** activé ; il est alors aussi parmi les applis recommandées. Les noms des boutons sont donnés ici en anglais.

1. La première fois, il pose une question sur des certificats SSL : choisissez **Yes**. Choisissez ensuite votre région, votre imprimante (par exemple *Bambu Lab*) et votre filament. Vous n’avez pas besoin du *Bambu Network plug-in*.
2. Dans Fichiers, double-cliquez sur un fichier STL, 3MF ou STEP, puis cliquez sur **Slice plate**.
3. Cliquez sur la flèche à côté de **Print plate**, choisissez **Export plate sliced file** et cliquez sur le bouton. Enregistrez le fichier sur une clé USB. Branchez-la à l’imprimante et choisissez le fichier sur son écran.

- Une imprimante de Bambu Lab lit une clé en FAT32 ou exFAT. L’appli Lecteurs peut formater une clé ainsi.
- Envoyer directement d’un Pi à une imprimante de Bambu Lab n’est pas possible : Bambu Lab exige pour cela Bambu Connect, qui n’existe pas encore pour Linux (janvier 2027). Utilisez la clé, ou ouvrez le fichier sur un ordinateur avec Bambu Studio.

## Mises à jour
<!-- pages: updates -->
Tout ce qui peut être mis à jour est ici : vos applis, le système, Lychee Desktop et le **chargeur d’amorçage** (le programme de démarrage du Pi).

![La page Mises à jour](images/updates.png)

- **Tout mettre à jour** installe tout.
- **Installer les mises à jour automatiquement** le fait chaque jour en arrière-plan. Le chargeur d’amorçage n’est mis à jour qu’avec *Tout mettre à jour*.
- La Boutique demande parfois de **redémarrer le Pi** pour terminer.
- Si le Pi oublie les changements à chaque redémarrage (Paramètres → Démarrage et vitesse), les mises à jour attendent que vous le désactiviez.

## Tous les paquets
<!-- pages: packages -->
Pour ceux qui le veulent : activez **Avancé** en bas à gauche pour chercher dans tous les paquets, aussi ceux qui ne sont pas des applis, comme les bibliothèques et outils du terminal. Inutile au quotidien.

## Sources de logiciels
<!-- pages: sources -->
Aussi sous **Avancé** : **Sources de logiciels** montre d’où viennent les logiciels et les mises à jour. Celles dont Lychee a besoin portent la mention **Requis** ; vous pouvez désactiver les autres.

**Options**, chez Debian et Raspberry Pi, active ou désactive des parties de ces sources : logiciels supplémentaires, mises à jour intermédiaires, mises à jour de test et code source. Chacune dit à quoi elle sert. Avec **Code source** activé, `apt source nom` dans le Terminal récupère le code source d’un paquet. Ce dont chaque Pi a besoin est toujours activé.

Certains éditeurs ont leur propre source, pour que leur appli reçoive aussi des mises à jour :

1. Cherchez sur le site de l’éditeur comment l’installer sur **Debian**, et copiez les lignes pour le terminal.
2. Choisissez **Ajouter une source…**, collez-les et cliquez sur **Vérifier**. La Boutique les lit seulement et n’exécute rien.
3. La Boutique montre à qui est la source et combien de paquets elle contient. Tapez votre mot de passe et cliquez sur **Ajouter**. Installez ensuite l’appli par son nom.

- Qui gère une source peut tout changer sur votre Pi, y compris à chaque mise à jour. N’ajoutez que les sources d’éditeurs de confiance.
- **Supprimer** retire une source ajoutée ici. Ce que vous en avez installé reste, mais ne reçoit plus de mises à jour.
