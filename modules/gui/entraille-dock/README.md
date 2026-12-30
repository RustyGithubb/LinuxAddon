# entraille-dock

Widget Plasma **Entraille Dock** (`org.entraille.dock`) : remplace le gestionnaire de tâches du dock
et ajoute le **zoom au survol façon macOS**.

## Fonctionnement
- Applis épinglées + applis ouvertes, regroupées par application.
- Clic : lance l'appli, la met au premier plan, ou la réduit si elle est déjà active.
  Appli avec **plusieurs fenêtres** : liste de ses fenêtres (titre, active cochée, réduites signalées) ;
  un clic sur une fenêtre la met au premier plan.
- Clic du milieu : nouvelle fenêtre.
- Clic droit : liste des fenêtres (si plusieurs), puis nouvelle fenêtre, garder dans le dock / retirer,
  fermer (« Tout fermer » s'il y a plusieurs fenêtres).
- Point sous les applis ouvertes (plus clair pour l'appli active).
- Nom de l'appli survolée affiché au-dessus de l'icône, dessiné dans le dock (pas d'infobulle Plasma).
- **Aperçu des fenêtres** : survol prolongé (0,45 s) d'une appli ouverte → bulle au-dessus de l'icône avec
  l'aperçu en direct de chacune de ses fenêtres et leur titre. Passer à une autre appli change la bulle
  immédiatement. Clic : met la fenêtre au premier plan ; bouton rouge (style des boutons de fenêtre, croix au survol)
  ou clic du milieu : la ferme.
  Fenêtre réduite (KWin ne la dessine plus) : dernière capture mémorisée par le dock quand son aperçu
  était visible ou **juste avant sa réduction par un clic sur le dock**, sinon icône de l'appli.
  (Une fenêtre réduite par le bouton de sa barre de titre n'est capturée que si son aperçu a déjà été vu.)
  Forme : aperçu aux proportions de la fenêtre, coins arrondis, contour fin (plus clair et léger
  grossissement au survol), titre gris (clair pour la fenêtre active).
  Animation : **toute la bulle** (fond dessiné par le dock, ombre, aperçus) apparaît du flou au net avec
  fondu et léger agrandissement depuis le dock ; disparition inverse (reprend si la souris revient).
  La taille suit le ressort commun (`Ressort.qml`) : bulle refermée puis rouverte en route, sans à-coup.
  En passant d'une appli à l'autre bulle ouverte, les nouveaux aperçus apparaissent un à un (décalage 40 ms).
- **Glisser-déposer** :
  - maintenir le clic sur une icône et la glisser pour changer sa place ; les autres s'écartent en douceur.
    Lâchée hors du dock : rien ne change ;
  - glisser une appli depuis le lanceur ou un fichier `.desktop` (Dolphin) : une place s'ouvre,
    l'appli y est épinglée (ou déplacée si elle est déjà dans le dock).
- **Sauvegarde** : après chaque déplacement, ajout ou retrait, l'ordre et la liste des applis épinglées
  sont enregistrés dans la configuration du widget.
- **Zoom** : l'icône sous la souris grossit (×1,7), ses voisines un peu moins (courbe en cloche),
  le zoom accélère puis décélère en douceur vers la souris (ressort amorti critique, sans rebond) ;
  vague large qui fait grossir progressivement les voisines.
- Fond du dock : noir uni #000000 et liseré blanc à 8 %, mêmes valeurs que la pilule et la barre du haut (`entraille-ilot`, `Style.fond` / `Style.contour`) : à changer ensemble.

## Comment le zoom déborde
Plasma ne laisse pas un widget dessiner hors de son panneau. Le panneau du bas est donc plus haut
(≈ 7 × gridUnit à 100 %) que le dock visible : sa partie haute est transparente et accueille les icônes agrandies.
- Le widget dessine lui-même le fond et l'ombre du dock, et **masque le fond du panneau Plasma**
  (vérifié au démarrage et quand la hauteur du panneau change).
- Comme sur macOS, le point survolé reste exactement sous la souris : les icônes sont placées à la main et
  la rangée s'étend autour du curseur (pas de glissement des icônes sous la souris).
- Performance : icônes dessinées une fois à taille maximale (texture avec mipmaps) puis mises à l'échelle,
  ombre sans flou, disposition calculée une seule fois par image.
- Le panneau passe en **masquage automatique** (façon macOS) : le dock se cache dès que la souris
  s'éloigne et réapparaît quand elle touche le bas de l'écran, **y compris au-dessus d'une fenêtre en plein écran**.
  Caché, il ne bloque aucun clic.
- **Apparition et rangement** : effet KWin `entraille_dock_glisse`, sur le ressort du thème : rebond marqué
  à l'apparition (dépasse d'environ 18 px), aucun au rangement, demi-tour en route sans à-coup.
  - Force du rebond : `REBOND` (0.42 ; plus petit = plus de rebond) et `REPONSE_APPARITION` (420 ms) en haut de
    `entraille_dock_glisse/contents/code/main.js`, puis `./install.sh`.
  - Remplace le glissement de KWin (`slidingpopups`) pour ce panneau seulement ; les autres popups gardent le leur.
  - Course limitée à la partie visible du dock, pour qu'il paraisse dès les premières images.
  - Glissement de KWin conservé : bureau affiché ou vue d'ensemble, premier mouvement après l'ouverture de session,
    animations de KDE coupées. Le délai avant le rangement (0,5 s) est celui de Plasma.
- **Lueur des bords d'écran** : l'effet KWin `screenedge` (halo blanc à l'approche de la souris) est coupé, sur
  tous les bords et coins actifs ; ceux-ci fonctionnent toujours. Rendu par `uninstall.sh`.
- Pour le plein écran, le réglage KWin « bords d'écran actifs en plein écran »
  (`kwinrc` → `[ScreenEdges] RemainActiveOnFullscreen=true`) est activé. Il concerne tous les bords et
  coins actifs de l'écran ; sa valeur d'origine est sauvegardée et restaurée par `uninstall.sh`.

## Installation
```
./install.sh     # installe le widget, sauvegarde le panneau, remplace le gestionnaire de tâches
./uninstall.sh   # remet le gestionnaire de tâches Plasma et l'état d'origine du panneau
```
- Sans `sudo`.
- Dépendances : `kpackagetool6`, `qdbus-qt6`, Qt ≥ 6.5 (`QtQuick.Effects`), KPipeWire (`org.kde.pipewire`, fourni avec Plasma 6).
- **`entraille-variables`** (requis) : valeurs du thème (couleurs, rayons, tailles, durées) lues à l'installation
  par `../entraille-variables/theme.py` (`~/.config/entraille/theme.json`, sinon valeurs de référence). Le fond
  du dock est la matière commune du thème : `entraille-variables/qml/Matiere.qml` et `fond-ecran.sh`, copiés
  dans le widget à l'installation.
- `entraille-verre` (facultatif) : flou de KWin pour la matière « verre » ; sans lui, teinte translucide seule.
- **Requiert** :
  - un panneau en bas de l'écran (par ex. `entraille-disposition`) ;
  - `entraille-plasma` : il retire l'ombre et le flou des panneaux. Avec un autre thème, un rectangle
    d'ombre ou de flou apparaît autour de la zone transparente.
- Les applis épinglées sont reprises du gestionnaire de tâches remplacé, et rendues à la désinstallation.

## Modifier
- Zoom : clé `zoom` (défaut 1.7) dans `contents/config/main.xml`.
- Marges, écarts, arrondi, douceur du zoom (`tempsSuivi`, `tempsApparition`, `largeurVague`) : réglages en haut de `org.entraille.dock/contents/ui/main.qml`.
- Taille du dock : `taille_dock` (Visceral Settings › Dock, 60 à 150 %, défaut 100). Icônes, écart, marge du fond, arrondi
  et point suivent ensemble ; nom au survol, marge basse et aperçus gardent leur taille.
- Hauteur du panneau : calculée par `install.sh` (`HAUTEUR`). Après modification : `./install.sh` puis, si besoin,
  `systemctl --user restart plasma-plasmashell`.

## Plusieurs écrans
- Réglage `dock_ecrans` (Visceral Settings › Dock) : `principal` (défaut, écran 0 de Plasma) ou `tous`.
- `tous` : `ecrans.js` (lancé par `install.sh`) ajoute un panneau du bas avec le dock sur chaque écran qui n'en a
  pas (masquage automatique, même zoom, applis épinglées copiées de l'écran principal à la création), marqué
  `entrailleEcran` ; en `principal`, seuls les panneaux marqués sont retirés. Chaque dock montre toutes les
  fenêtres ; ses applis épinglées sont ensuite propres à son écran.

## Fichiers touchés
- `~/.local/share/plasma/plasmoids/org.entraille.dock/` (ajouté)
- `~/.config/plasma-org.kde.plasma.desktop-appletsrc` (via Plasma : widget et réglages du panneau du bas)
- `~/.local/state/linuxaddon/entraille-dock/panneau.json` (hauteur, flottant, masquage d'origine)
- `~/.config/kwinrc` : `[ScreenEdges] RemainActiveOnFullscreen`, `[Plugins] entraille_dock_glisseEnabled`, `[Plugins] screenedgeEnabled`
- `~/.local/share/kwin/effects/entraille_dock_glisse/` (ajouté)
- `~/.local/state/linuxaddon/entraille-dock/kwin-plein-ecran` (valeur d'origine)
- `~/.local/state/linuxaddon/entraille-dock/kwin-lueur-bord` (valeur d'origine)

## Limites
- L'effet de glissement annule celui de KWin par une astuce (plein écran pris puis rendu dans le même instant) :
  à revérifier après une mise à jour de Plasma.
- L'ordre des applis ouvertes non épinglées n'est pas conservé après leur fermeture (comme dans Plasma).
- Les aperçus passent par PipeWire (comme le dock de Plasma) : nécessite une session Wayland.
- Le fond du panneau est masqué par une astuce (recherche de l'élément `panel-background`) :
  peut casser avec une future version de Plasma.

## Position des icônes (réduction en génie)
Le dock publie à KWin la position de chaque icône d'appli ouverte (`requestPublishDelegateGeometry`) :
au repos (zoom retombé), après tout changement d'applis ou de taille, et juste avant une réduction depuis le dock.
L'effet de réduction (lampe magique, cf. `entraille-animations`) aspire ainsi la fenêtre dans son icône.
