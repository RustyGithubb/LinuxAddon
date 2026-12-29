# entraille-konsole

Konsole aux couleurs **Entraille** : profil, palette, et barre d'outils fusionnée avec les boutons de fenêtre.

## Aspect
- Fond `fond_vue`, texte `texte`, 16 couleurs tirées du thème (rouge, vert, orange, bleu, violet, gris) en versions normale,
  vive et atténuée. Bleu et violet sont éclaircis pour rester lisibles ; le cyan est un mélange du bleu et du vert.
- Fond toujours opaque, quelle que soit la matière du thème (choix de Dorian).
- Une seule barre : icônes sans texte à gauche, boutons réduire / agrandir / fermer à droite, comme ceux de
  `entraille-decoration` (gris si la fenêtre est inactive, symboles au survol). Glisser le vide de la barre déplace la
  fenêtre, double-clic l'agrandit. Le titre n'est plus affiché dans la fenêtre.
- Les boîtes de dialogue de Konsole gardent leur barre de titre.
- Police : celle du système (chasse fixe de KDE), non modifiée.

## Installation
```
./install.sh     # ajoute le profil et en fait le profil par défaut
./uninstall.sh   # rend le profil par défaut d'origine
```
- **Nécessite `sudo`** (copie du greffon). Visible au prochain lancement de Konsole.
- **`entraille-decoration`** (requis pour la barre unique) : retire sa barre de titre aux fenêtres dont le titre porte la marque
  invisible U+2060, posée par le greffon. Avec une autre décoration, ou avant d'avoir rouvert la session après la mise à jour de
  la décoration, les boutons apparaissent en double.
- Paquets : `qt6-qtbase-devel`, `cmake`, `gcc-c++`.
- **Après une mise à jour de Konsole** (26.08 → 26.12…) : le greffon est ignoré, Konsole retrouve sa barre de titre normale.
  Relancer `install.sh`.
- **`entraille-variables`** (requis) : valeurs du thème lues à l'installation (`greffon/theme.h.in`, `generer.py`) par `../entraille-variables/theme.py`.

## Fichiers touchés
- `/usr/lib64/qt6/plugins/konsoleplugins/entraille_konsole.so` (ajouté)
- `~/.local/share/konsole/Entraille.profile` et `Entraille.colorscheme` (ajoutés)
- `~/.config/konsolerc`, groupe `Desktop Entry`, clé `DefaultProfile` ; `ToolButtonStyle` des deux barres d'outils (écrit par Konsole)
- `~/.cache/linuxaddon/entraille-konsole/` (construction)
- `~/.local/state/linuxaddon/entraille-konsole/profil` (sauvegarde)
