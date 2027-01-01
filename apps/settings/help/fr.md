# Aide des Paramètres

## S’y retrouver
Les Paramètres s’ouvrent sur la vue d’ensemble : ce Pi, ce qui est à vérifier (des mises à jour ou un disque presque plein, par exemple) et les réglages actuels du réseau, du son et de l’apparence. Cliquez sur une ligne pour la modifier.

![La vue d’ensemble des Paramètres](images/overview.png)

- **Tapez ce que vous cherchez** dans *Chercher un paramètre*, par exemple « wifi » ou « mot de passe ». Entrée ouvre le premier résultat. Le champ de recherche est au-dessus de la liste sur chaque page.
- Compass (**Super+Espace**) trouve aussi ces pages : tapez-y le mot et ouvrez la page aussitôt.
- Cliquez sur une page pour l’ouvrir. Tous les groupes restent à gauche, et celui qui est ouvert montre ses pages.
- **Vue d’ensemble**, en haut de la liste, ramène au début.

Au clavier : les flèches choisissent une page, Entrée l’ouvre, **Alt+Gauche** revient, **Ctrl+F** cherche et **F1** ouvre cette aide. Le bouton **?** ouvre l’aide sur la page actuelle.

## Apparence
<!-- pages: appearance -->
- **Clair ou sombre** : *Automatique* est sombre du coucher au lever du soleil. Le lieu est la ville de votre fuseau horaire ; un fuseau sans ville est sombre de 20:00 à 7:00.
- **Thème** : colore la barre du haut, le Dock, les fenêtres et les applis, avec un fond assorti.
- **Taille du texte** et **Fond d’écran** : le paysage du thème ou votre image du dossier Images.
- **Dock** : *Remettre les applis standard* annule vos changements. Pour ajouter ou retirer une appli, faites un clic droit dessus dans le Dock.
- **Corbeille** : choisissez si elle apparaît dans le Dock ou sur le bureau. Dans Fichiers, elle est toujours visible.

![La page Apparence](images/appearance.png)

## Vos propres thèmes
**Changer les couleurs…** (page Apparence) crée un thème à partir de l’actuel :

1. Commencez par la **Couleur du thème** : réglez *Couleur*, *Intensité* et *Luminosité*, ou tapez un code comme `#B8304F`. Les autres couleurs suivent.
2. Pas encore bon ? Cliquez sur un autre point et changez aussi cette couleur. Elle ne suivra plus. *Jour* et *Nuit* montrent les deux paysages.
3. Tapez un nom et choisissez **Enregistrer comme mon thème**. Il apparaît à côté des intégrés et s’applique aussitôt. Pour le modifier, choisissez à nouveau *Changer les couleurs…* et gardez le nom.

![Changer les couleurs d’un thème](images/theme-editor.png)

À quoi servent les couleurs :

- **Couleur du thème** : boutons et éléments choisis. Le texte blanc doit y rester lisible.
- **Teinte foncée** et **Teinte claire** : texte coloré et fond doux derrière.
- **Ciel**, **Soleil** et **Collines** : le paysage de jour. La nuit, en mode sombre, il a ses couleurs, avec une lune.

La croix sur l’image de votre thème le supprime.

**Partager un thème** : *Enregistrer le thème dans un fichier* crée un fichier à donner. **Ajouter un thème** en ajoute un. Il ne contient qu’un nom et des couleurs, l’essayer est sans risque.

## Écrans
<!-- pages: screens -->
Choisissez la **résolution**, la **taille du texte et des boutons** et la **rotation** de chaque écran. Avec deux écrans, placez-les comme sur votre bureau, choisissez l’**Écran principal** (barre du haut et Dock) ou **dupliquez les écrans**, pour un projecteur par exemple.

Un écran branché fonctionne aussitôt, à côté des autres et avec une taille de texte adaptée (★). Vos réglages sont **mémorisés pour ces écrans** : à la maison, au travail et avec un projecteur, cela peut différer. Après un changement, on vous demande si l’image est bonne ; sans réponse, retour après 15 secondes.

**Super+P**, ou la touche écran, passe entre écrans côte à côte, le même partout, l’autre écran seul et celui du Pi seul. **Disposer automatiquement** repart de zéro.

Sur un Raspberry Pi 4, **4K à 60 images par seconde** rend plus fluide un écran 4K sur la première prise HDMI.

