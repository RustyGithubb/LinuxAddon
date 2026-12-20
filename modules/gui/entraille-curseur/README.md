# entraille-curseur

Applique partout le curseur macOS **noir à contour blanc** : thème `MacTahoe-cursors`.
(Attention aux noms : `MacTahoe-dark-cursors` est la version **blanche**, prévue pour les fonds sombres.)

## Fonctionnement
- KDE : `plasma-apply-cursortheme MacTahoe-cursors` (`kcminputrc [Mouse] cursorTheme`). Le service GTK de KDE
  (`kded6 gtkconfig`) recopie le réglage dans `settings.ini` de GTK et dans gsettings.
- Curseur par défaut (applis XWayland et celles qui ignorent les réglages KDE) :
  `~/.local/share/icons/default/index.theme` → `Inherits=MacTahoe-cursors`.
- Flatpak : rien à faire, Flatpak expose déjà `~/.local/share/icons` aux applis.
- Taille inchangée (réglage KDE actuel).

## Dépendances
- Le thème `MacTahoe-cursors` doit être installé (jeu MacTahoe de vinceliuice, déjà présent dans
  `~/.local/share/icons`). Le script s'arrête s'il manque.
- Aucun module requis. Pas de `sudo`.

## Fichiers touchés
- `~/.config/kcminputrc` (`[Mouse] cursorTheme`), `~/.config/gtk-{3,4}.0/settings.ini` (via KDE), gsettings
- `~/.local/share/icons/default/index.theme`
- Sauvegardes : `~/.local/state/linuxaddon/entraille-curseur/`

## Limites
- Les applis déjà ouvertes gardent l'ancien curseur jusqu'à leur relance.
