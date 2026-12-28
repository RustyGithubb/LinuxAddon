# entraille-verre

Greffon QML `org.entraille.verre` (C++) : élément **`ZoneVerre`**, qui demande à KWin de flouter ce qui est
derrière sa fenêtre (fenêtres, bureau), sur son propre rectangle aux coins arrondis. Sert à la matière
**verre** du thème Entraille (section `matiere` de `entraille-variables`), façon macOS.

Aucune API QML de Plasma ne permet ce flou sur une forme libre : le greffon appelle
`KWindowEffects::enableBlurBehind` (et `enableBackgroundContrast` pour la saturation).

## Utilisation (QML)
```qml
import org.entraille.verre
ZoneVerre { anchors.fill: forme; rayon: 14; saturation: 1.3; actif: true }
```
- Toutes les zones d'une même fenêtre sont réunies en une seule région, recalculée à chaque image animée
  (la zone suit les animations, le zoom des parents compris) ; KWin n'est prévenu que si elle change.
- Après chaque envoi, le greffon demande une image à la fenêtre : sous Wayland, la zone n'est prise en compte
  qu'avec la prochaine image (une fenêtre immobile, comme le panneau du dock, n'en produirait aucune).
- La région est renvoyée après l'affichage, le déplacement ou le redimensionnement de la fenêtre : le panneau
  Plasma coupe son propre flou (thème `entraille-plasma`, `BlurBehindEffect` désactivé) à ces moments-là.
- Diagnostic : `ENTRAILLE_VERRE_JOURNAL=1` dans l'environnement de plasmashell écrit chaque envoi dans le journal.
  Pour essayer une version non installée : `QML_IMPORT_PATH=~/.cache/linuxaddon/entraille-verre`.
- Coins en escalier d'un pixel (région de pixels) : invisibles sous une teinte.
- Les modules le chargent par un `Loader` : sans greffon, ils gardent une teinte translucide sans flou.
- Intensité du flou : `matiere_flou` du thème (1 à 15), écrite par `install.sh` dans le réglage global de KDE
  `kwinrc [Effect-blur] BlurStrength` (valeur d'origine sauvegardée, rendue par `uninstall.sh`). L'effet Flou de
  KWin est activé s'il était coupé (`[Plugins] blurEnabled`, état d'origine rendu par `uninstall.sh`). Le greffon
  n'est recopié (sudo) que si son empreinte a changé depuis la dernière installation.

## Souris limitée à des rectangles : `ZoneClics`
```qml
ZoneClics { zones: [Qt.rect(100, 0, 200, 41)] }
```
- La souris (survol, clic, glisser) n'atteint la fenêtre que dans ces rectangles (coordonnées de la fenêtre) ;
  ailleurs elle va aux fenêtres placées derrière. Liste vide : toute la fenêtre. Un seul élément par fenêtre.
- `QWindow::setMask`, inaccessible en QML : sous Wayland, c'est la zone d'entrée de la surface ; le dessin n'est pas coupé.
- Utilisé par `entraille-ilot`.

## Installation
```
./install.sh     # compile et installe le greffon (sudo)
./uninstall.sh   # retire le greffon (sudo)
```
- **Nécessite sudo.** Effet au prochain démarrage de Plasma.
- Paquets : `qt6-qtdeclarative-devel`, `kf6-kwindowsystem-devel`, `qt6-qtbase-devel`, `extra-cmake-modules`,
  `cmake`, `gcc-c++`. Effet « Flou » de KWin activé (par défaut).
- Utilisé par : `entraille-ilot`, `entraille-dock`, `entraille-lanceur` (via `Matiere.qml`) ; à venir : verrouillage.

## Fichiers touchés
- `/usr/lib64/qt6/qml/org/entraille/verre/` (ajouté : greffon, `qmldir`, `qmltypes`)
- `~/.config/kwinrc` : `[Effect-blur] BlurStrength` et, s'il était coupé, `[Plugins] blurEnabled` (modifiés, origine dans `~/.local/state/linuxaddon/entraille-verre/`)
- `~/.cache/linuxaddon/entraille-verre/` (construction)
