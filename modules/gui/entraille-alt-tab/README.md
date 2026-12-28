# entraille-alt-tab

Sélecteur de fenêtres (Alt+Tab) dans le style de Spotlight : miniatures, icône et titre.

## Fonctionnement
- Alt+Tab bref : change de fenêtre sans rien afficher (KWin n'ouvre le sélecteur qu'après 90 ms).
- Alt maintenu : **1 à 9** (ou la rangée AZERTY sans Maj) choisit directement ; **lettres** = filtre (les autres
  fenêtres s'estompent, la première qui convient est choisie), Retour arrière efface ; **Suppr** ferme la fenêtre
  choisie ; flèches, clic, croix au survol, Échap.
- 6 colonnes et 3 rangées au plus, puis défilement. Rien en mémoire sélecteur fermé.

## Installation
- `install.sh` : paquet KWin `entraille_alt_tab`, choisi dans `kwinrc [TabBox] LayoutName` (valeur d'origine dans
  `~/.local/state/linuxaddon/entraille-alt-tab/origine`, vide = absente). `uninstall.sh` la rend. Sans `sudo`.
- KWin garde en mémoire la première version affichée : une mise à jour peut demander de rouvrir la session.

## Dépendances
`entraille-variables` (valeurs du thème, dont `largeur_alt_tab` et la palette de Spotlight).
