# entraille-moniteur

Habille le **Moniteur du système** (`plasma-systemmonitor`) avec la DA Entraille : même fenêtre et même colonne que Discover,
graphiques aux couleurs du thème, tableaux à plat.

## Principe
`construire.sh` part des composants d'`entraille-discover`, puis ajoute ceux du Moniteur (`ksysguard`) ; l'appli les charge par
`QML_IMPORT_PATH`. Ni les fichiers de KDE ni les autres applis ne sont touchés.

- `adapter.py` : graphiques, cellules et sélection des tableaux, barre d'outils ; s'arrête si KDE a changé le passage visé.
- `ajouts/Teintes.qml` : bleu, vert, orange, violet, rouge, jaune du thème jusqu'à 6 mesures, teintes réparties au-delà. Les couleurs
  choisies à la main dans l'appli sont gardées.
- `composants/desktop/HorizontalHeaderView.qml` : titres de colonnes sans cases.
- Style Kvantum propre à l'appli (`EntrailleMoniteur`) : celui d'`entraille-configuration`.

Laissés d'origine : barre du tableau « Applications » dans l'Aperçu, fond des anneaux et des barres, cadres du mode modification
(les composants des graphiques sont intégrés aux bibliothèques de KDE, hors d'atteinte ; un greffon qui les remplace fait planter
l'appli).

## Installation
```
./install.sh     # sans sudo ; fermer puis rouvrir l'appli
./uninstall.sh   # rend l'aspect d'origine
```
**Après une mise à jour de KDE ou de Qt**, l'appli s'ouvre avec son aspect d'origine (seul le style des boutons reste) : relancer
`install.sh`. `/usr/bin/plasma-systemmonitor` donne toujours l'original.

## Fichiers touchés
- `~/.local/bin/plasma-systemmonitor` (ajouté ; refus d'installer s'il en existe un autre)
- `~/.local/share/linuxaddon/entraille-moniteur/` (composants et empreinte de KDE)
- `~/.config/Kvantum/EntrailleMoniteur/` (ajouté) et `kvantum.kvconfig`, section `[Applications]`, clé `EntrailleMoniteur`
- `~/.cache/linuxaddon/entraille-moniteur/` (construction)

## Dépendances
- `entraille-discover` et `entraille-configuration` : leurs sources, dans le dépôt, servent à la construction ; ils n'ont pas besoin
  d'être installés.
- `entraille-variables` (couleurs, tailles), `entraille-kvantum` (style de départ), `entraille-decoration` (barre retirée).
- Pour compiler le greffon de fenêtre : `cmake`, `gcc-c++`, `qt6-qtbase-devel`, `qt6-qtdeclarative-devel`.
