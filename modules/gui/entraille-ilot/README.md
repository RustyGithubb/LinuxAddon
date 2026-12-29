# entraille-ilot

Îlot Entraille : la barre du haut devient **trois bulles flottantes**, centrées, à 5 px du bord de l'écran
(`hauteur_pilule`, 36 px de haut, entièrement arrondies, fin contour clair), qui se mélangent comme un liquide. Le reste de la barre est transparent.

## Étape 1
- Largeur unique `largeurIlot` (440 px, `main.qml`) : panneaux, notifications, activités, hub et
  sous-pages font toujours la même largeur ; les cases du hub en sont déduites.
- Îlot replié (trois bulles) : loupe à gauche (ouvre le lanceur de la barre, `activateLauncherMenu` :
  entraille-lanceur s'il est installé, sinon le menu de KDE), date et heure au centre, à droite Bluetooth (atténué s'il est
  coupé), Wi-Fi (icône de la connexion : signal, filaire ou déconnecté) et pile dessinée sans pourcentage (verte en
  charge, rouge ≤ 20 %). Note de musique après la loupe (éclairée pendant une lecture) : clic = panneau de gauche.
- **Un panneau par bulle** (`ouvrirBulle()`), selon la bulle cliquée :
  - gauche (`page = "musique"`) : lecteur MPRIS en cours (pochette, titre, commandes, position), volume, étagère ;
  - centre (`page = ""`) : heure et date, minuteur, quotas Claude, applis en arrière-plan ;
  - droite (`page = "controle"`) : batterie, tuiles Wi-Fi et Bluetooth (icône = bascule, tuile = liste), luminosité,
    rond bleu vers le hub. Le retour du hub y ramène ; celui d'une liste ramène à la page qui l'a ouverte.
  Seule la bulle cliquée grandit (`largeur_ilot`), les deux autres restent à côté, poussées par elle, et ouvrent leur
  panneau au clic : l'ancien se vide dans le nouveau (`Bulles.qml` : `ouvertures`, `parts`). L'ensemble (~700 px) reste
  centré sur l'écran. Chaque page est découpée par sa bulle (composant `Panneau`). En encoche et par-dessus la barre
  étendue : un seul îlot, au centre, sans voisines ; une fenêtre agrandie ou restaurée panneau ouvert le fait glisser
  (`recentrage`). Une notification reçue panneau ouvert s'affiche au repli.
  Clic pendant une activité : volume → gauche ; luminosité, batterie → droite. Barre étendue : heure et date → centre.
- Survol : la bulle s'étire et pousse les autres ; l'îlot ne se déplie qu'au clic. Ombre portée sous la forme
  (shader, ombre commune du thème) : courte (~3 px) sous la pilule, plus longue déplié et sur les notifications ;
  s'efface quand la barre s'étend. La fenêtre de l'îlot garde une taille fixe (largeur de l'écran × 44 px, 36 en barre étendue posée) entre
  pilule et barre : un redimensionnement de fenêtre « layer shell » pouvait afficher 1-2 images fausses ; seul
  le dépliage l'agrandit, vers le bas.
- Hauteur et arrondi animés par le ressort commun (`entraille-variables/qml/Ressort.qml`, copié par `install.sh`) :
  vitesse gardée si l'on interrompt le mouvement, léger rebond à l'ouverture, aucun au repli. Vivacité tirée de
  `duree_ressort`. La largeur est fixe.
- Heure fournie par l'horloge de Plasma (`org.kde.plasma.clock`) : un réveil par minute au lieu d'un par seconde.
- Souris : la fenêtre de l'îlot ne prend les clics que sur les bulles, la barre étendue et l'îlot déplié
  (`zonesSouris`, `Clics.qml`, élément `ZoneClics` du greffon `entraille-verre`) ; ailleurs ils vont aux fenêtres
  derrière. Sans le greffon : toute la largeur de l'écran les prend.
- Fond du panneau Plasma masqué (même technique que le dock).

## Plusieurs écrans
- Réglage `ilot_ecrans` (Visceral Settings › Pilule) :
  - `principal` (défaut) : une seule pilule, sur l'écran 0 de Plasma ;
  - `tous` : une barre du haut avec l'îlot sur chaque écran ; notifications et activités (volume, luminosité,
    batterie) seulement sur l'écran du curseur ;
  - `curseur` : seule la pilule de l'écran du curseur est affichée, les autres se rangent (comme en plein écran).
