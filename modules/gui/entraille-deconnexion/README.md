# entraille-deconnexion

Écran de déconnexion de KDE (déconnexion, redémarrage, extinction) dans le style Entraille : tout l'écran
dans la matière commune du thème avec un flou accentué, avatar, nom et boutons en disques posés dessus, sans panneau ni texte sous les boutons.

- Rouge : éteindre ; orange : redémarrer ; neutres : veille, hibernation, déconnexion, annuler.
- Repris de KDE : compte à rebours de 30 s (toute touche l'arrête), Échap ou clic à côté pour annuler, Alt+lettre,
  mises à jour en attente, avertissement si d'autres utilisateurs sont connectés, textes traduits.
- Clavier : Tab ou flèches pour choisir (anneau clair), Entrée ou Espace pour valider.

## Matière et variables
Fond : `Matiere.qml` (opaque, transparent, verre, verre dégradé, aquarelle) sous le voile de Spotlight ; ouverture :
`Ressort.qml` ; textes : `Texte.qml`. Couleurs, tailles, voile et durées viennent de `theme.json`, lus à
l'installation : relancer `install.sh` après un changement.

**Flou accentué** : `matiere_flou` × 2 (`accentFlou` dans `Logout.qml`), 15 au plus en verre, 64 px au plus en
aquarelle. L'intensité du verre est un réglage global de KWin : `flou-fond.sh` la monte à l'ouverture, remet aussitôt
la valeur normale dans `kwinrc`, puis la fait relire à KWin à la fermeture (dock et îlot sont donc plus flous
derrière, le temps de l'écran).

## Fonctionnement
KDE prend cet écran dans le thème global (`kdeglobals [KDE] LookAndFeelPackage`). Le module installe un thème global
« Entraille » et change cette seule clé. Son fichier `defaults` reprend le thème Entraille (couleurs, icônes, curseur,
style, décoration), car KDE s'en sert comme valeurs par défaut ; il ne contient pas de disposition de panneaux.

## Installation
```
./apercu.sh [tout|eteindre|redemarrer|deconnexion]   # sans installer, actions neutralisées
./install.sh
./uninstall.sh   # rend le thème global d'origine
```
Sans `sudo`.

## Dépendances
- **`entraille-variables`** (requis) : valeurs du thème et composants communs.
- `entraille-ilot` 0.86 ou plus (facultatif) : l'îlot se range tant que l'écran est ouvert (service D-Bus de KDE
  `org.kde.LogoutPrompt`). Pas dans `apercu.sh`, dont le mode fenêtré ne publie pas ce service.
- `entraille-verre` (facultatif) : flou de la matière « verre » ; sans lui, teinte translucide seule.
- Prévu avec les autres modules du thème, cités dans `defaults`.

## Fichiers touchés
- `~/.local/share/plasma/look-and-feel/org.entraille.deconnexion/` (ajouté)
- `~/.config/kdeglobals` : `[KDE] LookAndFeelPackage`
- `~/.local/state/linuxaddon/entraille-deconnexion/` (thème global d'origine)

## Limites
- Mises à jour en attente : deux boutons identiques (avec, puis sans installation), leur nom n'étant plus affiché.
- Aquarelle à plusieurs écrans : le même fond d'écran est utilisé partout (KDE ne donne pas ici le numéro d'écran).
- Choisir un autre thème global dans la Configuration du système remplace cet écran.
