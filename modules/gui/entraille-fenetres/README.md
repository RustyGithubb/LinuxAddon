# entraille-fenetres

Décoration de fenêtres **Entraille** (Aurorae) : sombre, monochrome, inspirée de macOS.
Étape 2 du thème Entraille.

## Aspect
- Barre de titre de 28 px, titre centré, coins hauts arrondis (10 px), contour sombre 1 px et léger reflet en haut.
- Ombre douce de 24 px autour de la fenêtre, plus légère sur les fenêtres inactives.
- Boutons ronds de 14 px **à droite** (réduire, agrandir, fermer) : orange, vert, rouge.
  Gris sur les fenêtres inactives. Au survol : symbole (−, flèches, ×).

## Installation
```
./install.sh     # copie, sauvegarde les réglages actuels, applique
./uninstall.sh   # restaure la décoration et les boutons d'origine
```
- Sans `sudo`.
- Dépendances : KWin avec le moteur Aurorae (`org.kde.kwin.aurorae.v2`), `kreadconfig6`, `kwriteconfig6`, `qdbus-qt6`.
- **`entraille-variables`** (requis) : valeurs du thème (couleurs, rayons, tailles, durées) lues à l'installation
  par `../entraille-variables/theme.py` (`~/.config/entraille/theme.json`, sinon valeurs de référence).
- S'accorde avec `entraille-couleurs`.

## Modifier l'aspect
Les SVG sont générés : modifier les réglages en haut de `generer.py`, puis
```
python3 generer.py && ./install.sh
```
Les dimensions de la barre de titre et des boutons sont dans `Entraille/Entraillerc`.

## Fichiers touchés
- `~/.local/share/aurorae/themes/Entraille/` (ajouté)
- `~/.config/kwinrc`, groupe `org.kde.kdecoration2` : `library`, `theme`, `ButtonsOnLeft`, `ButtonsOnRight`
- `~/.local/state/linuxaddon/entraille-fenetres/sauvegarde` (état d'origine)

## Limites
- Coins **bas** carrés : KWin ne découpe pas le contenu des fenêtres, un arrondi serait recouvert.
  Piste : effet KWin d'arrondi des coins (futur module système).
- Les applis qui dessinent leur propre barre de titre (GTK/libadwaita, navigateurs) ne sont pas concernées.
