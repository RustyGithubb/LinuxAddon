# entraille-rider

Fait passer **Rider** (Flatpak `com.jetbrains.Rider`) de sa barre de titre maison (JetBrains) à la
barre de titre de KDE, donc à la décoration Entraille (ronds orange / vert / rouge à droite).

## Fonctionnement
`reglages.py` modifie, pour chaque version de Rider trouvée (`~/.var/app/com.jetbrains.Rider/config/JetBrains/Rider*/options`) :
- `ui.lnf.xml` → `UISettings` : `mergeMainMenuWithWindowTitle = false`
  (équivaut à décocher *Settings → Appearance → Merge main menu with window title*) ;
- `ide.general.xml` → registre : `ide.linux.hide.native.title = false`.

Le menu principal reste dans la barre d'outils de Rider (sous la barre de titre KDE).

## Important
- **À lancer Rider fermé** : Rider réécrit ses réglages en quittant. Les scripts refusent de tourner s'il est ouvert.
- Pas de `sudo`. Requiert `python3` et `flatpak`.

## Dépendances
- Aucun module requis. Prévu avec `entraille-fenetres` (décoration Entraille).

## Fichiers touchés
- `~/.var/app/com.jetbrains.Rider/config/JetBrains/Rider*/options/{ui.lnf.xml,ide.general.xml}`
- Sauvegardes : `~/.local/state/linuxaddon/entraille-rider/<version>/`

## Limites
- Une nouvelle version de Rider (nouveau dossier `Rider20xx.x`) reprend en général les réglages, sinon relancer `install.sh`.
- La barre de titre KDE prend une ligne de hauteur en plus.
