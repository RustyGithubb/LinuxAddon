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
| `entraille-dock` | gui | en cours | oui | non | Widget dock maison (QML) avec zoom macOS ; requiert un panneau en bas + `entraille-plasma` |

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
- **2026-12-17** — `entraille-dock` : glisser-déposer — réordonner une icône dans le dock (les autres s'écartent avec le même lissage que le zoom), dépôt d'une appli depuis le lanceur ou un `.desktop` (place ouverte à l'endroit visé, appli épinglée). Ordre et applis épinglées enregistrés après chaque changement (`syncLaunchers` + configuration). Non testé sur l'hôte.
- **2026-12-17** — `entraille-dock` : désynchro fond / icônes pendant un changement d'ordre corrigée. On ne lisse plus les positions mais seulement le saut dû au nouvel ordre : décalages par icône et par bord du fond, résorbés avec le même lissage ; le zoom s'applique sans retard. Recalcul immédiat après un dépôt ou une annulation ; un dépôt externe garde la place vide ouverte jusqu'à l'insertion de l'appli (pas de saut).
- **2026-12-17** — `entraille-dock` : liste des fenêtres d'une appli — clic gauche sur une appli à plusieurs fenêtres ouvre la liste (active cochée, réduites signalées), clic droit l'affiche au-dessus des actions ; « Tout fermer » si plusieurs fenêtres. Menu construit à l'ouverture. Non testé sur l'hôte.
- **2026-12-17** — `entraille-dock` : liste des fenêtres ne s'ouvrait pas (erreurs lues dans le journal) — placement de menu inexistant (TopPosedCenterAligned → TopPosedLeftAligned), `addSeparator` absent (remplacé par un MenuItem `separator`/`section`), `destroy` sur des éléments déjà supprimés par `clearMenuItems`. Journal de l'hôte lisible depuis Claude : `flatpak-spawn --host journalctl -b _COMM=plasmashell`.
- **2026-12-17** — `entraille-dock` : aperçu des fenêtres façon macOS — bulle (PlasmaCore.Dialog) au survol prolongé d'une appli ouverte, aperçus en direct via PipeWire (`ScreencastingRequest` + `PipeWireSourceItem`), clic = activer, croix / clic du milieu = fermer, icône si fenêtre réduite. Non testé sur l'hôte.
- **2026-12-17** — `entraille-dock` : aperçus vides — bulle de taille nulle à l'ouverture (taille désormais calculée) et flux jamais prêt car l'aperçu n'était visible qu'une fois prêt (désormais toujours visible, icône derrière). Messages de diagnostic `entraille-dock:` dans le journal (retirés depuis).
- **2026-12-17** — `entraille-dock` : aperçu des fenêtres réduites — le flux n'est plus masqué pour une fenêtre réduite (au cas où KWin fournit une image) ; sinon affichage de la dernière capture mémorisée (grabToImage à chaque aperçu visible), sinon icône. Limite : fenêtre réduite sans aperçu préalable → icône.
- **2026-12-17** — `entraille-dock` : journal → KWin fournit un flux « prêt » mais vide pour les fenêtres réduites ; la capture mémorisée passe désormais devant. Capture juste avant la réduction par clic sur le dock (flux quasi invisible + grabToImage, réduction au plus tard après 400 ms).
- **2026-12-17** — `entraille-dock` : forme des aperçus (proportions de la fenêtre, coins arrondis par masque MultiEffect, contour, survol) et animation flou d'apparition / disparition par aperçu (décalée, réversible) ; fermeture animée ou immédiate (`fermerApercu(immediat)`). Réglages en tête de la section aperçu. Non testé sur l'hôte.
- **2026-12-17** — `entraille-dock` : animation flou portée sur toute la bulle d'aperçu — Dialog sans fond Plasma (`NoBackground`), fond / contour / ombre dessinés dans la bulle et animés avec elle (grandit depuis le dock). Animation par aperçu conservée seulement au changement d'appli bulle ouverte.
- **2026-12-17** — `entraille-dock` : apparition de la bulle d'aperçu ralentie (260 → 340 ms).
- **2026-12-17** — `entraille-dock` : bulle d'aperçu décalée par le zoom → placée au-dessus de la position finale de l'icône (disposition à zoom complet autour de la souris), via deux repères invisibles alternés (le Dialog Plasma ne se replace qu'au changement de `visualParent`, pas de méthode de positionnement exposée).
- **2026-12-17** — `entraille-dock` : masquage automatique façon macOS (choix de Dorian) — panneau en `autohide` ; KWin `[ScreenEdges] RemainActiveOnFullscreen=true` pour réapparaître au-dessus d'une fenêtre plein écran (valeur d'origine sauvegardée / restaurée). Modification KWin globale : touche tous les bords et coins actifs.
- **2026-12-17** — `entraille-dock` : masquage automatique et réapparition en plein écran validés par Dorian.
- **2026-12-17** — Relecture avant commit (agent `relecteur`) et corrections `entraille-dock` : bulle fermée proprement quand l'appli n'a plus de fenêtre ; captures des fenêtres fermées supprimées (fuite mémoire) ; bulle et survol réinitialisés quand une appli est ajoutée / retirée / déplacée ; capture tardive ne déclenche plus de réduction ; glisser annulé si une appli s'ouvre ou se ferme pendant le déplacement.
- **2026-12-17** — `entraille-dock` : croix de fermeture des aperçus remplacée par un bouton rouge reprenant la DA de `entraille-fenetres` (rond 236,95,88, contour sombre, croix sombre au survol, plus foncé au clic), 18 → 22 px.
- **2026-12-17** — Bouton rouge des aperçus et corrections de la relecture validés par Dorian.
