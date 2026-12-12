# Sillon

Vinyle qui affiche et pilote le morceau en cours dans Spotify, sur Mac. Usage personnel.

## Installer ou mettre à jour

    ./build.sh install
    open /Applications/Sillon.app

Les outils en ligne de commande Swift suffisent (pas besoin de Xcode).

## Utiliser

- Icône disque dans la barre des menus : commandes et tous les réglages.
- Fenêtre vinyle : la faire glisser pour la déplacer, double-clic sur le disque pour lecture/pause.
- Clic droit sur la fenêtre : réglages rapides et Quitter. Rouvrir l'app réaffiche la fenêtre.
- Répéter : un clic (icône verte) = rejouer une fois, deux clics (icône avec le 1) = en boucle. Fonctionne tant que Sillon est ouvert (éviter le fondu enchaîné de Spotify).
- Encoche : survoler pour ouvrir les commandes.

## Si Spotify n'est plus lu après une mise à jour

La signature locale change à chaque compilation et macOS peut retirer l'autorisation :

    tccutil reset AppleEvents local.jonas.sillon

Relancer Sillon puis cliquer sur OK.

## Limites

- Pas de widget macOS natif : il faut Xcode. L'option « Posée sur le bureau » le remplace.
- Fond d'écran : seul l'espace affiché change. Un fond animé ou en diaporama peut ne pas être restauré à l'identique.
