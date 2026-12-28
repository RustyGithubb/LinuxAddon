# entraille-presse-papiers

Historique du presse-papiers ouvert par **Windows+V**, dans la palette de Spotlight.

## Fonctionnement
- Historique de KDE (Klipper) : rien n'est stocké par ce module ; durée et taille se règlent dans KDE.
- Taper = rechercher ; ↑ ↓ ; **Entrée** ou clic : l'élément redevient le contenu du presse-papiers, à coller avec
  Ctrl+V ; **Suppr** retire (curseur en fin de champ) ; **Ctrl+D** ou l'étoile : favori ; **Tab** : favoris seuls.
- Images en vignette. Lignes créées à l'ouverture seulement.

## Installation
- `install.sh` : widget sans icône `org.entraille.pressepapiers` dans la barre du haut, raccourci Windows+V. Celui de
  la fenêtre de KDE est libéré (codes d'origine dans `~/.local/state/linuxaddon/entraille-presse-papiers/raccourci`)
  et rendu par `uninstall.sh`. Redémarrage de Plasma nécessaire. Sans `sudo`.

## Dépendances
`entraille-variables` (valeurs du thème, `Matiere.qml`, `Ressort.qml`) ; un panneau en haut ; `gdbus` (glib2).
