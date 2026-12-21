# entraille-ilot

Îlot Entraille : la barre du haut devient une **pilule noire flottante**, centrée, à 5 px du bord de l'écran
(28 px de haut, entièrement arrondie, fin contour clair). Le reste de la barre est transparent.

## Étape 1
- Largeur unique `largeurIlot` (440 px, `main.qml`) : pilule, îlot déplié, notifications, activités, page musique,
  hub et sous-pages font toujours la même largeur ; les cases du hub en sont déduites.
- Îlot replié (pilule de 440 px) : loupe à gauche (ouvre le lanceur de la barre, `activateLauncherMenu` :
  entraille-lanceur s'il est installé, sinon le menu de KDE), heure au centre, à droite Bluetooth (atténué s'il est
  coupé), Wi-Fi (icône de la connexion : signal, filaire ou déconnecté) et pile dessinée sans pourcentage (verte en
  charge, rouge ≤ 20 %). Note de musique après la loupe (éclairée pendant une lecture) : clic = page « musique »
  (lecteur MPRIS en cours, quel qu'il soit : pochette, titre, artiste, précédent / lecture-pause / suivant).
- Survol de la pilule : léger zoom (×1,04) ; l'îlot ne se déplie qu'au clic. Ombre portée sous la forme
  (shader, ombre commune du thème) : courte (~3 px) sous la pilule, plus longue déplié et sur les notifications ;
  s'efface quand la barre s'étend. La fenêtre de l'îlot garde une taille fixe (largeur de l'écran × 36 px) entre
  pilule et barre : un redimensionnement de fenêtre « layer shell » pouvait afficher 1-2 images fausses ; seul
  le dépliage l'agrandit, vers le bas.
- Largeur animée par un léger ressort (`OutBack`), prête pour les activités.
- Fond du panneau Plasma masqué (même technique que le dock).

## Étape 2 : déploiement au survol
- Survol de la pilule (120 ms) ou clic → une fenêtre *layer shell* (`org.kde.layershell`, couche Top, ancrée en
  haut, centrée) se pose exactement sur la pilule et la fait grandir vers le bas (400 px, ressort `OutBack`).
