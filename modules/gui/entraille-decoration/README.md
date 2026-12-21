# entraille-decoration

Décoration de fenêtres **native** Entraille (greffon C++ KDecoration3), qui remplace la version Aurorae
du module `entraille-fenetres`. Même apparence, avec en plus **les quatre coins de la fenêtre arrondis,
contenu compris**.

## Fonctionnement
- La décoration fournit à KWin un rayon d'arrondi (10 px, `setBorderRadius`) : KWin arrondit alors toute la
  fenêtre lui-même, comme avec Breeze depuis Plasma 6.5. **Aucun effet ajouté, aucun coût en performance.**
  Fenêtre agrandie : coins carrés.
- Barre de titre 28 px (fond 32 / inactif 28, reflet clair d'un pixel, séparation sombre), titre centré.
- Boutons ronds 14 px à droite (ordre `ButtonsOnRight` de KWin, `IAX`) : réduire orange, agrandir vert,
  fermer rouge ; gris si la fenêtre est inactive ; symboles sombres sur les trois au survol de l'un d'eux ;
  plus foncés à l'appui.
- Fin contour sombre d'un pixel autour de toute la fenêtre (dessiné par KWin, suit l'arrondi ; absent si agrandie).
- Ombre 24 px décalée vers le bas (plus légère pour une fenêtre inactive), calculée une seule fois.
- Pas de bordures visibles : redimensionnement par une zone invisible de 5 px autour de la fenêtre.

## Construction
`src/` : `entraille.h`, `entraille.cpp`, `metadata.json`, `CMakeLists.txt`.
`install.sh` compile dans `~/.cache/linuxaddon/entraille-decoration`, installe le greffon avec `sudo`,
puis sélectionne la décoration (`kwinrc [org.kde.kdecoration2] library=org.entraille.decoration`).

## Dépendances
- **Nécessite `sudo`** (installation du greffon). Lancé par Visceral Settings, `SUDO_ASKPASS` est posé : le mot de passe est demandé par la fenêtre de KDE (`ksshaskpass`), seulement s'il n'est pas déjà en mémoire.
- Paquets : `kdecoration-devel`, `extra-cmake-modules`, `kf6-kcoreaddons-devel` (EPEL), `qt6-qtbase-devel`,
  `cmake`, `gcc-c++`.
- **`entraille-variables`** (requis) : valeurs du thème (couleurs, rayons, tailles, durées) lues à la construction
  (`src/theme.h.in` → `theme.h`) par `../entraille-variables/theme.py` (`~/.config/entraille/theme.json`, sinon valeurs de référence).
- `entraille-fenetres` reste disponible en repli.

## Fichiers touchés
- `/usr/lib64/qt6/plugins/org.kde.kdecoration3/org.entraille.decoration.so`
- `~/.config/kwinrc` : `[org.kde.kdecoration2] library`, `theme`
- Sauvegarde : `~/.local/state/linuxaddon/entraille-decoration/kwin` (décoration d'origine)

## Limites
- Après une **mise à jour** du greffon (réinstallation), KWin garde l'ancienne version chargée :
  fermer puis rouvrir la session.
- Une mise à jour de KDE peut demander de recompiler (relancer `install.sh`).
- En cas de problème grave (KWin qui redémarre en boucle) : `./uninstall.sh` depuis une console texte
  (Ctrl+Alt+F3), qui remet la décoration d'origine.
