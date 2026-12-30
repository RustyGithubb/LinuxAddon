# entraille-kvantum

Style d'applications **Entraille** pour Kvantum : boutons, champs, onglets, menus, listes,
barres de défilement, cases à cocher… Étape 4 du thème Entraille.

## Aspect
- Contrôles arrondis (6 px, menus 10 px), gris neutres, contour blanc très léger.
- Sélection et survol en gris, cases et radios cochées en gris clair avec coche sombre.
- Menus et infobulles : ombre du thème (`ombre_taille`, `ombre_opacite`), dessinée par `generer.py`.
- Barres de défilement fines et discrètes (apparaissent au survol).
- Palette alignée sur `entraille-couleurs` (section `[GeneralColors]` du `.kvconfig`).

## Installation
```
./install.sh     # copie, sauvegarde, active Kvantum + thème Entraille
./uninstall.sh   # restaure le thème Kvantum et le style d'origine
```
- Sans `sudo` (sauf pour installer Kvantum s'il manque : `sudo dnf install kvantum`).
- Les applications déjà ouvertes doivent être relancées.
- **`entraille-variables`** (requis) : valeurs du thème (couleurs, rayons, tailles, durées) lues à l'installation
  par `../entraille-variables/theme.py` (`~/.config/entraille/theme.json`, sinon valeurs de référence).
- Prévu pour aller avec `entraille-couleurs`.

## Modifier l'aspect
- Formes et couleurs des contrôles : réglages en haut de `generer.py`, puis `python3 generer.py && ./install.sh`.
- Tailles, marges, comportement, couleurs du texte : `Entraille/Entraille.kvconfig`.
- Aperçu sans changer le style : `kvantumpreview -style kvantum`.

## Fichiers touchés
- `~/.config/Kvantum/Entraille/` (ajouté)
- `~/.config/Kvantum/kvantum.kvconfig` : `[General] theme`
- `~/.config/kdeglobals` : `[KDE] widgetStyle`
- `~/.local/state/linuxaddon/entraille-kvantum/sauvegarde`

## Limites
- Ne concerne que les applications Qt (KDE…). GTK, Flatpak et navigateurs ne sont pas stylés.
