# entraille-discover

Habille **Discover** (`plasma-discover`) avec la DA Entraille, sur le modèle de la Configuration du système.

## Principe
L'interface est enfermée dans le programme, mais ses composants viennent de modules QML externes. `construire.sh` part de ceux
d'`entraille-configuration`, puis ajoute ce qui est propre à Discover ; l'appli les charge par `QML_IMPORT_PATH`. Ni les fichiers de
KDE ni les autres applis ne sont touchés.

- `adapter.py` : colonne sans flèche ni trait, fond uni, cartes arrondies sans contour, titres de groupe, en-tête qui déplace la
  fenêtre ; s'arrête si KDE a changé le passage visé.
- `ajouts/BoutonsFenetre.qml` : réduire, agrandir, fermer dans l'en-tête.
- `greffon/` : petit module C++ qui ajoute au titre la marque U+2060, pour qu'`entraille-decoration` retire sa barre. S'il ne se
  charge plus, l'appli garde sa barre de titre.
- Style Kvantum propre à l'appli (`EntrailleDiscover`) : celui d'`entraille-configuration`.

Laissés d'origine : bandeau coloré des fiches, cartes d'« À propos », pastilles des icônes Flatpak.

## Installation
```
./install.sh     # sans sudo ; fermer puis rouvrir l'appli
./uninstall.sh   # rend l'aspect d'origine
```
**Après une mise à jour de KDE ou de Qt**, l'appli s'ouvre avec son aspect d'origine (seul le style des boutons reste) : relancer
`install.sh`. `/usr/bin/plasma-discover` donne toujours l'original.

## Fichiers touchés
- `~/.local/bin/plasma-discover` (ajouté ; refus d'installer s'il en existe un autre)
- `~/.local/share/linuxaddon/entraille-discover/` (composants et empreinte de KDE)
- `~/.config/Kvantum/EntrailleDiscover/` (ajouté) et `kvantum.kvconfig`, section `[Applications]`, clé `EntrailleDiscover`
- `~/.cache/linuxaddon/entraille-discover/` (construction)

## Dépendances
- `entraille-configuration` : ses sources, dans le dépôt, servent à la construction ; il n'a pas besoin d'être installé.
- `entraille-variables` (couleurs, tailles), `entraille-kvantum` (style de départ), `entraille-decoration` (barre retirée).
- Pour compiler le greffon : `cmake`, `gcc-c++`, `qt6-qtbase-devel`, `qt6-qtdeclarative-devel`.
