# entraille-disposition

Disposition des panneaux **Entraille**, façon macOS. Étape 5 du thème Entraille.

## Disposition
- **Barre du haut** : lanceur d'applications, menu global de l'application active, zone de notification, date et heure.
- **Dock** en bas : flottant, centré, ajusté à son contenu, icônes seules (hauteur 3,5 × gridUnit, ≈ 63 px).

⚠️ `install.sh` **remplace tous les panneaux existants**. Ils sont sauvegardés avant et `uninstall.sh` les restaure.

## Installation
```
./install.sh     # sauvegarde la disposition actuelle, applique la nouvelle
./uninstall.sh   # redémarre plasmashell avec la disposition d'origine
```
- Sans `sudo`.
- Dépendances : `qdbus-qt6`, `systemctl --user` (service `plasma-plasmashell`), widgets Plasma standard
  (`kickoff`, `appmenu`, `panelspacer`, `systemtray`, `digitalclock`, `icontasks`).
- Fonctionne seul, mais **conçu pour `entraille-plasma`** : c'est lui qui rend la barre du haut carrée
  et le dock arrondi. Les autres modules Entraille sont recommandés.

## Modifier
La disposition est décrite dans `disposition.js` (API de script Plasma). Modifier puis relancer `./install.sh`.

## Fichiers touchés
- `~/.config/plasma-org.kde.plasma.desktop-appletsrc` et `~/.config/plasmashellrc` (réécrits par Plasma)
- `~/.local/state/linuxaddon/entraille-disposition/` (copies d'origine)

## Limites
- Le menu global ne fonctionne qu'avec les applis qui l'exportent (KDE/Qt surtout).
- N'agit que sur l'écran principal.
