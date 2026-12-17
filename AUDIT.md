# AUDIT — LinuxAddon

Document de référence de l'état du projet. Mis à jour après chaque travail.

Dernière mise à jour : 2026-12-16

## État global
- Dépôt git : branche `main`, distant `origin` = https://github.com/RustyGitHubb/LinuxAddon.git (synchronisé).
- Structure `modules/{gui,system,features}` créée.
- Thème en cours : **Entraille** (nom provisoire), sombre, monochrome inspiré de macOS.

## Modules

| Module | Catégorie | État | Testé sur hôte | Sudo | Notes |
|--------|-----------|------|----------------|------|-------|
| `entraille-couleurs` | gui | en cours | oui | non | Schéma de couleurs sombre, étape 1/5 du thème |
| `entraille-fenetres` | gui | en cours | oui | non | Décoration Aurorae générée par `generer.py`, étape 2/5 |
| `entraille-plasma` | gui | en cours | oui | non | Thème Plasma (panneaux, popups, infobulles) généré par `generer.py`, étape 3/5 |
| `entraille-kvantum` | gui | en cours | oui | non | Style Kvantum généré par `generer.py` + `.kvconfig`, étape 4/5 |
| `entraille-disposition` | gui | en cours | oui | non | Barre du haut + dock ; **remplace les panneaux** (sauvegardés), étape 5/5 |
| `entraille-dock` | gui | en cours | non | non | Widget dock maison (QML) avec zoom macOS ; requiert un panneau en bas + `entraille-plasma` |

États possibles : `idée` · `en cours` · `fonctionnel` · `abandonné`.

## Modifications système appliquées sur les PC
_Aucune pour l'instant._

## Points ouverts / à décider
- Thème Entraille : les 5 modules installés par Dorian, en cours d'affinage.
  Ordre d'installation conseillé : couleurs → fenetres → plasma → kvantum → disposition.
- Retours de Dorian sur la palette (v2 assombrie) à valider.
- Version claire : plus tard.
- Coins bas des fenêtres carrés : envisager un module d'effet KWin pour arrondir le contenu.
- Icônes / curseur : MacTahoe en attendant.
- `entraille-dock` : réordonner par glisser-déposer et liste des fenêtres d'une appli non faits.
- Applis GTK / Flatpak / navigateurs : non stylées par Entraille (piste : module GTK dédié).

## Journal
- **2026-12-16** — Création du projet : contexte (`CLAUDE.md`), audit, arborescence, `git init`.
- **2026-12-16** — Premier commit poussé sur GitHub.
- **2026-12-16** — Premier jet du module `entraille-couleurs` (non testé sur l'hôte).
- **2026-12-16** — `entraille-couleurs` installé par Dorian : fonds jugés trop clairs → tous les fonds assombris d'environ 10 points.
- **2026-12-16** — Premier jet du module `entraille-fenetres` (non testé sur l'hôte).
- **2026-12-16** — Dorian demande tout le plan d'un coup : premiers jets de `entraille-plasma`, `entraille-kvantum`, `entraille-disposition` (non testés sur l'hôte).
- **2026-12-16** — Retours de Dorian après installation : panneaux rendus opaques (plus d'effet de verre), arrondis du thème Plasma réduits (14/12/8 → 10/10/6), fond derrière les icônes du dock supprimé, boutons de fenêtre déplacés à droite (réduire / agrandir / fermer) en orange / vert / rouge, dock agrandi (3 → 4 gridUnit).
- **2026-12-16** — Dock : taille intermédiaire (4 → 3,5 gridUnit). Demande de zoom au survol façon macOS : plan proposé, en attente de validation.
- **2026-12-16** — Zoom du dock, option B choisie par Dorian (zoom qui déborde) : nouveau module `entraille-dock` (widget QML, panneau haut et transparent, mode « éviter les fenêtres », point sous les applis ouvertes). `entraille-plasma` : plus d'ombre sur les panneaux, flou et contraste désactivés, popups opaques à 97 %. Non testé sur l'hôte.
- **2026-12-16** — `entraille-dock` : zoom animé en ease in-out (InOutCubic) avec léger retard : 160 ms en glissant, 320 ms au retour.
- **2026-12-16** — `entraille-dock` : animation du zoom remplacée par un effet élastique (SpringAnimation, ressort 4.0, amortissement 0.22).
- **2026-12-16** — `entraille-dock` : retard du zoom supprimé (ressort 4.0 → 10.0, amortissement 0.22 → 0.30, élasticité conservée).
- **2026-12-16** — `entraille-dock` : animation saccadée → icônes rendues une fois à taille max puis mises à l'échelle (scale), ombre MultiEffect remplacée par des rectangles sans flou, recherche du fond du panneau limitée au démarrage.
- **2026-12-16** — `entraille-dock` : effet élastique retiré (le zoom semblait attendre l'arrêt de la souris). Remplacé par une interpolation exponentielle image par image (FrameAnimation) de la position du zoom et de son intensité ; plus aucune animation par icône.
- **2026-12-17** — `entraille-dock` : fluidité — une seule valeur de zoom écrite par image (vector2d) au lieu de deux, icônes en texture avec mipmaps, constante de la courbe précalculée.
- **2026-12-17** — `entraille-dock` : rendu plus doux — lissage « ressort amorti critique » (accélération et décélération continues, sans rebond) pour la position et l'apparition du zoom (0,12 s / 0,18 s), vague élargie (sigma 1,3 → 1,7 taille d'icône).
- **2026-12-17** — `entraille-dock` : saccade entre deux icônes → disposition calculée à la main (le point survolé reste sous la souris, la rangée s'étend autour, place réservée exacte), infobulle Plasma remplacée par une étiquette dessinée dans le dock, panneau 5,7 → 7 gridUnit pour l'étiquette. Placement vérifié par simulation (continu, sans débordement).
- **2026-12-17** — `entraille-dock` : plus de téléportation du zoom quand la souris ressort puis revient ailleurs avant la fin de l'animation (recentrage instantané seulement si le zoom est retombé, intensité < 0,05 ; sinon glissement lissé).