## Wi-Fi et réseau
<!-- pages: network -->
Sous **Réseaux Wi-Fi à proximité**, choisissez un réseau : cliquez dessus et tapez son mot de passe. Un cadenas indique qu’il faut un mot de passe ; pour un réseau *connu*, le Pi l’a encore. Le **panneau rapide** en haut à droite montre les mêmes réseaux. Vous trouvez aussi ici :

- le **nom** du Pi et son **adresse**, avec un code à scanner avec le téléphone ;
- les réseaux Wi-Fi connus : le premier de la liste à proximité est utilisé ; vous pouvez les oublier ou rejoindre un **réseau masqué** ;
- le **Pays du Wi-Fi** ;
- **Le Wi-Fi économise l’énergie** : désactivez-le si le Wi-Fi se coupe ;
- une **Adresse fixe**, pour un Pi serveur. Avec une mauvaise adresse, seuls un écran et un clavier permettent d’y accéder.
- une **adresse à lui**, pour un câble relié directement à un autre ordinateur, et un **serveur proxy**, si votre école ou entreprise le demande.

## VPN
<!-- pages: vpn -->
Avec un VPN, le Pi passe par le serveur d’un fournisseur, ou rejoint le réseau du travail ou de la maison. Un seul à la fois.

Téléchargez le fichier de votre fournisseur (WireGuard, `.conf`, ou OpenVPN, `.ovpn`) et cliquez sur **Choisir un fichier…**. Des certificats séparés ? Mettez-les dans le même dossier. Après l’ajout, cliquez sur **Connecter** ; un bouclier dans la barre du haut indique qu’il est actif. Avec WireGuard, vous pouvez aussi tout remplir **À la main…**.

- Les commandes du fichier ne sont jamais exécutées ; les Paramètres disent lesquelles sont ignorées.
- Vos clés et mot de passe sont enregistrés de sorte que seul le système les lise. Vous pouvez ensuite supprimer le fichier.
- Quand tout le trafic passe par le VPN, rien ne le contourne tant qu’il est connecté. Si la connexion tombe, le trafic reprend le chemin normal.
- Avec OpenVPN, vous choisissez si tout le trafic y passe ou seulement celui du réseau du VPN.
- Ce que vous avez activé dans **Accès à distance** reste joignable par le VPN. Le pare-feu bloque le reste.

## Comptes en ligne
<!-- pages: accounts -->
Connectez-vous une fois : **Courriel** et **Agenda** utilisent le compte. Choisissez le type sous **Ajouter un compte** :

- **Google** : vous vous connectez dans votre navigateur. Les Paramètres ne voient jamais votre mot de passe.
- **iCloud** : courrier et agenda ensemble, avec un mot de passe pour application. Créez-le sur account.apple.com, sous Connexion et sécurité. Celui de votre compte Apple ne fonctionne pas.
- **Nextcloud** : les agendas, avec un mot de passe d’application créé dans Paramètres → Sécurité de votre Nextcloud.
- **Autre courrier** et **Autre agenda** : tout fournisseur avec IMAP ou CalDAV. Les serveurs de courrier se trouvent tout seuls ; pour cela, seule la partie après le @ est envoyée à la liste de Thunderbird. Rien trouvé ? Utilisez **Serveurs à la main…**.

Le mot de passe est d’abord essayé, et seulement par une connexion sécurisée. Il est dans le trousseau de ce Pi, pas dans un fichier. Pour un compte qui a les deux, vous pouvez choisir **L’utiliser dans Courriel** et **L’utiliser dans Agenda**.

Mot de passe changé ? Cliquez sur **Nouveau mot de passe…**. Supprimer un compte l’enlève de ce Pi ; votre courrier et vos rendez-vous restent chez le fournisseur.

Microsoft (Outlook, Hotmail) n’y est pas : Microsoft exige une connexion que Courriel n’a pas. Lisez ce courrier dans le navigateur. Les contacts et les fichiers d’un compte ne sont pas utilisés.

## Courriel : messages non lus et réglages
**Pas encore lu** : un message en caractères gras, avec un trait de couleur devant. Un message compte comme lu dès que vous l'ouvrez. Pour le garder pour plus tard, faites un clic droit dessus et choisissez **Marquer comme non Lu**.

