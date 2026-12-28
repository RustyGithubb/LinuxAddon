# entraille-animations

Animations des fenêtres façon macOS.

## Fonctionnement
- **Ouverture / fermeture** : effet KWin maison `entraille_ouverture` (JavaScript, `entraille_ouverture/`),
  qui remplace les effets Scale / Glide / Fade (même catégorie exclusive) :
  - ouverture 250 ms : 90 % → 100 % et fondu, courbe `OutQuint` (départ rapide, arrivée très douce) ;
  - fermeture 180 ms : 100 % → 94 % et effacement, courbe `OutQuad` (réagit tout de suite).
  Réglages par défaut en tête de `contents/code/main.js`, ou dans `kwinrc [Effect-entraille_ouverture]`
  (`DureeOuverture`, `DureeFermeture`, `EchelleOuverture`, `EchelleFermeture`).
- **Réduction / restauration** : effet génie de KWin (« lampe magique »), Squash coupé, durée 450 ms
  (`[Effect-magiclamp] AnimationDuration`, variable `DUREE_GENIE` de `install.sh`).
- **Agrandissement / restauration** : effet `entraille_agrandir`, copie de l'effet « Étirer » (`maximize`) de KWin
  avec une durée de 300 ms au lieu de 250 (non réglable dans l'original) ; `maximize` est coupé. Durée et courbe
  dans `kwinrc [Effect-entraille_agrandir] Duree / Courbe` (variables `DUREE_AGRANDIR` / `COURBE_AGRANDIR` de
  `install.sh`, actuellement 400 ms, InOutCubic). Allégé : ni fondu enchaîné (CrossFadePrevious) ni flou forcé, seul l'étirement (taille + position, OutCubic) reste.
  La fenêtre est aspirée dans **son icône du dock** : le module `entraille-dock` publie la position de ses icônes.

**Interruptions** : une fenêtre fermée en pleine ouverture, ou restaurée en plein agrandissement, repart de la taille
affichée. KWin n'accepte que des courbes à durée fixe : la position est gardée, pas la vitesse.

Les durées suivent le réglage global de vitesse des animations de KDE.

## Dépendances
- **`entraille-variables`** (requis) : valeurs du thème (couleurs, rayons, tailles, durées) lues à l'installation
  par `../entraille-variables/theme.py` (`~/.config/entraille/theme.json`, sinon valeurs de référence).
- Avec `entraille-dock` (≥ publication des positions d'icônes) pour que le génie vise le dock ;
  sinon il vise le gestionnaire de tâches en place.
- Pas de `sudo`.

## Fichiers touchés
- `~/.local/share/kwin/effects/entraille_ouverture/` (kpackagetool6)
- `~/.config/kwinrc` : `[Plugins] scaleEnabled, glideEnabled, fadeEnabled, squashEnabled, magiclampEnabled,
  entraille_ouvertureEnabled, maximizeEnabled, entraille_agrandirEnabled`, `[Effect-entraille_agrandir] Duree, Courbe`, `[Effect-magiclamp] AnimationDuration`
- Sauvegarde : `~/.local/state/linuxaddon/entraille-animations/kwinrc`

## Limites
- Après modification de `main.js`, relancer `install.sh` (il recharge l'effet).
