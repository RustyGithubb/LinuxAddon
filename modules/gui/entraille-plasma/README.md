# entraille-plasma

Thème Plasma **Entraille** : fonds des panneaux, du dock, des menus et popups des widgets, des infobulles.
Étape 3 du thème Entraille.

## Aspect
- Fonds gris très sombre (28,28,28) avec contour blanc à 8 %. Ombre douce sur les popups, aucune sur les panneaux.
- Coins arrondis : popups, widgets et dock 10 px, infobulles 6 px.
- Barre du haut (panneau collé en haut) : carrée, sans arrondi.
- Barre du haut et dock **opaques** (pas d'effet de verre).
- Aucun effet de verre : flou et contraste désactivés (`plasmarc`), popups quasi opaques (97 %).
- Gestionnaire de tâches : aucun fond clair derrière les icônes des applis ouvertes (`widgets/tasks.svg` vide).
- Les couleurs du texte et des icônes suivent le schéma de couleurs système (module `entraille-couleurs`).
- Éléments non fournis (boutons, curseurs…) : thème Plasma par défaut (Breeze).

## Installation
```
./install.sh     # copie, sauvegarde le thème actuel, applique
./uninstall.sh   # restaure le thème d'origine
```
- Sans `sudo`.
- Dépendances : `plasma-apply-desktoptheme`, `kreadconfig6`.
- **`entraille-variables`** (requis) : valeurs du thème (couleurs, rayons, tailles, durées) lues à l'installation
  par `../entraille-variables/theme.py` (`~/.config/entraille/theme.json`, sinon valeurs de référence).
- Prévu pour aller avec `entraille-couleurs`.

## Modifier l'aspect
Réglages en haut de `generer.py`, puis `python3 generer.py && ./install.sh`.

## Fichiers touchés
- `~/.local/share/plasma/desktoptheme/Entraille/` (ajouté)
- `~/.config/plasmarc`, groupe `Theme`, clé `name`
- `~/.cache/plasma_theme_Entraille*` (cache vidé)
- `~/.local/state/linuxaddon/entraille-plasma/sauvegarde`
