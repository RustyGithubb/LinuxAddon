# entraille-editeur

Coloration de l'éditeur de texte KWrite aux couleurs du thème (fond, sélection, numéros de ligne) et de la palette du
terminal (mots-clés, textes, nombres…). Remplace « Breeze Dark », au fond bleuté.

## Installation
```
./install.sh
./uninstall.sh   # coloration d'origine
```
Sans `sudo`. Fermer KWrite avant : il réécrit ses réglages en quittant.

## Dépendances
**`entraille-variables`** (couleurs) et **`entraille-konsole`** (palette, `generer.py`) : lus dans le dépôt, pas besoin de les installer.

## Fichiers touchés
- `~/.local/share/org.kde.syntax-highlighting/themes/Entraille.theme` (ajouté)
- `~/.config/kwriterc` : `[KTextEditor Renderer] Color Theme`, `Auto Color Theme Selection`
- `~/.local/state/linuxaddon/entraille-editeur/` (réglages d'origine)
