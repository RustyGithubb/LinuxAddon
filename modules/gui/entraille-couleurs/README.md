# entraille-couleurs

Schéma de couleurs KDE **Entraille** (sombre) : monochrome, sobre, inspiré de macOS.
Étape 1 du thème Entraille.

## Palette
| Rôle | Couleur (RGB) |
|------|---------------|
| Fond des fenêtres | 28,28,28 |
| Fond des contenus (listes, champs) | 20,20,20 |
| Boutons | 46,46,46 |
| Barre de titre / en-têtes | 32,32,32 |
| Panneaux (complémentaire) | 16,16,16 |
| Sélection | 88,88,88 (texte blanc) |
| Texte / texte secondaire | 230,230,230 / 140,140,140 |
| Erreur / avertissement / succès | rouge, ambre, vert désaturés |

La mise en avant est un gris neutre : aucune couleur vive hors messages d'état.

## Installation
```
./install.sh     # copie, sauvegarde les réglages actuels, applique
./uninstall.sh   # restaure le schéma et l'accentuation d'origine
```
- Sans `sudo`.
- Dépendances : `plasma-apply-colorscheme`, `kreadconfig6`, `kwriteconfig6` (fournis avec Plasma 6).
- **`entraille-variables`** (requis) : valeurs du thème (couleurs, rayons, tailles, durées) lues à l'installation
  par `../entraille-variables/theme.py` (`~/.config/entraille/theme.json`, sinon valeurs de référence).

## Fichiers touchés
- `~/.local/share/color-schemes/Entraille.colors` (ajouté)
- `~/.config/kdeglobals` : `ColorScheme`, `AccentColor`, `accentColorFromWallpaper` (groupe `General`) + couleurs écrites par Plasma
- `~/.local/state/linuxaddon/entraille-couleurs/sauvegarde` (état d'origine)

## Limites
- Les applications GTK/Flatpak ne suivent ce schéma qu'en partie.
- Le style des widgets (formes, arrondis) relève du module Kvantum (étape 4), pas de celui-ci.
