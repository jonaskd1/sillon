# Sillon

Ton morceau Spotify sur un vinyle qui tourne, posé sur le bureau de ton Mac.

- Vinyle flottant avec la pochette, en trois tailles, ou le disque seul
- Lecture, précédent, suivant, aléatoire, répéter
- Mini barre autour de l'encoche, qui s'ouvre au survol
- Pochette en fond d'écran (au choix)
- Sans clé API ni compte à créer

## Installer

Il faut un Mac sous macOS 14 ou plus, et l'app Spotify. Dans le Terminal :

    xcode-select --install        # outils Swift, une seule fois (pas besoin de Xcode)
    git clone https://github.com/jonaskd1/sillon.git
    cd sillon
    ./build.sh install
    open /Applications/Sillon.app

Au premier lancement, clique sur **OK** pour autoriser Sillon à piloter Spotify.

## Utiliser

- Icône disque dans la barre des menus : commandes et réglages.
- Fenêtre vinyle : fais-la glisser pour la déplacer, double-clic sur le disque pour lecture/pause.
- Clic droit sur la fenêtre : réglages rapides et Quitter. Rouvrir l'app réaffiche la fenêtre.
- Répéter : un clic (icône verte) rejoue une fois, deux clics (icône avec le 1) met en boucle. Sillon doit rester ouvert ; évite le fondu enchaîné de Spotify.
- Encoche : survole pour ouvrir les commandes.

## Si le morceau ne se met plus à jour

La signature locale change à chaque compilation et macOS peut retirer l'autorisation :

    tccutil reset AppleEvents local.jonas.sillon

Relance Sillon puis clique sur OK.

## Limites

- Pas de widget macOS natif. L'option « Posée sur le bureau » le remplace.
- Fond d'écran : seul l'espace affiché change. Un fond animé ou en diaporama peut ne pas être restauré à l'identique.

Projet perso, sans lien avec Spotify.