- Contenu : heure en grand, date ; batterie (« en charge ») ; réseau (icône + connexion) ; curseurs volume
  (clic sur l'icône = muet, molette possible) et luminosité (un par écran réglable, jamais à 0).
- La souris quitte l'îlot 300 ms → repli (`OutQuint`), puis la fenêtre est masquée. Pas de repli pendant un glisser.
- L'îlot déplié reste flottant (coins arrondis de 28 px partout).
- Fichiers : `Forme.qml` (pilule flottante), `Pile.qml`, `Curseur.qml`.

## Étape 3 : volume et luminosité
- Volume ou luminosité changés (touches, autre appli) → la pilule s'élargit à 300 px pendant 1,6 s : icône,
  jauge, pourcentage (fondu croisé avec l'heure / batterie). Ignoré pendant 3 s au démarrage et quand l'îlot
  est déplié (on y règle déjà ces valeurs).
- Bulles de KDE masquées par le script KWin `entraille_ilot_osd` (`onScreenDisplay` et `resourceName`
  plasmashell → opacité 0). **Toutes** les bulles de Plasma sont concernées (micro coupé, disposition du
  clavier… aussi).

## Étape 4 : batterie
- Chargeur branché → « En charge » en vert (2,5 s) ; débranché → « Sur batterie » ; pourcentage et pile à droite.
- Batterie qui passe sous 20, 10 puis 5 % (hors charge) → « Batterie faible » en rouge (4 s), une fois par seuil.
- Réglages en tête de `main.qml` : `dureeBatterie`, `dureeFaible`, `seuilsFaible`.

## Étape 5 : notifications
- Le service de notifications (`org.freedesktop.Notifications`) appartient à l'applet de notifications de KDE,
  contenu dans la zone de notification gardée dans la barre (voir étape 6). Sans lui, plus aucune notification
  n'est reçue.
- Nouvelle notification → l'îlot s'agrandit en 400 × 72 : icône de l'appli, nom, titre, texte (1 ligne).
  5 s (10 s si critique), prolongé tant que la souris est dessus ; clic = action par défaut de la notification.
- Bulles de KDE : rendues invisibles par le script KWin (qui refuse de les déplacer) ; placées en haut au
  centre (`plasmanotifyrc [Notifications] PopupPosition=TopCenter`, valeur d'origine sauvegardée), sous l'îlot
  qui passe en couche *Overlay* pour rester au-dessus et cliquable.

## Étape 6 : applis en arrière-plan
- La zone de notification de KDE (`org.kde.plasma.systemtray`) est déplacée dans la fenêtre de l'îlot (invisible
  en pilule, affichée en barre étendue) : elle reçoit les notifications (son applet de notifications interne) et suit les applis en arrière-plan.
- L'îlot déplié affiche leurs icônes (`systemTrayModel`, éléments `StatusNotifier` non masqués), sans texte au survol.
  Clic = ouvrir l'appli, clic droit = son menu, clic milieu = action secondaire. Le menu s'ouvre sous la pilule
  et l'îlot se replie aussitôt.

## Hub de réglages (en cours)
- Entrée du hub (Centre de contrôle, icône à curseurs) :
  - îlot déplié : rond bleu en haut à droite, à côté de la batterie et du réseau ;
  - barre longue : même icône à droite de la barre, juste avant la date et l'heure ; un clic déplie
    l'îlot directement sur le hub.
  L'îlot prend la forme d'un centre de contrôle (grille de 5 colonnes × 3 rangées, cases déduites de la largeur
  de l'îlot (`cote`, ~70 px) ; boutons et icônes proportionnels à la case ; tuiles grises
  translucides très arrondies, même ressort ; retour par la flèche, refermé avec l'îlot).
- Style commun : `Style.qml` (singleton, `qmldir`) — palette, gris, textes, ronds, rayons, durées.
- Tuiles (fichiers `Tuile.qml`, `Rond.qml`, `CurseurVertical.qml`) :
  - connexions (2 × 2) : Wi-Fi, Bluetooth (bleus), mode avion (orange), économie d'énergie (jaune) ;
  - écrans (sélecteur d'affichage de KDE), réglages système (1 × 1) ;
  - Ne pas déranger (3 × 1, violet) ;
  - grands curseurs verticaux luminosité (premier écran) et volume (1 × 3, remplissage découpé par un masque arrondi) ; clic droit sur le volume
    (chevron en haut) = liste des sorties audio.
- API : `org.kde.plasma.networkmanagement` (Handler, EnabledConnections, Configuration), `org.kde.bluezqt`,
  `NotificationManager.Settings`, `brightnesscontrolplugin`,
  `org.kde.plasma.private.batterymonitor` (PowerProfilesControl), moteur `executable` (kscreen, systemsettings).
- Sous-pages (A3), même largeur que le hub, retour vers le hub par la flèche :
  - Wi-Fi : clic droit / appui long sur le rond Wi-Fi ; liste des réseaux (scan à l'ouverture), coche sur le réseau
    connecté, cadenas si protégé ; clic = connecter / déconnecter (réseau inconnu : mot de passe demandé par KDE) ;
  - Bluetooth : clic droit / appui long sur le rond Bluetooth ; appareils appairés, clic = connecter / déconnecter
    (l'appairage reste dans les réglages système) ;
  - Sortie audio : clic droit sur le curseur de volume ; clic sur une sortie = sortie par défaut.
  - Plus de 6 lignes : la liste défile.
- Finition (A4) :
  - glissement latéral façon iOS entre l'îlot, le hub et les sous-pages (en plus du fondu) ;
  - pastille à chevron sur les ronds Wi-Fi et Bluetooth, chevron sur la tuile audio : une liste existe ;
  - Échap remonte d'un niveau (sous-page → hub → îlot) ; le clavier n'est pris que dans le hub ;
  - hub et sous-pages : 1,2 s de tolérance quand la souris sort ; pendant la demande de mot de passe Wi-Fi
    de KDE, l'îlot reste ouvert (1 min au plus) ;
  - fluidité : la fenêtre garde une taille fixe pendant l'animation (ancienne taille, nouvelle, rebond) et
    n'est ajustée qu'à la fin, au lieu d'être redimensionnée à chaque image.
- Tiroir quand une fenêtre est agrandie : voir plus bas.

## Fenêtre agrandie (en cours)
- Détection (B5) : `org.kde.taskmanager` (TasksModel filtré sur l'écran de l'îlot, le bureau virtuel et
  l'activité en cours, sans les fenêtres réduites ni cachées, seulement les agrandies au maximum) →
  propriété `fenetreAgrandie`.
- Barre longue (remplace le tiroir) : fenêtre agrandie → la pilule s'élargit en barre sur toute la largeur
  de l'écran, collée en haut, coins droits, comme la barre de menus de macOS. Reprise de la barre du thème
  MacTahoe-Dark (vinceliuice, GPL-3, ancienne barre du haut), mais en noir #000000, même couleur que la
  pilule : menu global à gauche, icônes de la zone de
  notification réaffichées à droite (leurs fenêtres s'ouvrent sous elles). La pilule se défait comme sur
  macOS : heure au centre, à l'extrême droite Centre de contrôle puis date (« Sam. 19 déc. », clic = îlot
  déplié) ; l'heure reste au centre, la même horloge en pilule et en barre, zone de notification (batterie comprise) à leur gauche ; la pilule ne réapparaît au
  centre que le temps d'une activité (volume, luminosité, batterie) ;
- Forme pilule → barre dessinée par un shader (`contents/shaders/barre.frag`, compilé en `barre.frag.qsb`
  avec `qsb-qt6`, voir l'en-tête du fichier ; nécessite `qt6-qtshadertools` seulement pour recompiler) :
  sa progression (uniforme « progres ») est animée par une NumberAnimation calée sur la synchro verticale
  de l'écran (une valeur par image affichée).
- Fond : UNE seule surface pour la pilule, la barre étendue et l'îlot déplié (dessinée par le shader
  `barre.frag`), dans la matière commune du thème (`matiere` de `entraille-variables`, comme le dock et
  Spotlight) : opaque (`Style.fond`, `fond_ilot`), transparent (`Style.fondVoile`, opacité `matiere_opacite`),
  verre (voile + flou de KWin, `Verre.qml`) ou aquarelle (fond d'écran flouté sous le voile,
  `contents/code/fond-ecran.sh`, copié depuis `entraille-variables/qml/`, relu à chaque barre longue).
  L'îlot n'utilise pas `Matiere.qml` : sa forme (pilule ↔ barre, encoche) n'est pas un rectangle arrondi ;
  même rendu, même ombre (`barre.frag` et `ombre.frag` partagent le calcul).
- Transition pilule ↔ barre en deux temps : la forme s'étale comme un liquide, puis le contenu
  de la barre (menu global, zone de notification, date et heure) se dévoile avec un flou qui se résorbe
  (MultiEffect) ; au retour, le contenu se brouille et s'efface pendant que la forme se rétracte (en parallèle, ~150 ms). Le
  menu global n'est affiché qu'en barre longue ; fenêtre restaurée → pilule flottante, aussitôt (synchronisée avec la
  restauration). Durée et courbe de la forme lues dans `kwinrc` `[Effect-entraille_agrandir] Duree / Courbe`,
  les mêmes que l'étirement des fenêtres de `entraille-animations` (défaut sans ce module : `duree_agrandir` / `courbe_agrandir` de `entraille-variables`). Barre unique : la fenêtre de l'îlot (taille
  fixe : largeur de l'écran × 36 px) dessine la pilule comme la barre étendue ; la zone de
  notification et le menu global y sont déplacés, rendus au panneau à la désinstallation. La barre du panneau
  ne dessine plus rien et reste toujours visible (36 px réservés) : plus de changement de mode ni
  de glissement (cause des saccades et artefacts du tiroir). Au démarrage, une barre laissée en masquage
  automatique par l'ancien tiroir est remise toujours visible.

## Fonctions de l'ancienne barre
- Menu global (`org.kde.plasma.appmenu`) gardé à gauche de la barre du haut, comme macOS (`remplacer.js` le
  garde ou l'ajoute en première place ; `restaurer.js` le remet à sa place d'origine). La pilule se centre sur l'écran (et non sur la place qui reste à l'îlot). Seules les applis qui
  exportent leur menu (applis KDE, Qt…) l'affichent.
- Widgets de KDE de la zone de notification (presse-papiers, périphériques, météo, coffres-forts, méthode
  de saisie, KDE Connect, clavier, imprimantes, caméra) ; ceux déjà couverts par l'îlot sont écartés :
  - actifs (clé USB branchée, impression en cours, presse-papiers rempli…) : dans la rangée des applis de
    l'îlot déplié ;
  - clic : leur fenêtre habituelle s'ouvre sous l'îlot (fenêtre surgissante de la zone de notification
    rattachée à la pilule).

## Ce que fait install.sh
1. Installe / met à jour le plasmoïde `org.entraille.ilot`.
2. `remplacer.js` sur la barre du haut : retire ses widgets (menu d'appli, espaceur, horloge), garde la zone de
   notification (cachée par l'îlot) et `org.entraille.lanceur` avec son icône cachée (`iconeCachee=true`, touche Windows seule),
   ajoute l'îlot, panneau à 36 px, non flottant, toujours visible.
3. Installe et active le script KWin `entraille_ilot_osd` (`kwinrc [Plugins] entraille_ilot_osdEnabled=true`).
4. `PopupPosition=TopCenter` dans `plasmanotifyrc` (valeur d'origine dans `popupposition`).
5. Sauvegarde l'état d'origine une seule fois : `~/.local/state/linuxaddon/entraille-ilot/barre.json`.

`uninstall.sh` remet les widgets d'origine (et l'option date de l'horloge), la hauteur et le mode du panneau,
réaffiche l'icône du lanceur, retire l'îlot et le script KWin, remet la zone de notification à sa place d'origine (bulles de KDE de nouveau visibles),
remet la position d'origine des bulles de notification. Redémarrer Plasma après chaque opération.

## Dépendances
- **`entraille-variables`** (requis) : valeurs du thème (couleurs, rayons, tailles, durées) lues à l'installation
  par `../entraille-variables/theme.py` (`~/.config/entraille/theme.json`, sinon valeurs de référence).
- `entraille-lanceur` (facultatif) : s'il est dans la barre, il y reste, icône cachée. **Nécessite sa version avec
  le réglage `iconeCachee`.**
- `entraille-verre` (facultatif) : flou de KWin pour la matière « verre » (`Verre.qml`, chargé par un `Loader`) ;
  sans lui, la matière verre se limite à une teinte translucide.
- Une barre en haut de l'écran (`entraille-disposition`).
- Modules QML : `org.kde.plasma.plasma5support` (moteur `powermanagement`), `QtQuick.Shapes`, `org.kde.layershell`,
  `org.kde.plasma.private.volume`, `org.kde.plasma.private.brightnesscontrolplugin`, `org.kde.plasma.networkmanagement`,
  `org.kde.notificationmanager`, `org.kde.bluezqt`, `org.kde.plasma.private.batterymonitor`, `org.kde.taskmanager`.
- Applet `org.kde.plasma.systemtray` (fourni par Plasma).
- Pas de `sudo`.
