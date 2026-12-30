# entraille-consoles

Couleurs des consoles texte (Ctrl+Alt+F3 à F6) : palette du terminal Entraille sur fond noir, au lieu des couleurs d'origine du noyau.
Police et clavier inchangés.

## Installation
```
./install.sh     # sudo ; effet immédiat
./uninstall.sh   # sudo ; couleurs du noyau
```
Valeurs du thème lues à l'installation, pas reliées à Visceral Settings (il demanderait le mot de passe) : relancer `install.sh`.

## Dépendances
**`entraille-variables`** (couleurs) et **`entraille-konsole`** (palette, `generer.py`) : lus dans le dépôt, pas besoin de les installer.

## Fichiers touchés
- `/etc/entraille-consoles.vtrgb` : palette
- `/etc/systemd/system/entraille-consoles.service` : l'applique à chaque démarrage (`setvtrgb`)