- `ecrans.js` (lancé par `install.sh`) ajoute une barre du haut (menu global, îlot, zone de notification, même hauteur)
  sur chaque écran qui n'en a pas, marquée `entrailleEcran` dans la configuration de l'îlot ; en `principal`, seules
  les barres marquées sont retirées. Une barre du haut déjà présente sans îlot est laissée telle quelle. Écran
  branché plus tard : relancer `install.sh` (Visceral Settings le fait à chaque changement de la pilule).
- Écran du curseur : script KWin `entraille_ilot_ecran` (actif hors `principal`) ; à chaque changement d'écran,
  il écrit le nom de l'écran (`ecranActif`, `contents/config/main.xml`) dans la configuration de chaque îlot.
  Sans lui, l'écran 0 de Plasma compte comme écran du curseur.

## Fenêtres derrière les bulles
- La barre du haut ne réserve aucune place (`hiding = "windowsgobelow"`) : une fenêtre non agrandie peut monter
  jusqu'au bord de l'écran, derrière les bulles. Le panneau, vide, laisse passer la souris (`traverserPanneau`),
  sauf en mode édition de Plasma.
- Fenêtre agrandie : le script KWin `entraille_ilot_haut` la pose sous la barre étendue (36 px), avant qu'elle ne
  reçoive sa taille (un seul redimensionnement). Il attend la barre si elle arrive après (ouverture de session).

## Plein écran
- Réglage `ranger_plein_ecran` (activé par défaut, Visceral Settings › Pilule) : une fenêtre en plein écran (vidéo,
  jeu…) sur l'écran de la pilule, le bureau et l'activité en cours → la pilule se replie (déplié, notification,
  activité), remonte hors de l'écran en s'effaçant, puis sa fenêtre est masquée (couche Overlay : elle passerait
  sinon devant la vidéo). Ni notification ni activité (volume, luminosité, batterie) pendant le plein écran ;
  la pilule revient à la sortie. Détection : `TasksModel` filtré par écran, rôle `IsFullScreen`.

## Écran de déconnexion
- Tant que l'écran de déconnexion de KDE est ouvert (service D-Bus `org.kde.LogoutPrompt`), l'îlot est rangé comme en
  plein écran, quel que soit `ranger_plein_ecran` ; il revient si l'on annule.

