# Aide de Camera Studio

## Prendre une photo
<!-- pages: photo -->
À gauche se trouve ce que voit la caméra, à droite les réglages. Choisissez **Photo** en bas à gauche et cliquez sur le bouton rond, ou appuyez sur la barre d’espace. La photo est enregistrée dans **Images**. La petite image en bas à droite ouvre la dernière prise.

Avec le **Retardateur**, vous avez 3 ou 10 secondes pour vous mettre dans l’image. Un second clic sur le bouton l’annule.

## Enregistrer une vidéo
<!-- pages: video -->
Choisissez **Vidéo** et cliquez sur le bouton rond ; cliquez encore pour arrêter. La vidéo est enregistrée dans **Vidéos**, en MP4, lisible sur tout téléphone et ordinateur. Sous **Microphone**, vous choisissez d’où vient le son, ou **Sans son**. Si vous fermez la fenêtre pendant l’enregistrement, la vidéo est d’abord sauvegardée.

## Faire un time-lapse
<!-- pages: timelapse -->
Un time-lapse montre en quelques secondes ce qui dure des heures : des nuages, une plante, une imprimante 3D. Choisissez la fréquence des photos et le moment de l’arrêt, puis cliquez sur le bouton rond. À la fin, les photos deviennent une vidéo dans **Vidéos**. D’ici là, elles y sont dans un dossier et ne sont pas perdues en cas de coupure de courant.

Laissez la fenêtre ouverte et le Pi allumé. L’écran peut s’éteindre ou se verrouiller.

## L’image
- **Taille de l’image** : plus grand est plus net, mais demande plus au Pi et au disque. 1280 × 720 est un bon choix pour la vidéo.
- **fps** est le nombre maximal d’images par seconde que la caméra peut envoyer. Avec peu de lumière, une caméra en envoie souvent moins, et la vidéo paraît moins fluide. Plus de lumière aide.
- **Comme dans un miroir** ne change que ce que vous voyez dans la fenêtre. Ce que vous enregistrez n’est jamais inversé.
- Sous **Image** se trouve seulement ce que votre caméra sait régler, comme la luminosité, la netteté ou le zoom. **Revenir à la normale** l’annule.

## Quand il n’y a pas d’image
- Un seul programme à la fois peut utiliser une caméra. Fermez par exemple un appel vidéo dans le navigateur et choisissez **Réessayer**.
- Branchez une caméra USB directement sur le Pi, pas sur un hub.
- Une caméra USB n'est pas vue ? **Chercher à nouveau** éteint puis rallume les ports USB vides, comme si vous la rebranchiez.
- Un module caméra sur nappe : éteignez le Pi avant de le brancher et vérifiez que la nappe est droite et bien fixée des deux côtés. Il est détecté au démarrage du Pi.
- Avec un module caméra, les photos ont la taille que vous choisissez, 1920 × 1080 au maximum.