Les réglages sont dans Courriel même : cliquez sur le bouton aux trois traits, puis sur **Préférences**.

- **Sélectionner automatiquement le message suivant** est désactivé ici. S'il est activé, Courriel ouvre de lui-même le message le plus récent, qui compte alors comme lu.
- **Afficher l’aperçu de la conversation** montre les premiers mots de chaque message dans la liste.
- **Vérifier s’il y a de nouveaux messages après la fermeture** vous prévient aussi quand la fenêtre est fermée. Courriel continue alors de tourner et utilise un peu de mémoire.
- **Comptes**, dans le même menu, contient votre signature et la quantité d'anciens messages à télécharger.

**Les images d'un message ne s'affichent pas ?** C'est voulu : les charger apprend à l'expéditeur que vous lisez le message. Cliquez sur **Afficher** si vous lui faites confiance.

## Accès de l’extérieur
<!-- pages: access -->
- **SSH** et **VNC** : utiliser ce Pi depuis un autre ordinateur, en terminal ou avec tout le bureau.
- **Partager des dossiers** : ouvrir un dossier sur un Mac ou un PC. Choisissez d’abord un **Mot de passe de partage** (différent de celui de connexion), puis **Choisir un dossier…** et si les autres peuvent seulement lire ou aussi modifier.

Sur Mac, le Pi apparaît dans le Finder sous *Réseau* ; sous Windows, tapez `\\` et le nom du Pi dans la barre d’adresse de l’Explorateur.

**VNC ne se connecte plus, ou votre appli VNC signale un autre Pi ?** Elle se souvient peut-être encore du Pi d’avant une réinstallation ou un changement de nom. Retirez-y le Pi de la liste et connectez-vous au nom indiqué sur la page **Réseau**. Si vous n’avez rien changé, n’acceptez pas l’avertissement.

**Copier et coller par VNC** fonctionne dans les deux sens, si votre application VNC partage son presse-papiers. Si rien n'arrive, cherchez *presse-papiers* ou *clipboard* dans les réglages de cette application. Certaines applications plus anciennes ne transmettent que les lettres d'Europe occidentale, et pas les émojis.

![La page Accès à distance](images/access.png)

## Pare-feu
<!-- pages: firewall -->
Sur la page *Accès de l’extérieur*.

Le **pare-feu** empêche les autres ordinateurs de se connecter à celui-ci. Ce que vous activez dans **Accès à distance** (SSH, VNC, dossiers partagés) reste accessible, comme les imprimantes et haut-parleurs. Un serveur installé par vous ne l’est pas tant que le pare-feu est actif. Vous avez votre propre pare-feu ? Il reste tel quel et le bouton ne fonctionne pas.

## Son
<!-- pages: sound -->
Choisissez la sortie du son et le micro, réglez le volume, la balance gauche-droite et le volume de chaque appli pendant qu’elle joue. Le **Son d’alerte** retentit à l’arrivée d’une notification.

