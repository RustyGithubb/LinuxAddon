# entraille-chargement

Écran affiché à l'ouverture de session, le temps que le bureau se charge : écran noir (celui où finit `entraille-connexion`)
d'où le fond d'écran apparaît à vitesse constante. Rien d'autre à l'écran ; KWin le fond ensuite dans le bureau, sur la même image.
Les étapes de KDE ne sont pas suivies : elles arrivent groupées, en une seconde environ.

Le fond est celui du bureau (`fond-ecran.sh`), relu à chaque ouverture. Durée du fondu :
`duree_fondu` × 3 de `theme.json`, lue à l'installation. Pas de matière ici : aucune surface à dessiner.

## Installation
```
./apercu.sh      # sans installer
./install.sh
./uninstall.sh   # rend l'écran d'origine
```
Sans `sudo`.

## Dépendances
- **`entraille-variables`** (requis) : durée du fondu et recherche du fond d'écran.

## Fichiers touchés
- `~/.local/share/plasma/look-and-feel/org.entraille.chargement/` (ajouté)
- `~/.config/ksplashrc` : `[KSplash] Engine`, `Theme`
- `~/.local/state/linuxaddon/entraille-chargement/` (réglage d'origine)

## Limites
- Plusieurs écrans : le fond du bureau principal est utilisé partout.
