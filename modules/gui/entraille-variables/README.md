# entraille-variables

Variables du thème **Entraille** : une seule source pour les couleurs, opacités, rayons, tailles et durées
partagées par les modules (fenêtres, décoration, Plasma, Kvantum, GTK, Firefox, couleurs, animations, îlot,
dock, lanceur). Base de la future interface de réglage du thème.

## Fonctionnement
- `theme.json` : valeurs de référence, par section (`couleurs`, `opacites`, `formes`, `animations`, `matiere`,
  `ilot`…). Chaque clé est unique toutes sections confondues.
- `~/.config/entraille/theme.json` : réglages de l'utilisateur, copiés à l'installation, prioritaires sur la
  référence (clés absentes : valeur de référence).
- Les fichiers des modules contiennent des repères `@@cle@@` (ou `@@cle:filtre@@`), remplacés par `theme.py`
  au moment de l'installation de chaque module (sur la copie installée, jamais dans le dépôt). Les générateurs
  Python (`generer.py`) importent `theme.py` directement.
- Filtres : `rgb` (`236,95,88`), `rgbe` (`236, 95, 88`), `qml` (`236 / 255, …` pour `Qt.rgba`), `fonce`
  (× 0,8, boutons appuyés), `verre` (matière → `true` / `false`), `floue` (verre ou aquarelle → `true`) ; enchaînables : `@@rouge:fonce:rgbe@@`.
- Un changement de valeur prend effet en réinstallant les modules concernés (`./install.sh`).
- **Matière** (section `matiere`, une seule pour toutes les interfaces) : `opaque`, `transparent`, `verre`
  (flou de ce qui est derrière, demandé à KWin par la fenêtre) ou `aquarelle` (fond d'écran flouté) ;
  `matiere_opacite`, `matiere_flou`, `matiere_saturation`. `qml/Matiere.qml` dessine ce fond pour une surface
  arrondie : les modules qui l'utilisent le copient dans leurs fichiers QML puis le rendent avec `theme.py`.
- `variables.toml` (racine du dépôt) reste l'inventaire des valeurs et de leurs usages.

```
theme.py valeur rouge:rgb     # 236,95,88
theme.py rendre <dossier>     # remplace les @@…@@ sur place
```

## Installation
```
./install.sh     # copie theme.json dans ~/.config/entraille/ (garde un fichier existant)
./uninstall.sh   # retire ~/.config/entraille/theme.json
```
- Sans `sudo`. Dépendance : `python3`.
- Requis par : entraille-couleurs, entraille-fenetres, entraille-decoration, entraille-plasma,
  entraille-kvantum, entraille-gtk, entraille-firefox, entraille-animations, entraille-ilot, entraille-dock,
  entraille-lanceur (ils lisent `theme.py` dans ce dossier ; sans `~/.config/entraille/theme.json`, ils
  prennent les valeurs de référence).

## Fichiers touchés
- `~/.config/entraille/theme.json` (ajouté)