![La page Son](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**Pour ajouter un appareil**, mettez-le en mode d’association (voir sa notice) et cliquez sur **Associer** à côté. S’il demande un code, la question apparaît en haut à droite.

Un appareil déjà ajouté peut être connecté, déconnecté, renommé, ou **Oublier cet appareil**. Pour le réutiliser, associez-le à nouveau.

## Souris et clavier
<!-- pages: input -->
Réglez la vitesse du pointeur et du double-clic, choisissez le défilement naturel (comme sur un téléphone) et inversez les boutons pour les gauchers. Pour le clavier : quand et à quelle vitesse une touche maintenue se répète. La **disposition** est sous *Langue et heure*.

S’il y a un **pavé tactile**, il a sa vitesse et son défilement : toucher pour cliquer (deux doigts : clic droit), toucher et glisser, comment faire un clic droit en appuyant, l’ignorer pendant la saisie et le couper quand une souris est branchée. Défilez à deux doigts. Le zoom par pincement fonctionne dans les applis qui le gèrent, comme le navigateur ; changer de fenêtre à trois ou quatre doigts n’est pas possible.

**Les touches de luminosité, son et média** d’un clavier fonctionnent seules et montrent brièvement ce qui change. Les touches média commandent ce qui joue, comme Musique ou une vidéo du navigateur. La touche mode avion coupe et réactive Wi-Fi et Bluetooth.

**Copier et coller** fonctionne partout de la même façon : sélectionnez du texte et appuyez sur **Ctrl+C** pour copier, **Ctrl+X** pour couper et **Ctrl+V** pour coller, ou faites un clic droit pour ouvrir un menu (au clavier : la touche Menu ou Maj+F10). Dans le terminal, c'est **Ctrl+Maj+C** et **Ctrl+Maj+V**. Ce que vous avez copié reste disponible quand vous fermez le programme d'origine, jusqu'à ce que vous copiiez autre chose ou fermiez la session. Un mot de passe ne peut pas être copié depuis son champ, et ce que copie un gestionnaire de mots de passe n'est pas conservé.

## Raccourcis clavier
<!-- pages: shortcuts -->
Sur la page *Souris et clavier*.

Cliquez sur un raccourci et appuyez sur les nouvelles touches. **Échap** annule et **Retour arrière** le désactive. Utilisez Super, Ctrl ou Alt avec une autre touche. Sous **Lancer une appli**, vous donnez à une appli son raccourci.

Quelques utiles : **Super+Espace** ouvre Boussole, **Super+D** montre le bureau, **Super+L** verrouille l’écran.

## Imprimantes
<!-- pages: printers -->
Les imprimantes du réseau ou USB sont trouvées seules. Cliquez sur **Ajouter une imprimante…**, puis sur **Ajouter** à côté de la vôtre. Ici vous imprimez aussi une **Page de test**, la mettez **Par défaut**, voyez son encre et annulez les travaux.

Pas dans la liste ? Vérifiez qu’elle est allumée, en USB ou sur le même réseau que le Pi.

## Applis par défaut
<!-- pages: defaults -->
Choisissez quelle appli ouvre pages web, courriel, musique, vidéo, images et texte. Sous **Un type de fichier**, choisissez une autre appli pour un type donné. Les fichiers RTF s'ouvrent dans LibreOffice Writer s'il est installé, sinon dans **Éditeur de texte**.

En dessous, choisissez ce qui se passe quand vous branchez un lecteur : une notification, l'ouvrir dans Fichiers ou rien. Les lecteurs eux-mêmes sont dans l'appli **Lecteurs** : ouvrir, éjecter, renommer et formater.

## Notifications
<!-- pages: notifications -->
- **Ne pas déranger** : ni fenêtres ni son. Les messages attendent dans le panneau rapide en haut à droite.
- **Afficher sur l’écran verrouillé** : qui voit l’écran peut lire l’appli et le titre.
- **Applis** : désactivez les notifications d’une appli. Elle apparaît ici après sa première notification.
- **Nombres dans le Dock** : une icône montre combien de nouvelles notifications a son appli, jusqu’à ce que vous ouvriez l’appli ou le panneau rapide. Courriel montre ses e-mails non lus, tels qu’il les a vus la dernière fois. Pas de nombres avec *Ne pas déranger*, ni pour une appli désactivée ici.

## Personnes
<!-- pages: users -->
Ajoutez des personnes, supprimez-les, changez noms et mots de passe et placez-les dans des **groupes** qui donnent des droits en plus. Pour modifier, un administrateur clique d’abord sur **Déverrouiller pour modifier** avec son mot de passe. Un *administrateur* peut tout changer ; un *utilisateur standard* peut utiliser le Pi sans changer ses réglages.

## Connexion
<!-- pages: system -->
Sur la page *Personnes*.

Changez votre **mot de passe** et choisissez si le Pi le demande au démarrage. *Demander quand même le mot de passe* démarre seul, mais sur l’écran verrouillé.

Quelqu’un d’autre veut utiliser le Pi un moment ? Verrouillez l’écran et choisissez **Changer de personne** en bas à droite. Vos programmes restent ouverts et personne d’autre n’y a accès ; la musique continue jusqu’à ce que quelqu’un d’autre se soit connecté. Sur l’écran de connexion, choisissez votre nom pour reprendre où vous en étiez. Avant de redémarrer ou de s’éteindre, le Pi dit qui est encore connecté.

Vous utilisez **VNC** ? La connexion s’arrête quand l’autre personne se connecte. Reconnectez-vous avec le nom d’utilisateur et le mot de passe de la personne à l’écran.

## Alimentation et verrouillage
<!-- pages: power -->
Choisissez après combien de temps l’écran s’éteint, quand le mot de passe est demandé et ce que fait le **Bouton d’alimentation**. Le maintenir quelques secondes éteint toujours le Pi. **Super+L** verrouille aussitôt.

Un Pi sans écran utilisé par VNC n’a rien à éteindre : son écran reste allumé et se verrouille tout de même à l’heure choisie.

Avec **Complètement éteint après l’arrêt**, le Pi éteint ne consomme presque rien. Ne l’utilisez pas avec une carte d’extension qui a toujours besoin de courant.

## Accessibilité
<!-- pages: accessibility -->
Facilite la vue, l’écoute et la saisie.

- **Vue** : contraste élevé, texte plus grand, pointeur plus grand et loupe : maintenez **Super** (la touche Windows) et faites défiler. **Moins de mouvement** désactive les animations.
- **Ouïe** : le lecteur d’écran Orca lit à voix haute ce que vous atteignez avec Tab et les flèches. Il est installé à la première activation.
- **Saisie** : un clavier visuel ; les *touches rémanentes* permettent d’appuyer sur Maj, Ctrl ou Alt avant l’autre touche ; les *touches lentes* ne comptent une touche que maintenue un instant. Avec **Toujours avec un écran tactile**, le clavier apparaît de lui-même.

## À propos de ce Pi
<!-- pages: about -->
Le modèle du Pi, sa mémoire et les versions du système et de Lychee Desktop. **Ouvrir Market** mène aux mises à jour du système et des applis.

## Langue et heure
<!-- pages: region -->
Choisissez la **langue** des menus, dates et nombres, le **clavier**, le **fuseau horaire** et le pays du Wi-Fi. La date et l’heure se règlent dans le calendrier sous l’horloge.

L’**Horloge** est en 24 heures (14:30) ou 12 heures (2:30 PM), et le **Premier jour de la semaine** est lundi, samedi ou dimanche. *Automatique* suit la langue. Les deux agissent aussitôt : barre du haut, calendrier, écrans de verrouillage et de connexion. GNOME Agenda suit aussi les 12 ou 24 heures, mais commence la semaine comme la langue.

## Démarrage et vitesse
<!-- pages: boot -->
Pour ce qui se passe au démarrage :

- démarrer sur le bureau ou en mode texte, avec image ou texte ;
- **Garder les journaux après un redémarrage**, pour comprendre pourquoi le Pi a planté ;
- **Démarré depuis** : le disque sur lequel le Pi fonctionne en ce moment ;
- **Essayer d’abord** : si le Pi essaie d’abord la carte SD, le SSD ou un disque USB ;
- mettre à jour le **chargeur d’amorçage** ;
- un processeur plus rapide (seulement bien refroidi) et du matériel en plus : carte son, récepteur infrarouge ou module horloge.

La plupart des changements agissent après redémarrage.

## Performances
<!-- pages: performance -->
Sur la page *Démarrage et vitesse*.

Voyez la température, donnez plus de courant aux appareils USB sur un Pi 5 (seulement avec l’alimentation officielle 27 W ou une de 5 A) ou installez un ventilateur de boîtier.

**Oublier les changements au redémarrage** remet le Pi comme avant à chaque redémarrage, par exemple en classe. Tout ce que vous enregistrez ensuite est perdu, aussi documents et photos. Les fichiers sur USB restent. Désactivez-le sur la même page ; il faut redémarrer.

## Avancé
<!-- pages: advanced risky -->
Ce dont peu de gens ont besoin. Laissez un réglage tel quel si vous ne savez pas ce qu’il fait.

La première partie est sans danger : se connecter par un câble série, les noms des adaptateurs réseau, démarrer ou installer par le réseau, et une vieille télévision. **Démarrer depuis le réseau** n’agit que si aucun disque ne contient de système.

Sous **Peut faire des dégâts**, une erreur peut vous coûter le système : chaque réglage dit donc ce qui peut mal tourner et demande encore une fois. Faites d’abord une sauvegarde.

- **Réinitialiser le chargeur d’amorçage** aide quand le Pi démarre mal après un changement de son programme de démarrage.
- **Versions de test (bêta)** donne des mises à jour inachevées. On ne revient pas simplement aux anciennes versions.
- **Administrateur sans mot de passe** laisse chaque programme modifier tout le Pi. L’activer demande votre mot de passe ; le désactiver, non.