## Popups de la zone de notification
- `HabillagePopups.qml` retouche les popups de KDE (volume, réseau, Bluetooth…) à leur ouverture : titre à 1,5 fois
  `police_titre`, boutons orange (réglages), vert (garder ouvert, point visible quand c'est actif) et rouge (fermer) à droite
  comme sur les fenêtres, boutons pleins et listes déroulantes en pilule, popup détaché de la barre (8 px) pour garder
  ses quatre coins ronds.
- L'en-tête vient du code de KDE, sans point d'entrée prévu : si une pièce attendue manque après une mise à jour de Plasma,
  l'en-tête d'origine reste en place.

## Étape 2 : déploiement au clic
- La fenêtre de l'îlot grandit vers le bas (ressort commun) ; le survol est lu sur toute la fenêtre (`survolFenetre`),
  sinon les icônes des bulles le prendraient et l'îlot se refermerait sous la souris.
- La souris quitte l'îlot 300 ms → repli (ressort sans rebond), puis la fenêtre est masquée. Pas de repli pendant un glisser.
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
  - panneau de droite : rond bleu en haut à droite ;
  - barre longue : même icône à droite de la barre, juste avant la date et l'heure ; un clic déplie
    l'îlot directement sur le hub.
  L'îlot prend la forme d'un centre de contrôle (grille de 5 colonnes × 3 rangées, cases déduites de la largeur
  de l'îlot (`cote`, ~70 px) ; boutons et icônes proportionnels à la case ; tuiles grises
  translucides très arrondies, même ressort ; retour par la flèche, refermé avec l'îlot).
- Style commun : `Style.qml` (singleton, `qmldir`) — palette, gris, textes, ronds, rayons, durées, vides.
- Vides en hauteur, partout les mêmes : `espaceBloc` 20 (entre blocs), `espaceGroupe` 12 (titre et contenu, rangées
  de même nature), `espaceLigne` 4 (lignes de texte liées) ; bords : `marge_depliee`.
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
- **Bulles** (`Bulles.qml` + `contents/shaders/barre.frag`) : au repos, trois bulles serrées au centre de l'écran
  (loupe, musique, étagère | minuteur, date, heure | Bluetooth, Wi-Fi, pile). Largeur au plus près du contenu (~370 px,
  ~430 avec un minuteur), côtés égaux pour que l'heure reste au milieu. Elles se mélangent comme un liquide
  (minimum adouci) : col entre deux gouttes, puis une seule forme. Avancées : `ouvertures` (îlot déplié), `unions` (activité,
  notification : une goutte de `largeur_ilot`) et `etendues` (barre étendue). Seules les bulles sont
  cliquables, pas l'intervalle. En encoche (`ilot_colle`), la forme reste d'un seul tenant. Liseré `contour_alpha`.
  Shader compilé en `barre.frag.qsb` avec `qsb-qt6` (en-tête du fichier ; `qt6-qtshadertools` seulement pour
  recompiler). Mouvement : une
  `Goutte.qml` par bulle (ressort commun, réponses décalées 470 / 560 / 650 ms, amortissement 0,45). La largeur se
  pose au premier contact avec le bord de l'écran ; le rebond devient un ventre qui ondule sous la barre (12 px,
  la fenêtre gagne 16 px pendant ce temps). Rangement en ~300 ms, sans rebond. Notifications et activités :
  trois ressorts `Union` (0,5) ; panneaux : trois ressorts `Ouverture` (0,62) ; hauteur à 0,6, repli environ deux fois plus rapide.
  Survol (`Bousculade.qml`) : la bulle survolée s'étire (14 px, réglage `zoom_pilule` : 1,04 = 14 px) et pousse ses
  voisines de 7 px, chacune sur son ressort (340 / 420 / 540 ms, la plus lointaine en dernier) ; souris partie :
  retour en ~300 ms sans rebond. Clic : la bulle s'écrase (8 px × 4 px, au moins 90 ms) puis rebondit, icônes
  comprises. `elasticite_pilule` (0 à 1, 0,5 d'origine) règle tous ces rebonds. Le survol se décide sur la position au repos, pour ne pas clignoter.
  Matière « verre » : une zone floutée par bulle ; le col n'est pas flouté (KWin ne prend que des rectangles).
- Fond : UNE seule surface pour la pilule, la barre étendue et l'îlot déplié (dessinée par le shader
  `barre.frag`), dans la matière commune du thème (`matiere` de `entraille-variables`, comme le dock et
  Spotlight) : opaque (`Style.fond`, `fond_ilot`), transparent (`Style.fondVoile`, opacité `matiere_opacite`),
  verre (voile + flou de KWin, `Verre.qml`), verre dégradé (`fondVoile` en haut → `fondVoileBas` en bas) ou aquarelle (fond d'écran flouté sous le voile,
  `contents/code/fond-ecran.sh`, copié depuis `entraille-variables/qml/` : fond du bureau de l'écran de la pilule,
  relu à chaque barre longue et toutes les 30 s ; même flou et même saturation que `Matiere.qml`). La forme reste
  dessinée par `shaders/barre.frag` (pilule ↔ barre étendue, encoche), que `Matiere.qml` (rectangle arrondi) ne sait pas faire.
  L'îlot n'utilise pas `Matiere.qml` : sa forme (pilule ↔ barre, encoche) n'est pas un rectangle arrondi ;
  même rendu, même ombre (`barre.frag` et `ombre.frag` partagent le calcul).
- Transition pilule ↔ barre en deux temps : la forme s'étale comme un liquide, puis le contenu
  de la barre (menu global, zone de notification, date et heure) se dévoile avec un flou qui se résorbe
  (MultiEffect) ; au retour, le contenu se brouille et s'efface pendant que la forme se rétracte (en parallèle, ~150 ms). Le
  menu global n'est affiché qu'en barre longue ; fenêtre restaurée → bulles, aussitôt. Une inversion en route garde
  position et vitesse. Le rythme est propre à l'îlot : il ne suit plus la durée d'agrandissement des fenêtres.
  Barre unique : la fenêtre de l'îlot (largeur de l'écran × 36 px) dessine les bulles comme la barre étendue ; la zone de
  notification et le menu global y sont déplacés, rendus au panneau à la désinstallation. La barre du panneau
  ne dessine plus rien et reste toujours visible, sans réserver de place (voir « Fenêtres derrière les bulles ») : plus de changement de mode ni
  de glissement (cause des saccades et artefacts de l'ancien tiroir).

## Minuteur, quotas, étagère et ajouts (0.71)
- **Minuteur** : « timer 10 », « timer 90s », « timer 1h30 », « timer stop » dans le lanceur (`entraille-lanceur`), ou
  panneau du centre. Anneau et décompte à gauche de la date ; clic → panneau du centre (pause, +1 min, arrêt).
  État dans la clé `minuteur` (« fin;duree;reste » en ms) : survit à un redémarrage de Plasma. Fin : notification
  critique et son, une seule fois (pilule de l'écran courant). `Minuteur.qml`, `PageMinuteur.qml`.
- **Quotas Claude** (`quotas_claude`) : limites 5 h et 7 jours, lues dans `~/.cache/linuxaddon/claude-quotas.json`,
  écrit par la barre d'état de Claude Code (`statusline.sh`, dépôt `claude-config`). Aucune requête réseau. Lu au
  dépliage puis toutes les 30 s îlot ouvert ; masqué si le fichier n'existe pas ; orange à 70 %, rouge à 90 %.
- **Musique** : position, durée et déplacement dans le morceau (si le lecteur le permet).
- **Son** : volume de chaque application en cours, sous la liste des sorties ; clic sur l'icône = muet.
- **Codes reçus** (`codes_notif`) : bouton « Copier » quand une notification parle d'un code à usage unique.
- **Captures** : la notification de Spectacle montre la vignette, à glisser ailleurs, « Annoter » ou « Garder ».
- **Étagère** (`etagere_ilot`) : fichiers déposés sur la pilule (12 au plus, chemins seulement : rien n'est copié).
  Compteur à gauche dans la pilule ; clic → page, d'où on les glisse dans une application.
- **Accent du fond d'écran** (`accent_fond_ecran`, coupé) : teinte dominante du fond à la place du bleu.
- **Onde sonore** (`onde_sonore`, coupée) : barres au rythme du niveau de sortie (pas un spectre) pendant une lecture.

Tout minuteur, moniteur ou lecture de fichier s'arrête quand rien n'est affiché.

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
   ajoute l'îlot, panneau à 36 px, non flottant, « les fenêtres passent en dessous ».
   Installe et active le script KWin `entraille_ilot_haut` (`kwinrc [Plugins] entraille_ilot_hautEnabled=true`).
3. Installe et active le script KWin `entraille_ilot_osd` (`kwinrc [Plugins] entraille_ilot_osdEnabled=true`).
   Installe le script KWin `entraille_ilot_ecran` (`kwinrc [Plugins] entraille_ilot_ecranEnabled`, vrai hors
   `ilot_ecrans = principal`) et ajoute ou retire les barres des autres écrans (`ecrans.js`).
4. `PopupPosition=TopCenter` dans `plasmanotifyrc` (valeur d'origine dans `popupposition`).
   `ShowPopupTimeout=false` (valeur d'origine dans `showpopuptimeout`) : le compte à rebours des bulles de KDE,
   animé même invisible, faisait redessiner l'écran en continu pendant chaque notification.
5. Sauvegarde l'état d'origine une seule fois : `~/.local/state/linuxaddon/entraille-ilot/barre.json`.

`uninstall.sh` remet les widgets d'origine (et l'option date de l'horloge), la hauteur et le mode du panneau,
réaffiche l'icône du lanceur, retire l'îlot et le script KWin, remet la zone de notification à sa place d'origine (bulles de KDE de nouveau visibles),
remet la position d'origine des bulles de notification. Redémarrer Plasma après chaque opération.

## Dépendances
- **`entraille-variables`** (requis) : valeurs du thème (couleurs, rayons, tailles, durées) lues à l'installation
  par `../entraille-variables/theme.py` (`~/.config/entraille/theme.json`, sinon valeurs de référence).
- `entraille-lanceur` (facultatif) : s'il est dans la barre, il y reste, icône cachée. **Nécessite sa version avec
  le réglage `iconeCachee`.**
- `entraille-verre` (facultatif) : flou de KWin pour la matière « verre » (`Verre.qml`, chargé par un `Loader`)
  et souris limitée aux bulles (`Clics.qml`) ; sans lui, teinte translucide et clics pris sur toute la largeur.
- Une barre en haut de l'écran (`entraille-disposition`).
- Modules QML : `org.kde.plasma.plasma5support` (moteur `powermanagement`), `QtQuick.Shapes`, `org.kde.layershell`,
  `org.kde.plasma.private.volume`, `org.kde.plasma.private.brightnesscontrolplugin`, `org.kde.plasma.networkmanagement`,
  `org.kde.notificationmanager`, `org.kde.bluezqt`, `org.kde.plasma.private.batterymonitor`, `org.kde.taskmanager`,
  `org.kde.plasma.clock`.
- Applet `org.kde.plasma.systemtray` (fourni par Plasma).
- Pas de `sudo`.
