# entraille-configuration

Habille la **Configuration du système** de KDE (`systemsettings`) et **Infos sur le système** (`kinfocenter`, même programme) avec la DA
Entraille.

## Principe
L'interface est enfermée dans le programme de KDE, mais ses composants (lignes, champs, titres) viennent de modules QML externes.
`construire.sh` en prépare une copie faite de liens, où seuls quelques fichiers changent ; `systemsettings` la charge par
`QML_IMPORT_PATH`. Ni les fichiers de KDE ni les autres applis ne sont touchés.

- `composants/` : fichiers remplacés en entier (lignes de liste).
- `ajouts/` : composants en plus, déclarés dans le module de KDE du même dossier (piste des curseurs).
- `adapter.py` : retouches des fichiers de KDE (marges, titres de groupe, recherche, fonds) ; s'arrête si KDE a changé le passage
  visé.
- `greffon/` : petit module QML en C++ qui pose les boutons de fenêtre dans l'en-tête et signale à `entraille-decoration` (requis, marque
  U+2060 dans le titre) de retirer sa barre, comme `entraille-konsole` ; et qui sort la barre de boutons de la mise en page de KDE et la pose par-dessus. Chargé à part
  (`BoutonsFlottants.qml`) : s'il ne se charge plus, l'appli s'ouvre avec les barres d'origine.
- Style Kvantum propre à l'appli (`EntrailleConfiguration`, section `[Applications]` de `kvantum.kvconfig`) : celui
  d'`entraille-kvantum`, boutons moins hauts, cases cochées en bleu.

## Installation
```
./install.sh     # sans sudo ; fermer puis rouvrir l'appli
./uninstall.sh   # rend l'aspect d'origine
```
- `lanceur.sh` est copié dans `~/.local/bin/systemsettings` et `~/.local/bin/kinfocenter`, qui passent avant `/usr/bin` dans la session : menu, KRunner, raccourci clavier
  et boutons « Configurer » de Plasma ouvrent tous l'appli habillée. `/usr/bin/systemsettings` donne toujours l'original.
- **Après une mise à jour de KDE ou de Qt** : le lanceur voit que les composants ont changé et ouvre l'appli d'origine (seul le style des
  boutons reste). Relancer `install.sh` ; s'il s'arrête sur un passage changé, corriger `adapter.py`.

## Fichiers touchés
- `~/.local/bin/systemsettings` et `~/.local/bin/kinfocenter` (ajoutés ; refus d'installer s'il en existe d'autres)
- `~/.local/share/linuxaddon/entraille-configuration/` (composants et empreinte de KDE)
- `~/.config/Kvantum/EntrailleConfiguration/` (ajouté) et `kvantum.kvconfig`, section `[Applications]`, clé `EntrailleConfiguration`
- `~/.cache/linuxaddon/entraille-configuration/` (construction)

## État
Modèle donné par Dorian : Réglages de macOS.
1. Colonne de gauche et fond : fait. Lignes rapprochées aux marges égales, page active en `bleu_ilot`, groupes séparés
   par un espace (sans titre), ni flèche ni interrupteur, recherche aux mêmes coins ; boutons 36 → 30 px. Pages : fond uni
   (`fond_fenetre`) de l'en-tête au bas, sans carte ni trait entre les groupes, réglages alignés sous le titre. Boutons « Appliquer »,
   « Réinitialiser »… flottants par-dessus la page, qui s'y fond ; 64 px gardés après le dernier réglage. Ces boutons sont à 18 px
   des bords, alignés sur les réglages. Pas de barre de titre : réduire, agrandir et fermer sont à droite de l'en-tête ; glisser le vide
   de l'en-tête déplace la fenêtre, double-clic l'agrandit. Les boîtes de dialogue gardent leur barre.
2. En-tête : titre de page en gras. Fait.
3. Contrôles des pages : fait. Interrupteurs à piste bleue ; curseurs de la pilule étendue (piste sans bouton, repères
   par paliers) ; cases et boutons radio cochés en bleu ; flèche des listes déroulantes ; messages en carte arrondie, information en
   bleu ; aperçus de la page Couleurs à la sélection du modèle montré.
   Pages à l'ancienne (20, `systemsettings_qwidgets` : comportement des fenêtres, bords de l'écran, sélecteur de tâches, polices,
   associations de fichiers, portefeuille, connexions, serveur mandataire…) : seuls les boutons, les cases et le fond de
   l'en-tête changent ; leur barre de boutons reste sous la page (elles ne peuvent pas lui garder de place).
4. Installation, retrait, repli après une mise à jour de KDE, liaison à Visceral Settings : fait.

## Dépendances
`entraille-variables` (couleurs, tailles), `entraille-kvantum` (style de départ). Paquets de KDE déjà présents : `kf6-kirigami`, `kf6-qqc2-desktop-style`, `kf6-kcmutils`.
Pour compiler le greffon : `cmake`, `gcc-c++`, `qt6-qtbase-devel`, `qt6-qtdeclarative-devel`.
