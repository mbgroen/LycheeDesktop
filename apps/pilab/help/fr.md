# Aide de Pi Lab

## Les broches
<!-- pages: pins -->
Le Pi a 40 broches pour brancher LED, boutons et capteurs. Pi Lab les montre toutes. Cliquez sur une broche pour voir son rôle.

![Pi Lab avec le plan des broches](images/pins.png)

Pour une broche GPIO, vous choisissez :

- **Entrée** : mesurer quelque chose, comme un bouton.
- **Sortie** : allumer et éteindre quelque chose, comme une LED.
- **PWM** : faire varier une LED ou la vitesse d’un moteur.

Avec Entrée ou Sortie, vous voyez un exemple en Python à **copier** ou ouvrir dans l’éditeur. **Annuler les changements** remet chaque broche modifiée par Pi Lab.

Au clavier, **Tab** mène aux broches et les **flèches** en choisissent une.

## En sécurité
Les broches fonctionnent en **3,3 volts**. Ne branchez jamais 5 volts sur une broche GPIO et mettez toujours une résistance avant une LED. En cas de doute, éteignez le Pi avant de déplacer des fils.

## Interfaces
<!-- pages: interfaces -->
Activez ou désactivez **I²C**, **SPI**, **série** et **1-Wire** : les moyens du Pi pour parler aux capteurs et autres pièces. Un redémarrage est parfois nécessaire. À droite, vous voyez ce qui est branché : capteurs, caméra, HAT (carte d’extension) ou appareil PCIe.

## Premiers projets
<!-- pages: projects -->
De petits projets pour commencer, d’une LED clignotante à un capteur de température. Chacun dit ce qu’il faut et comment le brancher. **Voir sur le plan des broches** marque les broches à utiliser, et vous pouvez ouvrir le code dans votre éditeur.

![Les premiers projets](images/projects.png)
