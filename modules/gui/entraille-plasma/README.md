# entraille-plasma

Thème Plasma **Entraille** : fonds des panneaux, du dock, des menus et popups des widgets, des infobulles.
Étape 3 du thème Entraille.

## Aspect
- Fonds gris très sombre (28,28,28) avec contour blanc à 8 %. Ombre douce sur les popups, aucune sur les panneaux.
- Coins arrondis : popups `rayon_ilot` (28 px, comme l'îlot déplié ; contenu à 16 px du bord, ombre qui suit l'arrondi),
  widgets et dock 10 px, infobulles 6 px.
- Onglet actif : pastille bleue des réglages actifs de l'îlot (`bleu_ilot`, rayon 15 px).
- Barre du haut (panneau collé en haut) : carrée, sans arrondi.
- Popups : matière commune du thème (`matiere` de `entraille-variables`). Opaque : quasi opaques
  (`opacite_popups`, 97 %) ; transparent : teinte à `matiere_opacite`, sans flou ; verre et aquarelle : teinte à
  `matiere_opacite` et flou de KWin derrière (`plasmarc`, `@@matiere:floue@@` ; un popup ne peut pas afficher le
  fond d'écran, l'aquarelle s'y replie sur le verre). Verre dégradé : même fondu haut → bas que les autres surfaces. Jamais de contraste.
- Panneaux (barre du haut, dock) : fond SVG opaque, mais jamais visible ni flouté : l'îlot et le dock passent
  leur panneau en « sans fond » et dessinent eux-mêmes leur matière.
- Gestionnaire de tâches : aucun fond clair derrière les icônes des applis ouvertes (`widgets/tasks.svg` vide).
- Les couleurs du texte et des icônes suivent le schéma de couleurs système (module `entraille-couleurs`).
- Contrôles des popups (`controles.py`) : boutons, champs, cases à cocher, boutons radio, curseurs, interrupteurs, barres
  de défilement, onglets, jauges, lignes de liste, séparateurs, en-têtes. Boutons repris de l'îlot (`BoutonTexte.qml` : `controle_alpha`, `controle_survol_alpha`), champs et curseurs des applications Qt (variables `*_qt` et `rayon_petit`) ; survols et sélections en
  blanc transparent, lisibles sur toutes les matières. Rayon des boutons limité à 6 px (donc pas de pilule complète) :
  Plasma s'en sert aussi pour les cases à cocher (16 px), qui deviendraient rondes.
- Éléments non fournis (horloge analogique, calendrier, cadres, barres d'outils…) : thème Plasma par défaut (Breeze).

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
Réglages en haut de `generer.py` (fonds) et dans `controles.py` (contrôles), puis `python3 generer.py && ./install.sh`.

## Fichiers touchés
- `~/.local/share/plasma/desktoptheme/Entraille/` (ajouté)
- `~/.config/plasmarc`, groupe `Theme`, clé `name`
- `~/.cache/plasma_theme_Entraille*` (cache vidé)
- `~/.local/state/linuxaddon/entraille-plasma/sauvegarde`
