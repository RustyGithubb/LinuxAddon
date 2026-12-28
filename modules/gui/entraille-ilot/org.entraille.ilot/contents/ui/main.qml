// Entraille — îlot : pilule noire flottante en haut de l'écran (inspirée des îlots dynamiques). Remplace la barre du haut, dont le fond est rendu invisible.
// Étape 1 : îlot replié (heure à gauche, batterie à droite).
// Étape 3 : volume ou luminosité changés (touches) → la pilule s'élargit 1,6 s avec icône, jauge et
//           pourcentage ; les bulles de KDE sont masquées par le script KWin entraille_ilot_osd.
// Étape 4 : chargeur branché / débranché, batterie faible (20, 10, 5 %) → la pilule s'élargit avec un
//           message, le pourcentage et la pile.
// Étape 5 : notifications. La zone de notification de KDE (déplacée dans la fenêtre de l'îlot) reçoit les notifications ;
//           ses bulles sont masquées par le script KWin entraille_ilot_osd et l'îlot les affiche 5 s (clic = action par défaut).
// Étape 6 : icônes des applis en arrière-plan (zone de notification de KDE) dans
//           l'îlot déplié : clic = ouvrir, clic droit = menu, clic milieu = action secondaire.
// Hub de réglages (A1-A2) : bouton « Réglages » de l'îlot déplié → l'îlot prend la forme d'un centre de
//           contrôle (tuiles : connexions, Ne pas déranger, écrans, grands
//           curseurs luminosité / volume, réglages système) ; refermé avec l'îlot.
// Étape B5 : détection d'une fenêtre agrandie (TasksModel filtré : écran, bureau, activité).
// Barre longue : fenêtre agrandie → la pilule s'élargit en barre noire sur toute la largeur (macOS) ; une
//           seule barre (fenêtre de l'îlot) porte la pilule, la barre étendue, le menu global et la zone de notification.
//           A3 : sous-pages Wi-Fi, Bluetooth (clic droit / appui long sur leur rond), sortie audio (clic droit sur le curseur de volume).
// Étape 2 : au clic, la pilule grandit vers le bas (date, heure, batterie, réseau, volume, luminosité),
//           puis se replie quand la souris s'en va ; au survol, léger zoom.
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.layershell as LayerShell
import org.kde.plasma.private.volume as Volume
import org.kde.plasma.private.brightnesscontrolplugin as Luminosite
import org.kde.plasma.networkmanagement as Reseau
import org.kde.notificationmanager as NotificationManager
import org.kde.bluezqt as BluezQt
import org.kde.plasma.private.batterymonitor as Batterie
import org.kde.taskmanager as TaskManager
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.clock as Horloge
import org.kde.kquickcontrolsaddons as Outils

PlasmoidItem {
    id: root

    // --- Réglages -------------------------------------------------------------
    // Largeur UNIQUE de l'îlot : pilule, îlot déplié, notifications, page musique, hub et sous-pages ont
    // toujours la même largeur (les cases du hub s'y adaptent, voir « cote »). Réglée dans theme.json.
    readonly property real largeurIlot: @@largeur_ilot@@
    readonly property real largeurRepliee: largeurIlot
    readonly property real largeurDepliee: largeurIlot
    readonly property int dureeActivite: @@duree_activite@@    // ms d'affichage après le dernier changement
    readonly property int dureeBatterie: @@duree_batterie@@    // ms pour branché / débranché
    readonly property int dureeFaible: @@duree_faible@@      // ms pour batterie faible
    readonly property var seuilsFaible: [@@seuil_faible_1@@, @@seuil_faible_2@@, @@seuil_faible_3@@]
    readonly property real hauteurNotif: @@hauteur_notif@@
    readonly property int dureeNotif: @@duree_notif@@       // ms ; une notification critique reste 10 s
    readonly property real ecartHaut: @@ecart_haut@@          // espace entre le bord de l'écran et la pilule
    readonly property real hauteurPilule: @@hauteur_pilule@@
    readonly property real rayonDeplie: Style.rayonIlot       // coins de l'îlot déplié
    readonly property real margeInterieure: @@marge_pilule@@
    readonly property real margeDepliee: @@marge_depliee@@
    readonly property int dureeRessort: Style.ressort      // ms
    readonly property int delaiFermeture: @@delai_repli@@    // ms hors de l'îlot avant de replier
    readonly property color noir: Style.noir
    readonly property color texte: Style.texte
    readonly property color texteDoux: Style.texteDoux
    readonly property color vert: Style.vert
    readonly property color rouge: Style.rouge
    // ---------------------------------------------------------------------------

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    // Largeur de l'îlot replié : élargi pendant une activité.
    readonly property real largeurCible: largeurIlot

    // --- Activités (volume, luminosité) --------------------------------------------
    property string activite: ""          // "", "volume", "luminosite" ou "batterie"
    property real activiteValeur: 0       // 0 à 1
    property string activiteIcone: ""
    property string activiteTexte: ""     // message de l'activité batterie
    property color activiteCouleur: texte
    property bool pret: false             // ignore les valeurs lues au démarrage
    Timer {
        interval: 3000
        running: true
        onTriggered: root.pret = true
    }
    Timer {
        id: finActivite
        interval: root.dureeActivite
        onTriggered: root.activite = ""
    }
    function montrerActivite(type, valeur, icone) {
        // Pas pendant que l'îlot est déplié : on y règle déjà le volume et la luminosité.
        if (!pret || deplie || notifActive || silencieux) {
            return;
        }
        activite = type;
        activiteValeur = Math.max(0, Math.min(1, valeur));
        activiteIcone = icone;
        finActivite.interval = dureeActivite;
        finActivite.restart();
    }
    function montrerBatterie(message, couleur, duree) {
        if (!pret || deplie || notifActive || silencieux || !aBatterie) {
            return;
        }
        activite = "batterie";
        activiteTexte = message;
        activiteCouleur = couleur;
        finActivite.interval = duree;
        finActivite.restart();
    }
    onEnChargeChanged: montrerBatterie(enCharge ? "En charge" : "Sur batterie", enCharge ? vert : texte, dureeBatterie)
    // Batterie faible : une fois à chaque seuil franchi vers le bas, hors charge.
    property int dernierPourcentage: -1
    onPourcentageChanged: {
        const avant = dernierPourcentage;
        dernierPourcentage = pourcentage;
        if (enCharge || avant < 0) {
            return;
        }
        for (const seuil of seuilsFaible) {
            if (avant > seuil && pourcentage <= seuil) {
                montrerBatterie("Batterie faible", rouge, dureeFaible);
                return;
            }
        }
    }
    onVolumeChanged: montrerActivite("volume", muet ? 0 : volume, iconeVolume)
    onMuetChanged: montrerActivite("volume", muet ? 0 : volume, iconeVolume)
    // Message court dans la pilule (étagère) : texte centré.
    function montrerMessage(message, duree) {
        if (!pret || deplie || notifActive || silencieux) {
            return;
        }
        activite = "message";
        activiteTexte = message;
        finActivite.interval = duree;
        finActivite.restart();
    }

    // --- Minuteur et étagère : clés de configuration, écrites dans toutes les pilules (une par écran) ------------
    // Valeur encodée (encodeURIComponent, apostrophe comprise) : aucun nom de fichier ne peut sortir des guillemets.
    function ecrirePartout(cle, valeur) {
        const code = encodeURIComponent(valeur).replace(/'/g, "%27");
        commandes.connectSource("$(command -v qdbus-qt6 || command -v qdbus6 || echo qdbus) org.kde.plasmashell "
            + "/PlasmaShell org.kde.PlasmaShell.evaluateScript '" + "panels().forEach(function (p) { "
            + "p.widgets(\"org.entraille.ilot\").forEach(function (w) { w.currentConfigGroup = [\"General\"]; "
            + "w.writeConfig(\"" + cle + "\", decodeURIComponent(\"" + code + "\")); }); });" + "'");
    }
    readonly property alias minuteur: etatMinuteur
    Minuteur {
        id: etatMinuteur
        etat: Plasmoid.configuration.minuteur
        affiche: !root.rangee
        pret: root.pret
        // Une seule pilule écrit et annonce la fin : celle de l'écran courant.
        onEcrire: etat => {
            Plasmoid.configuration.minuteur = etat;
            root.ecrirePartout("minuteur", etat);
        }
        onTermine: (duree, fin) => {
            if (!root.ecranCourant) {
                return;
            }
            const retard = Date.now() - fin > 60000 ? " (à " + Qt.formatTime(new Date(fin), "HH:mm") + ")" : "";
            commandes.connectSource("notify-send -a Minuteur -i chronometer -u critical 'Minuteur terminé' '"
                + formater(duree) + retard + "'; pw-play /usr/share/sounds/ocean/stereo/alarm-clock-elapsed.oga "
                + "|| pw-play /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga");
        }
    }
    readonly property bool avecEtagere: @@etagere_ilot@@
    readonly property int etagereMax: 12
    readonly property var etagere: avecEtagere && Plasmoid.configuration.etagere !== ""
                                   ? Plasmoid.configuration.etagere.split("\n") : []
    function ecrireEtagere(l) {
        Plasmoid.configuration.etagere = l.join("\n");
        ecrirePartout("etagere", l.join("\n"));
    }
    function deposer(urls) {
        const neufs = Array.from(urls).map(String).filter(u => u !== "");
        const l = neufs.concat(etagere.filter(u => neufs.indexOf(u) < 0)).slice(0, etagereMax);
        ecrireEtagere(l);
        montrerMessage(l.length > 1 ? l.length + " fichiers sur l'étagère" : "1 fichier sur l'étagère", dureeActivite);
    }
    function ouvrirFichier(url) {
        Qt.openUrlExternally(url);
        replier();
    }
    function ouvrirPage(nom) {
        page = nom;
        bulle = nom === "" ? 1 : nom === "musique" ? 0 : 2;
        deplier();
    }
    // Bulle dépliée en panneau (gardée pendant le repli, pour que la bonne bulle se range).
    property int bulle: 1
    // Bulle cliquée seule dépliée, les deux autres à côté. Encoche et barre étendue : un seul îlot, au centre.
    readonly property bool separe: deplie && !barreLongue && !Style.ilotColle
    readonly property int voisine: separe && survolFenetre.bulle !== bulle ? survolFenetre.bulle : -1    // bulle survolée à côté du panneau
    onVoisineChanged: {
        if (voisine >= 0) {
            fermeture.stop();
        } else if (deplie && !survolFenetre.surIlot) {
            fermeture.restart();
        }
    }
    // Contenu au repos d'une bulle (icônes, heure) affiché ?
    function reposVisible(i) {
        return !notifActive && (deplie ? separe && bulle !== i : activite === "");
    }
    // Panneau d'une bulle (0 gauche, 1 centre, 2 droite).
    function ouvrirBulle(i) {
        ouvrirPage(i === 0 ? "musique" : i === 2 ? "controle" : "");
    }

    readonly property real hauteurDepliee: contenu.implicitHeight + 2 * margeDepliee
    // Page de l'îlot déplié : un panneau par bulle ("musique" à gauche, "" au centre, "controle" à droite), puis
    // "reglages" (hub, depuis le panneau de droite) et ses sous-pages.
    property string page: ""
    // Case de la grille du hub (5 colonnes) : déduite de la largeur de l'îlot.
    readonly property real cote: (largeurIlot - 4 * ecart - 2 * margeDepliee) / 5
    // Tailles des boutons et icônes de l'îlot déplié, proportionnelles à la case du hub (cote, ~70 px) : elles
    // suivent la largeur de l'îlot (largeurIlot), donc tout écran, sans valeur en dur.
    // Tuile connexions (2 × 2 cases) : 4 ronds qui la remplissent, marge et écart égaux (cote × 0,18).
    readonly property int ecartRonds: Math.round(cote * 0.18)
    readonly property int rondConnexions: Math.floor((2 * cote + ecart - 3 * ecartRonds) / 2)
    readonly property int rondTexte: Math.round(cote * 0.42)       // rond des tuiles à texte (Ne pas déranger, sortie)
    readonly property int iconeTuile: Math.round(cote * 0.36)      // icônes seules d'une tuile (écrans, réglages)
    readonly property int iconeLigne: Math.round(largeurIlot * 0.052) // volume et luminosité de la page principale
    readonly property real ecart: @@ecart_hub@@
    readonly property real largeurHub: largeurIlot
    readonly property real hauteurHub: hub.implicitHeight + 2 * margeDepliee
    // Sous-pages du hub : "wifi", "bluetooth", "audio".
    readonly property bool sousPage: page === "wifi" || page === "bluetooth" || page === "audio"
    // Page qui a ouvert la sous-page : le retour y ramène.
    property string origine: "reglages"
    function ouvrirSousPage(nom) {
        origine = page;
        page = nom;
    }
    readonly property real hauteurSousPage: sousPageContenu.implicitHeight + 2 * margeDepliee
    readonly property real largeurOuverte: largeurIlot
    readonly property real hauteurOuverte: page === "reglages" ? hauteurHub : sousPage ? hauteurSousPage
                                         : page === "musique" ? panneauGauche.implicitHeight + 2 * margeDepliee
                                         : page === "controle" ? panneauDroit.implicitHeight + 2 * margeDepliee : hauteurDepliee
    // Panneau de gauche : lecture en cours de n'importe quel lecteur MPRIS (Spotify, Firefox, VLC…).
    readonly property bool avecPosition: positionMusique.duree > 0
    Mpris.Mpris2Model {
        id: mpris
    }
    readonly property var lecteur: mpris.currentPlayer
    readonly property bool musiqueEnCours: lecteur !== null && lecteur !== undefined
                                          && lecteur.playbackStatus === Mpris.PlaybackStatus.Playing
    // Survol d'une bulle : elle s'étire et pousse les autres (aucune ouverture, l'îlot se déplie au clic).
    property int bulleSurvolee: -1
    property int bulleAppuyee: -1       // sous le bouton de la souris : elle s'écrase, puis rebondit
    Bousculade {
        id: bousculade
        survol: root.separe ? root.voisine
            : root.barreLongue || root.deplie || root.notifActive || root.activite !== "" ? -1 : root.bulleSurvolee
        ancre: root.separe ? root.bulle : -1
        etirement: 350 * (@@zoom_pilule@@ - 1)      // 1,04 = 14 px
        appui: root.bulleAppuyee
    }
    readonly property real hauteurLigne: 48
    // Niveau de la page affichée, pour le glissement latéral façon iOS (vers la gauche en entrant).
    readonly property int niveau: sousPage ? 2 : page === "reglages" ? 1 : 0
    readonly property real glissement: @@glissement_pages@@
    readonly property int lignesMax: @@lignes_max@@           // au-delà, la liste défile
    onPageChanged: {
        if (page !== "wifi") {
            attenteMotDePasse.stop();
        }
        if (page === "wifi") {
            gestionReseau.requestScan();
        }
    }
    property bool deplie: false

    // --- Fenêtre agrandie (étape B5) ------------------------------------------------------------
    // Fenêtres agrandies au maximum (ou en plein écran), non réduites, sur l'écran de l'îlot, le bureau
    // virtuel et l'activité en cours : déclenchent la barre longue.
    TaskManager.VirtualDesktopInfo {
        id: bureaux
    }
    TaskManager.ActivityInfo {
        id: activites
    }
    TaskManager.TasksModel {
        id: fenetresAgrandies
        groupMode: TaskManager.TasksModel.GroupDisabled
        virtualDesktop: bureaux.currentDesktop
        activity: activites.currentActivity
        screenGeometry: Plasmoid.containment.screenGeometry
        filterByVirtualDesktop: true
        filterByActivity: true
        filterByScreen: true
        filterMinimized: true
        filterHidden: true
        filterNotMaximized: true
    }
    readonly property bool fenetreAgrandie: fenetresAgrandies.count > 0

    // --- Plein écran : pilule rangée (réglage ranger_plein_ecran) ---------------------------------------
    // Fenêtre en plein écran (vidéo, jeu…), non réduite, sur l'écran de l'îlot, le bureau et l'activité en
    // cours : la pilule se replie (déplié, notification, activité), remonte hors de l'écran en s'effaçant, puis
    // sa fenêtre est masquée (couche Overlay : elle passerait sinon devant la vidéo). Aucune notification ni
    // activité tant que le plein écran dure ; retour à la sortie du plein écran.
    TaskManager.TasksModel {
        id: fenetresEcran
        groupMode: TaskManager.TasksModel.GroupDisabled
        virtualDesktop: bureaux.currentDesktop
        activity: activites.currentActivity
        screenGeometry: Plasmoid.containment.screenGeometry
        filterByVirtualDesktop: true
        filterByActivity: true
        filterByScreen: true
        filterMinimized: true
        filterHidden: true
    }
    Instantiator {
        id: pleinsEcrans
        active: @@ranger_plein_ecran@@
        model: fenetresEcran
        delegate: QtObject {
            readonly property bool plein: model.IsFullScreen === true
            onPleinChanged: root.majPleinEcran()
        }
        onObjectAdded: root.majPleinEcran()
        onObjectRemoved: Qt.callLater(root.majPleinEcran)
    }
    property bool pleinEcran: false

    // --- Plusieurs écrans (réglage ilot_ecrans) ------------------------------------------------------
    // « principal » : une seule pilule. « tous » : une pilule par écran, notifications et activités sur
    // l'écran du curseur seulement. « curseur » : seule la pilule de l'écran du curseur est affichée (les autres
    // se rangent comme en plein écran). Écran du curseur : clé ecranActif, écrite par le script KWin
    // entraille_ilot_ecran ; vide (script absent) → écran 0 de Plasma.
    readonly property string modeEcrans: "@@ilot_ecrans@@"
    readonly property string ecranActif: Plasmoid.configuration.ecranActif
    readonly property bool ecranCourant: modeEcrans === "principal"
                                         || (ecranActif === "" ? Plasmoid.containment.screen <= 0 : ecranActif === root.Screen.name)
    // Ni notification ni activité ; rangée : pilule masquée.
    readonly property bool silencieux: pleinEcran || !ecranCourant
    readonly property bool rangee: pleinEcran || (modeEcrans === "curseur" && !ecranCourant)
    function majPleinEcran() {
        let plein = false;
        for (let i = 0; i < pleinsEcrans.count; i++) {
            const o = pleinsEcrans.objectAt(i);
            if (o && o.plein) {
                plein = true;
                break;
            }
        }
        pleinEcran = plein;
    }
    // 0 = pilule à sa place, 1 = rangée (remontée de sa hauteur et effacée).
    readonly property real rangement: ressortRangement.valeur
    Ressort {
        id: ressortRangement
        reponse: 0.81 * root.dureeRessort
        amortissement: 1
        seuil: 0.001
    }
    onSilencieuxChanged: {
        if (silencieux) {
            finNotif.stop();
            notifActive = false;
            notifEnAttente = null;
            activite = "";
            if (deplie) {
                replier();
            }
        }
    }
    onRangeeChanged: {
        if (rangee) {
            if (deplie) {
                replier();
            }
            ressortRangement.cible = 1;
        } else {
            montrerIlot();
            ressortRangement.cible = 0;
        }
    }
    onRangementChanged: {
        if (rangement >= 1 && rangee) {
            fenetre.visible = false;
        }
    }

    // --- Barre longue ------------------------------------------------------------------------
    // Fenêtre agrandie : la pilule s'élargit en barre noire sur toute la largeur de l'écran, collée en haut,
    // comme la barre de menus de macOS (menu global à gauche, heure au centre, zone de notification et date à
    // droite). Le panneau ne dessine rien et réserve seulement le haut de l'écran (toujours visible).
    property bool barreLongue: false
    // Forme : une goutte par bulle (Goutte.qml), ressorts décalés ; une inversion en route garde position et vitesse.
    // contenuBarre : 0 = contenu de la barre (menu global, zone de notification, date et heure) flou et
    // invisible, 1 = net. Aller : la forme s'étend, PUIS le contenu se dévoile ; retour : le contenu se
    // brouille et s'efface PENDANT que la forme se rétracte. contenuMonte : contenu actif (cliquable), seulement
    // barre pleine.
    readonly property real progresBarre: fondBarre.progres
    property real contenuBarre: 0
    property bool contenuMonte: false
    Goutte {
        id: goutteGauche
        ouverte: root.barreLongue
        ouverture: 560
        rangement: 250
    }
    Goutte {
        id: goutteCentre
        ouverte: root.barreLongue
        ouverture: 470
        rangement: 280
    }
    Goutte {
        id: goutteDroite
        ouverte: root.barreLongue
        ouverture: 650
        rangement: 230
    }
    readonly property bool barrePosee: goutteGauche.posee && goutteCentre.posee && goutteDroite.posee
    readonly property bool gouttesEnMouvement: goutteGauche.running || goutteCentre.running || goutteDroite.running
    onBarrePoseeChanged: {
        if (barrePosee) {
            contenuMonte = true;
            devoilement.start();
        }
    }
    SequentialAnimation {
        id: devoilement
        NumberAnimation {
            target: root
            property: "contenuBarre"
            to: 1
            duration: Style.fondu
            easing.type: Easing.OutCubic
        }
        ScriptAction {
            script: root.flouActif = false
        }
    }
    SequentialAnimation {
        id: effacement
        NumberAnimation {
            target: root
            property: "contenuBarre"
            to: 0
            duration: Style.rapide
            easing.type: Easing.OutCubic
        }
        ScriptAction {
            script: root.flouActif = false
        }
    }
    function animerBarre() {
        devoilement.stop();
        effacement.stop();
        flouActif = true;
        if (barreLongue) {
            lireFondEcran();
        } else {
            contenuMonte = false;
            effacement.start();
        }
    }
    // Flou du contenu de la barre (aussi posé sur les applets voisines : zone de notification, menu global).
    Component {
        id: effetFlou
        MultiEffect {
            blurEnabled: true
            blurMax: 32
            blur: 1 - root.contenuBarre
            autoPaddingEnabled: true
        }
    }
    function brouiller(item) {
        item.layer.effect = effetFlou;
        item.layer.enabled = Qt.binding(() => root.flouActif);
        item.opacity = Qt.binding(() => root.contenuBarre);
        // Monté en permanence (aucune remise en page au dévoilement) ; inerte tant que la barre n'est pas pleine.
        item.enabled = Qt.binding(() => root.contenuMonte);
    }
    // Calques du flou créés au déclenchement (avant le dévoilement), supprimés une fois le contenu
    // net ou effacé : leur création au premier image du dévoilement causait un à-coup.
    property bool flouActif: false
    property var conteneurMenu: null
    // Image du fond d'écran (contents/code/fond-ecran.sh), relue au démarrage et à chaque barre longue.
    property string fondEcran: ""
    P5Support.DataSource {
        id: lecteurFond
        engine: "executable"
        onNewData: (source, data) => {
            const chemin = String(data["stdout"] || "").trim();
            if (chemin !== "") {
                root.fondEcran = chemin;
            }
            disconnectSource(source);
        }
    }
    function lireFondEcran() {
        if (!Style.fondAquarelle && !@@accent_fond_ecran@@) {
            return;
        }
        // Fond du bureau de l'écran de la pilule (comme Matiere.qml du dock et du lanceur).
        const ecran = Plasmoid.containment.screen;
        lecteurFond.connectSource("bash '" + String(Qt.resolvedUrl("../code/fond-ecran.sh")).replace("file://", "") + "'"
            + (ecran >= 0 ? " " + ecran : ""));
    }
    // Fond d'écran changé sans redémarrer Plasma : relu toutes les 30 s en aquarelle (même rythme que Matiere.qml).
    Timer {
        interval: 30000
        repeat: true
        running: Style.fondAquarelle
        onTriggered: root.lireFondEcran()
    }
    // Accent tiré du fond d'écran (réglage accent_fond_ecran, coupé par défaut) : teinte dominante, ramenée à une
    // clarté où l'icône blanche reste lisible. Fond presque gris : couleur du thème. Lu au démarrage et à chaque
    // barre étendue.
    Loader {
        active: @@accent_fond_ecran@@ && root.fondEcran !== ""
        sourceComponent: Kirigami.ImageColors {
            source: root.fondEcran
            onPaletteChanged: {
                const c = highlight;
                Style.accentFond = c.hslSaturation < 0.15 ? "transparent"
                    : Qt.hsla(c.hslHue, Math.max(0.5, c.hslSaturation), Math.max(0.42, Math.min(0.56, c.hslLightness)), 1);
            }
        }
    }
    onConteneurMenuChanged: {
        if (conteneurMenu && conteneurMenu.applet) {
            appletMenu = conteneurMenu.applet;
            deplacer(appletMenu, porteMenu);
            brouiller(porteMenu);
        }
    }
    // Fenêtre agrandie ou restaurée : la barre s'étend ou redevient pilule aussitôt, en même temps que
    // l'étirement de la fenêtre.
    Timer {
        id: tiroir
        interval: 200
        onTriggered: root.barreLongue = root.fenetreAgrandie && @@barre_etendue@@
    }
    onFenetreAgrandieChanged: {
        if (fenetreAgrandie) {
            tiroir.stop();
            barreLongue = @@barre_etendue@@;   // réglage : la pilule s'étale en barre
        } else {
            tiroir.stop();
            barreLongue = false;
        }
    }
    // Barre longue : icônes de la zone de notification réaffichées à droite (comme la barre MacTahoe), leurs
    // fenêtres rattachées à la zone elle-même ; pilule seule : zone cachée de nouveau.
    property var conteneurTray: null
    // Zone de notification et menu global : leurs éléments de Plasma sont déplacés de la barre du panneau dans
    // la fenêtre de l'îlot (porteTray / porteMenu), une seule barre. Rendus au panneau à la destruction.
    property var appletMenu: null
    function deplacer(applet, porte) {
        applet.parent = porte;
        applet.x = 0;
        applet.y = 0;
        applet.width = Qt.binding(() => porte.width);
        applet.height = Qt.binding(() => porte.height);
    }
    onConteneurTrayChanged: {
        if (conteneurTray && zoneNotifItem) {
            deplacer(zoneNotifItem, porteTray);
            brouiller(porteTray);
        }
        appliquerBarre();
    }
    // Rien à faire au dévoilement du contenu (tout est déjà en place) : appliquerBarre() tourne au
    // déclenchement.
    onBarreLongueChanged: {
        appliquerBarre();
        animerBarre();
    }
    function appliquerBarre() {
        if (!conteneurTray) {
            return;
        }
        // Barre étendue : les fenêtres des widgets de la zone de notification s'ouvrent sous leurs icônes.
        const f = fenetreWidgets();
        if (f && barreLongue && zoneNotifItem) {
            f.visualParent = zoneNotifItem;
        }
    }
    // Barre laissée en masquage automatique par l'ancien tiroir : remise toujours visible au démarrage.
    Component.onCompleted: {
        Qt.callLater(montrerIlot);
        lireFondEcran();
        tiroir.restart();
        const script = "panels().forEach(function (p) { if (p.widgets(\"org.entraille.ilot\").length && p.hiding != \"none\") p.hiding = \"none\"; });";
        commandes.connectSource("$(command -v qdbus-qt6 || command -v qdbus6 || echo qdbus) org.kde.plasmashell "
                                + "/PlasmaShell org.kde.PlasmaShell.evaluateScript '" + script + "'");
    }

    // --- Heure, batterie ----------------------------------------------------------
    // Horloge de Plasma : un réveil par minute, recalée au changement d'heure et à la sortie de veille.
    readonly property date maintenant: horloge.dateTime
    Horloge.Clock {
        id: horloge
    }

    readonly property string dateCourte: {
        const d = maintenant.toLocaleDateString(Qt.locale(), "@@format_date_pilule@@");
        return d.charAt(0).toUpperCase() + d.slice(1);
    }

    P5Support.DataSource {
        id: energie
        engine: "powermanagement"
        connectedSources: ["Battery", "AC Adapter"]
    }
    readonly property bool aBatterie: energie.data["Battery"] ? energie.data["Battery"]["Has Battery"] === true : false
    readonly property int pourcentage: energie.data["Battery"] ? (energie.data["Battery"]["Percent"] || 0) : 0
    readonly property bool enCharge: energie.data["AC Adapter"] ? energie.data["AC Adapter"]["Plugged in"] === true : false

    // --- Applis en arrière-plan (zone de notification de KDE cachée) ----------------
    property var zoneNotif: null          // l'applet org.kde.plasma.systemtray, trouvé dans le panneau
    property Item pilule: null            // contenu de la pilule (fenêtre de l'îlot) : ancre des menus
    property int applisVisibles: 0
    // Widgets de KDE de la zone de notification (presse-papiers, périphériques, météo…) : ceux déjà couverts
    // par l'îlot et le hub sont écartés.
    property var zoneNotifItem: null      // élément QML de la zone de notification (sa fenêtre surgissante)
    readonly property var widgetsCouverts: ["org.kde.plasma.notifications", "org.kde.plasma.battery",
        "org.kde.plasma.brightness", "org.kde.plasma.networkmanagement", "org.kde.plasma.volume",
        "org.kde.plasma.bluetooth", "org.kde.kscreen"]
    function widgetUtile(m) {
        return m.itemType === "Plasmoid" && m.hasApplet === true && m.applet
            && widgetsCouverts.indexOf(m.itemId) < 0;
    }
    // Fenêtre surgissante de la zone de notification (« popupWindow »), rattachée à la pilule : les widgets
    // s'ouvrent sous l'îlot et non à la place de la zone cachée.
    function fenetreWidgets() {
        const chercher = (o, prof) => {
            if (!o || prof > 3) {
                return null;
            }
            if (o.objectName === "popupWindow" && o.visualParent !== undefined) {
                return o;
            }
            for (const e of (o.data ? Array.from(o.data) : [])) {
                const r = chercher(e, prof + 1);
                if (r) {
                    return r;
                }
            }
            return null;
        };
        return chercher(zoneNotifItem, 0);
    }
    function ouvrirWidget(applet) {
        const f = fenetreWidgets();
        if (f && pilule) {
            f.visualParent = pilule;
        }
        applet.expanded = true;
        replier();
    }
    function actionAppli(bouton, m) {
        const t = zoneNotif;
        if (!t || !pilule) {
            return;
        }
        if (m.itemType === "Plasmoid") {
            if (m.applet) {
                ouvrirWidget(m.applet);
            }
            return;
        }
        // Menus et fenêtres s'ouvrent sous la pilule : l'îlot déplié se replie aussitôt.
        const pos = t.popupPosition(pilule, pilule.width / 2, pilule.height);
        const source = m.DataEngineSource;
        if (bouton === Qt.RightButton || (bouton === Qt.LeftButton && m.ItemIsMenu)) {
            t.openContextMenu(source, pos, pilule);
        } else if (bouton === Qt.LeftButton) {
            t.activate(source, pos, pilule);
        } else if (bouton === Qt.MiddleButton) {
            t.secondaryActivate(source, pos);
        }
        replier();
    }

    // --- Notifications -------------------------------------------------------------
    property bool notifActive: false
    property string notifApp: ""
    property string notifTitre: ""
    property string notifTexte: ""
    property string notifIcone: ""
    property string notifImage: ""        // capture d'écran : vignette à glisser, à annoter ou à garder
    property string notifCode: ""         // code de connexion repéré dans le texte
    property bool notifCopie: false
    property bool vignetteGlissee: false  // un fichier est glissé depuis l'îlot : il reste ouvert
    // Code à usage unique : 4 à 8 chiffres, seulement si le texte parle d'un code. Jamais écrit ailleurs que
    // dans le presse-papiers, et seulement au clic.
    function chercherCode(t) {
        if (!@@codes_notif@@ || !/\b(codes?|otp|2fa|v[ée]rification|authentification|usage unique|passcode)\b/i.test(t) || /code (postal|promo|barre|source)/i.test(t)) {
            return "";
        }
        const l = (t.match(/(?:^|G-|[^\d.,:\/-])(\d{3}[ -]\d{3}|\d{4,8})(?![\d:\/%€]|[.,]\d)/g) || [])
            .map(x => x.replace(/\D/g, ""));
        return l.find(x => x.length >= 6) || l.find(x => !/^(19|20)\d\d$/.test(x)) || "";
    }
    Outils.Clipboard {
        id: pressePapiers
    }
    property var notifIndex: null         // index persistant, pour l'action par défaut
    NotificationManager.Notifications {
        id: notifications
        showExpired: true
        showDismissed: false
        showJobs: false
        groupMode: NotificationManager.Notifications.GroupDisabled
        sortMode: NotificationManager.Notifications.SortByDate
        sortOrder: Qt.DescendingOrder
        // Tri du plus récent au plus ancien : la ligne « premier » est la plus récente d'un lot.
        onRowsInserted: (parent, premier, dernier) => root.montrerNotification(index(premier, 0))
    }
    NotificationManager.Settings {
        id: reglagesNotif
        live: true
    }
    // « Ne pas déranger » (réglage, appli qui le demande, ou inhibition du serveur).
    function silence() {
        return NotificationManager.Server.inhibited || reglagesNotif.notificationsInhibitedByApplication
            || (reglagesNotif.notificationsInhibitedUntil && reglagesNotif.notificationsInhibitedUntil > new Date());
    }
    property var notifEnAttente: null     // arrivée pendant que l'îlot est déplié : affichée au repli
    function lire(i, role) {
        return notifications.data(i, role);
    }
    function sansBalises(t) {
        return String(t || "").replace(/<br\s*\/?>/g, " ").replace(/<[^>]*>/g, "").replace(/&amp;/g, "&")
                              .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").trim();
    }
    function montrerNotification(i) {
        // Au démarrage, les lignes reçues sont l'historique : pas d'affichage. Plein écran : pilule rangée.
        if (!pret || silencieux) {
            return;
        }
        const N = NotificationManager.Notifications;
        if (lire(i, N.TypeRole) !== N.NotificationType) {
            return;
        }
        const urgence = lire(i, N.UrgencyRole);
        if (silence() && !(urgence === N.CriticalUrgency && reglagesNotif.criticalPopupsInDoNotDisturbMode)) {
            return;
        }
        if (urgence === N.LowUrgency && !reglagesNotif.lowPriorityPopups) {
            return;
        }
        if (deplie) {
            notifEnAttente = notifications.makePersistentModelIndex(i);
            return;
        }
        notifApp = sansBalises(lire(i, N.ApplicationNameRole));
        notifTitre = sansBalises(lire(i, N.SummaryRole));
        notifTexte = sansBalises(lire(i, N.BodyRole));
        notifIcone = lire(i, N.ApplicationIconNameRole) || lire(i, N.IconNameRole) || "preferences-desktop-notification";
        notifIndex = notifications.makePersistentModelIndex(i);
        const liens = Array.from(lire(i, N.UrlsRole) || []).map(String);
        notifImage = liens.length === 1 && /^file:.*\.(png|jpe?g|webp|avif)$/i.test(liens[0]) ? liens[0] : "";
        notifCode = chercherCode(notifTitre + " " + notifTexte);
        notifCopie = false;
        activite = "";
        notifActive = true;
        finNotif.interval = lire(i, N.UrgencyRole) === N.CriticalUrgency ? 2 * dureeNotif : dureeNotif;
        finNotif.restart();
        fermeture.stop();
        masquage.stop();
        if (!fenetre.visible) {
            const e = ecranDuPanneau();
            if (e) {
                fenetre.screen = e;
            }
            fenetre.visible = true;
        }
    }
    function ouvrirNotification() {
        if (notifIndex && notifIndex.valid && lire(notifIndex, NotificationManager.Notifications.HasDefaultActionRole)) {
            notifications.invokeDefaultAction(notifIndex);
        }
        cacherNotification();
    }
    function cacherNotification() {
        finNotif.stop();
        notifActive = false;
        masquage.restart();
    }
    Timer {
        id: finNotif
        onTriggered: {
            if (survolFenetre.surIlot || root.vignetteGlissee) {
                restart();          // pas de disparition sous la souris
            } else {
                root.cacherNotification();
            }
        }
    }

    // --- Volume, luminosité, réseau ---------------------------------------------
    readonly property var sortie: Volume.PreferredDevice.sink
    readonly property real volume: sortie ? sortie.volume / Volume.PulseAudio.NormalVolume : 0
    readonly property bool muet: sortie ? sortie.muted : true
    function reglerVolume(v) {
        if (!sortie) {
            return;
        }
        sortie.volume = Math.round(v * Volume.PulseAudio.NormalVolume);
        if (v > 0 && sortie.muted) {
            sortie.muted = false;
        }
    }
    readonly property string iconeVolume: muet || volume <= 0 ? "audio-volume-muted-symbolic"
                                        : volume < 0.34 ? "audio-volume-low-symbolic"
                                        : volume < 0.67 ? "audio-volume-medium-symbolic" : "audio-volume-high-symbolic"

    Luminosite.ScreenBrightnessControl {
        id: luminosite
        isSilent: true       // pas de bulle KDE quand on règle depuis l'îlot
    }

    // Suit la luminosité de chaque écran pour l'activité.
    Instantiator {
        model: luminosite.displays
        delegate: QtObject {
            required property int index
            required property string displayName
            required property int brightness
            required property int maxBrightness
            // Premier écran : piloté par le grand curseur du hub.
            function retenir() {
                if (index === 0) {
                    root.ecranNom = displayName;
                    root.ecranValeur = maxBrightness > 0 ? brightness / maxBrightness : 0;
                    root.ecranMax = maxBrightness;
                }
            }
            Component.onCompleted: retenir()
            onMaxBrightnessChanged: retenir()
            onBrightnessChanged: {
                retenir();
                root.montrerActivite("luminosite", maxBrightness > 0 ? brightness / maxBrightness : 0,
                                     "display-brightness-symbolic");
            }
        }
    }

    // --- État des réglages du hub -------------------------------------------------
    property string ecranNom: ""          // premier écran à luminosité réglable
    property real ecranValeur: 0
    property int ecranMax: 0
    Reseau.EnabledConnections {
        id: connexions
    }
    Reseau.Handler {
        id: gestionReseau
    }
    // Listes des sous-pages : réseaux, appareils Bluetooth appairés, sorties audio.
    Reseau.AppletProxyModel {
        id: reseaux
        sourceModel: Reseau.NetworkModel {}
    }
    BluezQt.DevicesModel {
        id: appareils
    }
    Volume.SinkModel {
        id: sorties
    }
    function choisirReseau(m) {
        if (m.ConnectionState === Reseau.Enums.Activated) {
            gestionReseau.deactivateConnection(m.ConnectionPath, m.DevicePath);
        } else if (m.Uuid) {
            gestionReseau.activateConnection(m.ConnectionPath, m.DevicePath, m.SpecificPath);
        } else {
            // Réseau inconnu : NetworkManager demande le mot de passe dans sa propre fenêtre.
            attenteMotDePasse.restart();
            gestionReseau.addAndActivateConnection(m.DevicePath, m.SpecificPath, "");
        }
    }
    readonly property bool wifiActif: connexions.wirelessEnabled
    readonly property bool avionActif: Reseau.Configuration.airplaneModeEnabled
    readonly property bool bluetoothActif: BluezQt.Manager.bluetoothOperational
    readonly property bool silenceActif: silence()
    Batterie.PowerProfilesControl {
        id: profils
    }
    readonly property bool economieActive: profils.activeProfile === "power-saver"
    function basculerWifi() {
        gestionReseau.enableWireless(!wifiActif);
    }
    function basculerAvion() {
        const v = !avionActif;
        Reseau.Configuration.airplaneModeEnabled = v;
        gestionReseau.enableAirplaneMode(v);
    }
    function basculerBluetooth() {
        const v = !bluetoothActif;
        BluezQt.Manager.bluetoothBlocked = !v;
        for (const a of BluezQt.Manager.adapters) {
            a.powered = v;
        }
    }
    function basculerSilence() {
        // Ne pas déranger « jusqu'à nouvel ordre » : date lointaine, comme l'applet de KDE.
        reglagesNotif.notificationsInhibitedUntil = silenceActif ? undefined : new Date(2100, 0, 1);
        reglagesNotif.save();
    }
    function basculerEconomie() {
        profils.setProfile(economieActive ? "balanced" : "power-saver");
    }
    // Commandes externes (écrans, réglages système).
    P5Support.DataSource {
        id: commandes
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }
    function executer(commande) {
        commandes.connectSource(commande);
        replier();
    }

    Reseau.NetworkStatus {
        id: etatReseau
    }
    Reseau.ConnectionIcon {
        id: iconeReseau
    }
    // Première ligne lisible du texte de NetworkManager (sans balises).
    readonly property string nomReseau: {
        const t = String(etatReseau.activeConnections || "").replace(/<br\s*\/?>/g, "\n").replace(/<[^>]*>/g, "");
        const l = t.split("\n").filter(x => x.trim() !== "");
        return l.length > 0 ? l[0].trim() : "Non connecté";
    }

    // --- Déplier / replier -------------------------------------------------------
    function ecranDuPanneau() {
        const nom = root.Screen.name;
        for (const e of Qt.application.screens) {
            if (e.name === nom) {
                return e;
            }
        }
        return null;
    }
    // Fenêtre de l'îlot toujours affichée hors barre étendue : elle dessine la pilule elle-même, avec la place
    // de grandir (et l'ombre) sous la barre du haut.
    function montrerIlot() {
        if (fenetre.visible || rangee) {
            return;
        }
        const e = ecranDuPanneau();
        if (e) {
            fenetre.screen = e;
        }
        fenetre.visible = true;
    }
    function deplier() {
        if (rangee) {
            return;
        }
        if (notifActive) {
            finNotif.stop();
            notifActive = false;
        }
        fermeture.stop();
        masquage.stop();
        if (!fenetre.visible) {
            const e = ecranDuPanneau();
            if (e) {
                fenetre.screen = e;
            }
            fenetre.visible = true;
        }
        Qt.callLater(() => root.deplie = true);   // l'animation part de la pilule
        fermeture.restart();                      // refermé si la souris n'entre jamais
    }
    function retour() {
        if (sousPage) {
            page = origine;
        } else if (page === "reglages") {
            page = "controle";
        } else {
            replier();
        }
    }
    function replier() {
        page = "";
        root.deplie = false;
        masquage.restart();
    }
    // Hub et sous-pages : sortie de souris tolérée plus longtemps (on vise souvent un peu large).
    readonly property int delaiFermetureHub: @@delai_fermeture_hub@@
    Timer {
        id: attenteMotDePasse
        interval: 60000             // la fenêtre de mot de passe de KDE ne referme pas l'îlot pendant 1 min
    }
    Timer {
        id: fermeture
        interval: root.niveau > 0 ? root.delaiFermetureHub : root.delaiFermeture
        onTriggered: {
            if (survolFenetre.surIlot || root.voisine >= 0) {
                return;                 // la sortie de la souris relancera le minuteur
            }
            if (root.curseurAppuye || root.vignetteGlissee || attenteMotDePasse.running) {
                restart();              // glissé en cours, ou mot de passe Wi-Fi demandé par KDE : on réessaie
                return;
            }
            root.replier();
        }
    }
    Timer {
        id: masquage
        interval: root.dureeRessort
        onTriggered: {
            if (root.deplie || root.notifActive) {
                return;
            }
            // Notification arrivée pendant le déplié : affichée maintenant.
            const attente = root.notifEnAttente;
            root.notifEnAttente = null;
            if (attente && attente.valid) {
                root.montrerNotification(attente);
            }
        }
    }
    // Barre étendue : la place réservée par le panneau (36 px).
    readonly property real hauteurBarre: root.Window.window ? root.Window.window.height : 36
    // Bulles au repos : elles dépassent sous la place réservée, les fenêtres passent derrière.
    readonly property real hauteurRepos: Math.max(hauteurBarre, ecartHaut + hauteurPilule + 3)
    // Haut du contenu : suit les bulles, puis se centre dans la barre étendue, moins haute.
    readonly property real hautContenu: ecartHaut + ((hauteurBarre - hauteurPilule) / 2 - ecartHaut) * Math.max(0, Math.min(1, progresBarre))
    readonly property real largeurBarre: root.Window.window ? root.Window.window.width : 2048
    property bool curseurAppuye: false     // un curseur (volume, luminosité) est en cours de glissé

    // Contenu des bulles de côté : à gauche loupe, note, étagère ; à droite Bluetooth, Wi-Fi, pile. L'heure (bulle du
    // centre) est horlogeCommune. Éléments répartis dans leur bulle, qui suit le plus large des deux côtés.
    component Replie: Item {
        readonly property real largeurCote: Math.ceil(Math.max(rangeeGauche.implicitWidth, rangeeDroite.implicitWidth)) + 2 * (root.margeInterieure - 3)
        Row {
            id: rangeeGauche
            x: Math.round(fondBarre.centre0 - width / 2)
            opacity: root.reposVisible(0) ? 1 : 0
            enabled: opacity > 0.5 && fondBarre.progres < 0.5
            Behavior on opacity {
                NumberAnimation {
                    duration: Style.rapide
                }
            }
            scale: 1 - 0.1 * bousculade.tasses.x
            anchors.verticalCenter: parent.verticalCenter
            spacing: 18
            // À gauche : loupe (Spotlight). Ouvre le lanceur de la barre (touche Windows) : entraille-lanceur
            // s'il est installé, sinon le menu des applications de KDE.
            Kirigami.Icon {
                anchors.verticalCenter: parent.verticalCenter
                width: 15
                height: 15
                source: "search-symbolic"
                isMask: true
                color: survolLoupe.hovered ? root.texte : root.texteDoux
                HoverHandler {
                    id: survolLoupe
                }
                TapHandler {
                    margin: 6
                    gesturePolicy: TapHandler.ReleaseWithinBounds   // prise exclusive : la pilule ne se déplie pas
                    onTapped: root.executer("$(command -v qdbus-qt6 || command -v qdbus6 || echo qdbus) org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu")
                }
            }
            // Musique : note, éclairée pendant une lecture ; clic = panneau de gauche de l'îlot.
            Kirigami.Icon {
                visible: @@bouton_musique@@
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                source: "audio-x-generic-symbolic"
                isMask: true
                color: ondeActive ? "transparent" : survolNote.hovered || root.musiqueEnCours ? root.texte : root.texteDoux
                // Réglage « onde sonore » : l'onde prend la place de la note pendant une lecture, toujours cliquable.
                readonly property bool ondeActive: @@onde_sonore@@ && root.musiqueEnCours
                Loader {
                    active: parent.ondeActive
                    anchors.centerIn: parent
                    sourceComponent: Onde {
                        sortie: root.sortie
                        active: !root.rangee && !root.deplie
                    }
                }
                HoverHandler {
                    id: survolNote
                }
                TapHandler {
                    margin: 6
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: root.ouvrirBulle(0)
                }
            }
            // Étagère : nombre de fichiers gardés ; clic = panneau de gauche.
            Row {
                visible: root.etagere.length > 0
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                Kirigami.Icon {
                    width: 16
                    height: 16
                    source: "folder-symbolic"
                    isMask: true
                    color: survolEtagere.hovered ? root.texte : root.texteDoux
                }
                Texte {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.etagere.length
                    color: survolEtagere.hovered ? root.texte : root.texteDoux
                    font.pixelSize: Style.legende
                }
                HoverHandler {
                    id: survolEtagere
                }
                TapHandler {
                    margin: 6
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: root.ouvrirBulle(0)
                }
            }
        }
        // À droite : Bluetooth, Wi-Fi (icône de la connexion : force du signal, filaire ou déconnecté), pile
        // sans pourcentage.
        Row {
            id: rangeeDroite
            x: Math.round(fondBarre.centre2 - width / 2)
            opacity: root.reposVisible(2) ? 1 : 0
            enabled: opacity > 0.5 && fondBarre.progres < 0.5
            Behavior on opacity {
                NumberAnimation {
                    duration: Style.rapide
                }
            }
            scale: 1 - 0.1 * bousculade.tasses.z
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Kirigami.Icon {
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: 18
                source: root.bluetoothActif ? "network-bluetooth-symbolic" : "network-bluetooth-inactive-symbolic"
                isMask: true
                color: root.bluetoothActif ? root.texte : root.texteDoux
            }
            Kirigami.Icon {
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: 18
                source: iconeReseau.connectionIcon
                isMask: true
                color: root.texte
            }
            Pile {
                visible: root.aBatterie
                anchors.verticalCenter: parent.verticalCenter
                pourcentage: root.pourcentage
                enCharge: root.enCharge
                trait: root.texteDoux
                plein: root.texte
                vert: root.vert
                rouge: root.rouge
            }
        }
    }

    // Activité dans la pilule : icône, jauge, pourcentage.
    // Page de l'îlot déplié : découpée par la bulle qui la porte, qu'elle suit pendant que celle-ci grandit ou se range.
    component Panneau: Item {
        property int bulle: 1
        readonly property bool seul: Style.ilotColle || fondBarre.progres > 0       // un seul îlot : celui de « grande »
        readonly property rect cadre: seul ? Qt.rect(grande.x, grande.y, grande.width, grande.height)
            : bulle === 0 ? fondBarre.bulle0 : bulle === 1 ? fondBarre.bulle1 : fondBarre.bulle2
        // Contenu de largeur fixe, centré dans la bulle.
        readonly property real decalage: Math.round((width - root.largeurIlot) / 2)
        x: Math.round(cadre.x) - grande.x
        y: cadre.y - grande.y
        width: cadre.width
        height: cadre.height
        clip: true
    }
    component Activite: Item {
        Kirigami.Icon {
            id: iconeActivite
            x: root.margeInterieure
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            source: root.activiteIcone
            isMask: true
            color: root.texte
        }
        Rectangle {
            anchors.left: iconeActivite.right
            anchors.leftMargin: 12
            anchors.right: pourcent.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            height: 5
            radius: 2.5
            color: Style.controle
            Rectangle {
                width: Math.max(parent.height, parent.width * Math.min(1, ressortJauge.valeur))
                height: parent.height
                radius: parent.radius
                color: root.texte
                Ressort {
                    id: ressortJauge
                    cible: root.activiteValeur
                    reponse: 1.6 * Style.rapide
                    amortissement: 1
                    seuil: 0.001
                }
            }
        }
        Texte {
            id: pourcent
            anchors.right: parent.right
            anchors.rightMargin: root.margeInterieure
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            horizontalAlignment: Text.AlignRight
            text: Math.round(root.activiteValeur * 100) + " %"
            color: root.texteDoux
            font.pixelSize: Style.corps
        }
    }

    // Activité batterie : message à gauche, pourcentage et pile à droite.
    component ActiviteBatterie: Item {
        Texte {
            x: root.margeInterieure
            anchors.verticalCenter: parent.verticalCenter
            text: root.activiteTexte
            color: root.activiteCouleur
            font.pixelSize: Style.corps
            font.weight: Font.DemiBold
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: root.margeInterieure
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Texte {
                anchors.verticalCenter: parent.verticalCenter
                text: root.pourcentage + " %"
                color: root.activiteCouleur
                font.pixelSize: Style.corps
            }
            Pile {
                anchors.verticalCenter: parent.verticalCenter
                pourcentage: root.pourcentage
                enCharge: root.enCharge
                trait: root.texteDoux
                plein: root.texte
                vert: root.vert
                rouge: root.rouge
            }
        }
    }

    // Petit bouton rond à icône (survol éclairci).
    component Bouton: Item {
        id: bouton
        property string icone: ""
        property string nom: ""
        signal active()
        Layout.preferredWidth: Style.rondPetit
        Layout.preferredHeight: Style.rondPetit
        Rectangle {
            anchors.fill: parent
            radius: Style.rayonBouton
            color: zoneBouton.containsMouse ? Style.survol : "transparent"
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Style.icone
            height: Style.icone
            source: bouton.icone
            isMask: true
            color: zoneBouton.containsMouse ? root.texte : root.texteDoux
        }
        MouseArea {
            id: zoneBouton
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: bouton.active()
        }
    }

    // Contenu d'une tuile large : rond à icône, titre, sous-titre.
    component TuileTexte: Row {
        property string icone: ""
        property bool actif: false
        property color teinte: Style.bleu
        property string titre: ""
        property string sousTitre: ""
        property real margeDroite: 10
        property bool bascule: false        // l'icône se clique à part
        signal basculer()
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: margeDroite
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        Rond {
            id: rondTexte
            anchors.verticalCenter: parent.verticalCenter
            width: root.rondTexte
            height: root.rondTexte
            icone: parent.icone
            actif: parent.actif
            teinte: parent.teinte
            enabled: parent.bascule
            onActive: parent.basculer()
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - rondTexte.width - parent.spacing
            spacing: Style.espaceLigne
            Texte {
                width: parent.width
                text: parent.parent.titre
                color: root.texte
                font.pixelSize: Style.corps
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Texte {
                width: parent.width
                text: parent.parent.sousTitre
                color: root.texteDoux
                font.pixelSize: Style.legende
                elide: Text.ElideRight
            }
        }
    }

    // Ligne d'une liste de sous-page : icône, titre, état ; coche ou point à droite quand elle est active.
    component LigneListe: Item {
        id: ligne
        property string icone: ""
        property string titre: ""
        property string etat: ""
        property bool active: false
        property bool cadenas: false
        signal choisie()
        width: ListView.view ? ListView.view.width : 0
        height: visible ? root.hauteurLigne : 0
        Rectangle {
            anchors.fill: parent
            radius: Style.rayonLigne
            color: zoneLigne.containsMouse ? Style.survol : "transparent"
        }
        Kirigami.Icon {
            id: iconeLigne
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            height: 20
            source: ligne.icone
            isMask: true
            color: ligne.active ? Style.bleu : root.texte
        }
        Column {
            anchors.left: iconeLigne.right
            anchors.leftMargin: 12
            anchors.right: droite.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.espaceLigne
            Texte {
                width: parent.width
                text: ligne.titre
                color: root.texte
                font.pixelSize: Style.corps
                elide: Text.ElideRight
            }
            Texte {
                width: parent.width
                visible: text !== ""
                text: ligne.etat
                color: root.texteDoux
                font.pixelSize: Style.legende
                elide: Text.ElideRight
            }
        }
        Row {
            id: droite
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Kirigami.Icon {
                visible: ligne.cadenas
                width: 14
                height: 14
                source: "object-locked-symbolic"
                isMask: true
                color: root.texteDoux
            }
            Kirigami.Icon {
                visible: ligne.active
                width: 16
                height: 16
                source: "checkmark-symbolic"
                isMask: true
                color: Style.bleu
            }
        }
        MouseArea {
            id: zoneLigne
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ligne.choisie()
        }
    }

    // Curseurs partagés par l'îlot déplié et le hub de réglages.
    // Volume : icône (clic = muet), curseur, pourcentage.
    component LigneVolume: RowLayout {
        visible: root.sortie !== null
        spacing: 10
        Kirigami.Icon {
            Layout.preferredWidth: root.iconeLigne
            Layout.preferredHeight: root.iconeLigne
            source: root.iconeVolume
            isMask: true
            color: root.texteDoux
            TapHandler {
                onTapped: {
                    if (root.sortie) {
                        root.sortie.muted = !root.sortie.muted;
                    }
                }
            }
        }
        Curseur {
            Layout.fillWidth: true
            onAppuyeChanged: root.curseurAppuye = appuye
            valeur: root.muet ? 0 : root.volume
            plein: root.texte
            onDeplace: v => root.reglerVolume(v)
        }
        Texte {
            Layout.preferredWidth: 38
            horizontalAlignment: Text.AlignRight
            text: root.muet ? "muet" : Math.round(root.volume * 100) + " %"
            color: root.texteDoux
            font.pixelSize: Style.corps
        }
    }
    // Luminosité : un curseur par écran réglable (jamais à 0).
    component LignesLuminosite: ColumnLayout {
        visible: luminosite.isBrightnessAvailable
        spacing: Style.espaceGroupe
        Repeater {
            model: luminosite.isBrightnessAvailable ? luminosite.displays : null
            delegate: RowLayout {
                id: ligneLum
                required property string displayName
                required property string label
                required property int brightness
                required property int maxBrightness
                Layout.fillWidth: true
                spacing: 10
                Kirigami.Icon {
                    Layout.preferredWidth: root.iconeLigne
                    Layout.preferredHeight: root.iconeLigne
                    source: "display-brightness-symbolic"
                    isMask: true
                    color: root.texteDoux
                }
                Curseur {
                    Layout.fillWidth: true
                    valeur: ligneLum.maxBrightness > 0 ? ligneLum.brightness / ligneLum.maxBrightness : 0
                    plein: root.texte
                    onAppuyeChanged: root.curseurAppuye = appuye
                    // Jamais à 0 : un écran noir n'est pas souhaité.
                    onDeplace: v => luminosite.setBrightness(ligneLum.displayName,
                                                              Math.max(1, Math.round(v * ligneLum.maxBrightness)))
                }
                Texte {
                    Layout.preferredWidth: 38
                    horizontalAlignment: Text.AlignRight
                    text: (ligneLum.maxBrightness > 0 ? Math.round(100 * ligneLum.brightness / ligneLum.maxBrightness) : 0) + " %"
                    color: root.texteDoux
                    font.pixelSize: Style.corps
                }
            }
        }
    }

    // --- Place de l'îlot dans le panneau ---------------------------------------
    fullRepresentation: Item {
        id: zone
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumWidth: root.largeurRepliee
        // Barre unique : forme, pilule, contenu de la barre étendue (zone de notification, menu global,
        // date, heure) sont tous dans la fenêtre de l'îlot. Cette zone ne fait que réserver la place dans la
        // barre du panneau (en haut de l'écran).
    }

    // --- Fenêtre de l'îlot : fenêtre « layer shell » collée en haut, la barre unique ----------------
    Window {
        id: fenetre
        visible: false
        color: "transparent"
        flags: Qt.FramelessWindowHint
        // Dépliage : hauteur fixe pendant toute l'animation (enveloppe : ancienne hauteur, nouvelle hauteur,
        // dépassement du rebond), réduite à la hauteur visée une fois l'animation finie : un redimensionnement de
        // la surface à chaque image fait saccader. Hors dépliage, la fenêtre revient à la hauteur de la barre (la
        // partie transparente bloquerait les clics sur les fenêtres en dessous).
        readonly property real hauteurVisee: root.deplie ? root.hauteurOuverte : root.notifActive ? root.hauteurNotif : root.hauteurPilule
        property real hauteurEnveloppe: hauteurVisee
        // Hauteur et arrondi de l'îlot : ressort commun (entraille-variables), qui garde sa vitesse si l'on change
        // d'avis en route. Léger rebond à l'ouverture, aucun au repli. Vivacité tirée de duree_ressort.
        Ressort {
            id: ressortHauteur
            cible: fenetre.hauteurVisee
            // Rangement environ deux fois plus rapide que le dépliage.
            reponse: (root.deplie || root.notifActive ? 0.81 : 0.5) * root.dureeRessort
            readonly property real rebond: Style.rebond(0.6)
            amortissement: root.deplie || root.notifActive ? rebond : 1
            onCibleChanged: {
                // Point le plus bas du mouvement à venir, rebond et vitesse en cours compris.
                fenetre.hauteurEnveloppe = Math.max(fenetre.hauteurEnveloppe, maximum(rebond) + 1);
                ajustement.restart();
            }
            onRunningChanged: if (!running) ajustement.restart()
        }
        Ressort {
            id: ressortRayon
            cible: root.deplie || root.notifActive ? root.rayonDeplie : root.hauteurPilule / 2
            reponse: ressortHauteur.reponse
            amortissement: 1
        }
        // Mouvement fini : la fenêtre reprend la hauteur visée.
        Timer {
            id: ajustement
            interval: 40
            onTriggered: if (!ressortHauteur.running) fenetre.hauteurEnveloppe = fenetre.hauteurVisee
        }
        // Taille fixe (toute la largeur × hauteur de la barre) entre pilule et barre étendue : chaque redimensionnement
        // d'une fenêtre « layer shell » pouvait afficher 1-2 images fausses (KWin applique la taille puis recentre ;
        // mesuré : ligne en fin d'extension, barre redessinée après le retour). Seul l'îlot déplié ou une notification
        // l'agrandit, vers le bas (le bord haut et la position ne bougent pas).
        readonly property real hauteurDepliee: Math.ceil(root.ecartHaut + hauteurEnveloppe) + 4 + Style.margeOmbre
        readonly property bool agrandie: hauteurEnveloppe > root.hauteurPilule + 1
        width: root.largeurBarre
        // Barre qui s'étend ou se range : 16 px de plus vers le bas, le temps du débordement des gouttes.
        // Barre posée : juste sa hauteur, pour ne pas prendre les clics de la fenêtre agrandie.
        height: Math.max(root.gouttesEnMouvement ? root.hauteurRepos + 16
                         : root.barreLongue && root.barrePosee ? root.hauteurBarre : root.hauteurRepos,
                         agrandie ? hauteurDepliee : 0)

        // Plein écran : contenu remonté de sa hauteur et effacé (root.rangement), avant le masquage de la fenêtre.
        Binding {
            target: fenetre.contentItem
            property: "opacity"
            value: 1 - root.rangement
        }
        Component.onCompleted: fenetre.contentItem.transform = [rangementY]
        Translate {
            id: rangementY
            y: -root.rangement * (root.ecartHaut + root.hauteurPilule + 8)
        }

        LayerShell.Window.scope: "entraille-ilot"
        // Couche Overlay : au-dessus des bulles de notification de KDE (invisibles) placées sous l'îlot.
        LayerShell.Window.layer: LayerShell.Window.LayerOverlay
        LayerShell.Window.anchors: LayerShell.Window.AnchorTop
        LayerShell.Window.exclusionZone: -1
        // Clavier (Échap) seulement dans le hub, ouvert par un clic : le simple survol ne vole pas le focus.
        LayerShell.Window.keyboardInteractivity: root.deplie && root.page !== "" ? LayerShell.Window.KeyboardInteractivityOnDemand
                                                             : LayerShell.Window.KeyboardInteractivityNone
        LayerShell.Window.activateOnShow: false

        // --- Souris : seulement les bulles, la barre étendue et l'îlot déplié ; ailleurs, les clics vont aux fenêtres
        // placées derrière (greffon entraille-verre). Les 6 px entre deux bulles comptent, sinon le survol se perdrait
        // en passant de l'une à l'autre ; le bord de l'écran aussi.
        readonly property var zonesSouris: {
            const z = [];
            if (root.barreLongue || root.progresBarre > 0) {
                z.push(Qt.rect(0, 0, width, root.hauteurBarre));
            } else {
                const g = fondBarre.zone(0), d = fondBarre.zone(2);
                z.push(Qt.rect(Math.floor(g.x), 0, Math.ceil(d.x + d.width) - Math.floor(g.x), root.ecartHaut + root.hauteurPilule));
            }
            if (root.deplie || root.notifActive || root.activite !== "") {
                z.push(Qt.rect(grande.x, 0, grande.width, root.ecartHaut + hauteurVisee));
            }
            return z;
        }
        Loader {
            id: clics
            source: "Clics.qml"
        }
        Binding {
            target: clics.item
            when: clics.item !== null
            property: "zones"
            value: fenetre.zonesSouris
        }

        // --- Barre unique : forme pilule ↔ barre étendue (shaders/barre.frag), contenu de la barre ----------
        // L'élément couvre toute la fenêtre ; trois bulles qui se réunissent (union) ou s'étalent (progres),
        // voir Bulles.qml.
        Bulles {
            id: fondBarre
            // Toujours affiché : il dessine la forme de l'îlot (pilule, déplié, notification) et son ombre portée,
            // puis la barre étendue ; l'ombre suit donc la forme dans tous ses états.
            width: fenetre.width
            height: fenetre.height
            basBarre: root.hauteurBarre
            etendues: Qt.vector3d(goutteGauche.etendue, goutteCentre.etendue, goutteDroite.etendue)
            ventres: Qt.vector3d(goutteGauche.debord, goutteCentre.debord, goutteDroite.debord)
            ouvertures: Qt.vector3d(ouvertureGauche.valeur, ouvertureCentre.valeur, ouvertureDroite.valeur)
            elan: ouvertureGauche.vitesse + ouvertureCentre.vitesse + ouvertureDroite.vitesse
            largeurPanneau: root.largeurOuverte
            unions: Qt.vector3d(unionGauche.valeur, unionCentre.valeur, unionDroite.valeur)
            largeurCote: ressortCote.valeur
            largeurCentre: ressortCentre.valeur
            hauteurBulle: root.hauteurPilule
            yBulle: root.ecartHaut
            gonfles: bousculade.gonfles
            pousses: bousculade.pousses
            tasses: bousculade.tasses
            etirement: bousculade.etirement
            epaississement: 0.16 * bousculade.etirement
            ilot: Qt.rect((fenetre.width - grande.width) / 2, grande.y, grande.width, grande.height)
            rayonIlot: grande.rayon
            // Ombre commune du thème (section « ombre ») : opacité telle quelle ; portée et décalage à un rapport fixe
            // de la taille commune, la fenêtre de l'îlot n'ayant que Style.margeOmbre de marge : courte en pilule
            // (la fenêtre s'arrête au bas de la barre), plus longue déplié. 24 / 4 px → pilule 2,4 / 1, déplié 7,2 / 2.
            ombreRepos: @@ombre_opacite@@
            portee: (fenetre.agrandie ? 0.3 : 0.1) * @@ombre_taille@@
            decalage: (fenetre.agrandie ? 0.5 : 0.25) * @@ombre_decalage@@
            contour: Style.contour
            couleur: Style.matiereOpaque ? Style.fond : Style.fondVoile
            couleurBas: Style.matiereOpaque ? Style.fond : Style.fondVoileBas
            avecFond: Style.fondAquarelle && imageFond.status === Image.Ready ? 1 : 0
            source: textureFond
            colle: Style.ilotColle ? 1 : 0
            oreilleRepos: Style.oreilleEncoche
        }
        // Bulles : largeur au plus près du contenu ; les deux côtés ont la même, l'heure reste au centre de l'écran.
        Ressort {
            id: ressortCote
            cible: contenuReplie.largeurCote
            reponse: 0.81 * root.dureeRessort
        }
        Ressort {
            id: ressortCentre
            cible: horlogeCommune.implicitWidth + 8 + dateCentre.implicitWidth + 2 * root.margeInterieure + (root.minuteur.actif ? puceMinuteur.width + 12 : 0)
            reponse: 0.81 * root.dureeRessort
        }
        // Îlot déplié : la bulle cliquée grandit en panneau et pousse les deux autres, qui restent à côté. D'un panneau à
        // l'autre, l'ancien se range pendant que le nouveau gonfle.
        component Ouverture: Ressort {
            property int bulle
            cible: root.separe && root.bulle === bulle ? 1 : 0
            reponse: (cible > 0 ? 0.81 : 0.5) * root.dureeRessort
            amortissement: cible > 0 ? Style.rebond(0.62) : 1
            seuil: 0.0005
        }
        Ouverture {
            id: ouvertureGauche
            bulle: 0
        }
        Ouverture {
            id: ouvertureCentre
            bulle: 1
        }
        Ouverture {
            id: ouvertureDroite
            bulle: 2
        }
        // Activité ou notification : les trois bulles se réunissent en une goutte, qui déborde sur les
        // côtés l'un après l'autre ; elles se séparent plus vite, sans rebond.
        component Union: Ressort {
            property int ouverture: 340
            cible: root.notifActive || (!root.deplie && root.activite !== "") ? 1 : 0
            reponse: cible > 0 ? ouverture : 0.55 * root.dureeRessort
            amortissement: cible > 0 ? Style.rebond(0.5) : 1
            seuil: 0.001
        }
        Union {
            id: unionGauche
        }
        Union {
            id: unionCentre
            ouverture: 300
        }
        Union {
            id: unionDroite
            ouverture: 400
        }
        // Matière « verre » : une zone floutée par KWin sous chaque bulle, suivie à chaque image. Le col entre deux
        // bulles n'est pas flouté : KWin ne prend que des rectangles arrondis.
        Repeater {
            model: Style.matiereVerre ? 3 : 0
            Loader {
                id: verreBulle
                required property int index
                readonly property rect zone: fondBarre.zone(index)
                source: "Verre.qml"
                x: zone.x
                y: zone.y
                width: zone.width
                height: zone.height
                Binding {
                    target: verreBulle.item
                    when: verreBulle.item !== null
                    property: "rayon"
                    value: verreBulle.index === 0 ? fondBarre.rayons.x : verreBulle.index === 1 ? fondBarre.rayons.y : fondBarre.rayons.z
                }
                Binding {
                    target: verreBulle.item
                    when: verreBulle.item !== null
                    property: "hautDroit"
                    value: Style.ilotColle
                }
            }
        }
        // Effet aquarelle (Style.fondAquarelle) : copie floutée du fond d'écran sous la barre.
        Item {
            id: bandeFond
            // Aquarelle désactivée : texture figée de 1 px (rendue une fois, jamais recréée). Sinon elle suivait la
            // hauteur de la fenêtre et sa recréation (36 ↔ 45 px) pouvait priver le fond d'une image : contenu de la
            // barre affiché sans son fond.
            x: Style.fondAquarelle ? -(root.largeurBarre - fenetre.width) / 2 : 0
            width: Style.fondAquarelle ? root.largeurBarre : 1
            height: Style.fondAquarelle ? fenetre.height : 1
            clip: true
            visible: false
            Image {
                id: imageFond
                width: fenetre.Screen.width
                height: fenetre.Screen.height
                fillMode: Image.PreserveAspectCrop
                source: Style.fondAquarelle && root.fondEcran !== "" ? "file://" + root.fondEcran : ""
                sourceSize.width: 1920
                asynchronous: true
            }
        }
        MultiEffect {
            id: fondFlou
            source: bandeFond
            x: bandeFond.x
            width: bandeFond.width
            height: bandeFond.height
            visible: false
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1
            blurMax: Style.fondFlou
            saturation: Style.fondSaturation
        }
        ShaderEffectSource {
            id: textureFond
            sourceItem: fondFlou
            hideSource: true
            live: Style.fondAquarelle
            visible: false
        }
        // Menu global (élément de Plasma, déplacé ici depuis la barre du panneau), à gauche.
        Item {
            id: porteMenu
            x: 8
            height: root.hauteurBarre
            // Toute la place à gauche de la pilule : le menu aligne ses entrées à gauche.
            width: root.appletMenu ? Math.max(0, (fenetre.width - root.largeurIlot) / 2 - 24) : 0
        }
        // Zone de notification (élément de Plasma, déplacée ici), à gauche du Centre de contrôle et de la date.
        Item {
            id: porteTray
            x: groupeDroite.x - 24 - width
            height: root.hauteurBarre
            // Largeur minimale demandée par la zone de notification (suit l'ajout ou le retrait d'icônes).
            width: root.zoneNotifItem ? Math.max(root.zoneNotifItem.Layout.minimumWidth || 0, root.zoneNotifItem.implicitWidth) : 0
        }
        // À droite de l'écran : Centre de contrôle puis date (clic = îlot déplié), comme sur macOS.
        Row {
            id: groupeDroite
            x: fenetre.width - width - 12
            y: Math.round((root.hauteurBarre - height) / 2)
            spacing: 12
            opacity: root.contenuBarre
            visible: opacity > 0
            enabled: root.contenuMonte
            layer.enabled: root.flouActif && visible
            layer.effect: effetFlou
            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: Style.rondPetit
                height: Style.rondPetit
                Rectangle {
                    anchors.fill: parent
                    radius: Style.rayonBouton
                    color: zoneCentre.containsMouse ? Style.survol : "transparent"
                }
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: Style.icone
                    height: Style.icone
                    source: "adjustlevels-symbolic"
                    isMask: true
                    color: root.texte
                }
                MouseArea {
                    id: zoneCentre
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.ouvrirPage("reglages");
                    }
                }
            }
            Texte {
                anchors.verticalCenter: parent.verticalCenter
                text: root.dateCourte
                color: root.texte
                font.pixelSize: Style.corps
                font.weight: Font.Medium
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.ouvrirBulle(1)
                }
            }
        }

        Ressort {
            id: recentrage
            cible: root.separe ? fondBarre.xPanneau(root.bulle) - (fenetre.width - root.largeurOuverte) / 2 : 0
            reponse: 0.81 * root.dureeRessort
            amortissement: 1
        }
        Forme {
            id: grande
            width: root.deplie ? root.largeurOuverte : root.notifActive ? root.largeurDepliee : root.largeurCible
            height: Math.max(root.hauteurPilule, ressortHauteur.valeur)
            // Centré, sauf panneau d'une bulle de côté. Fenêtre agrandie ou restaurée panneau ouvert : il glisse.
            x: Math.round((fenetre.width - width) / 2 + (surBarre ? recentrage.valeur : recentrage.cible))
            y: root.deplie || root.notifActive ? root.ecartHaut : root.hautContenu
            rayon: ressortRayon.valeur
            // Forme dessinée par fondBarre (Bulles.qml), sauf par-dessus la barre étendue, qui ne dessine pas le bas
            // de l'îlot déplié ou d'une notification.
            readonly property bool surBarre: (root.deplie || root.notifActive) && (root.barreLongue || root.progresBarre > 0)
            couleur: !surBarre ? "transparent" : Style.matiereOpaque ? root.noir : Style.fondVoile
            couleurBas: !surBarre ? "transparent" : Style.matiereOpaque ? root.noir : Style.fondVoileBas
            bord: surBarre ? Style.contour : "transparent"      // sinon liseré du shader
            // Matière « verre » par-dessus la barre étendue : couvre le bas de l'îlot déplié.
            Loader {
                id: verreForme
                anchors.fill: parent
                active: Style.matiereVerre && grande.surBarre
                source: "Verre.qml"
            }
            Binding {
                target: verreForme.item
                when: verreForme.item !== null
                property: "rayon"
                value: grande.radius
            }
            // Échap (dans le hub) : remonte d'un niveau (sous-page → hub → îlot).
            Item {
                focus: true
                Keys.onEscapePressed: root.retour()
            }

            // Survol, lu sur toute la fenêtre : les icônes des bulles, posées au-dessus de l'îlot avec leur propre survol,
            // le lui prendraient sinon (et l'îlot se refermerait sous la souris).
            HoverHandler {
                id: survolFenetre
                parent: fenetre.contentItem
                readonly property real px: point.position.x
                readonly property real py: point.position.y
                readonly property bool surIlot: hovered && px >= grande.x && px <= grande.x + grande.width
                                                && py >= grande.y && py <= grande.y + grande.height
                readonly property real abscisse: surIlot ? px : -1000
                // Bulle sous la souris, à la hauteur des bulles au repos.
                readonly property int bulle: hovered && py <= root.ecartHaut + root.hauteurPilule ? fondBarre.bulleSous(px) : -1
                onAbscisseChanged: root.bulleSurvolee = fondBarre.bulleSurvolee(abscisse, root.bulleSurvolee)
                onSurIlotChanged: {
                    if (root.notifActive) {
                        return;
                    }
                    surIlot ? fermeture.stop() : fermeture.restart();
                }
            }

            // Notification : icône de l'appli, nom de l'appli, titre, texte. Clic = action par défaut.
            Item {
                anchors.fill: parent
                clip: true
                visible: opacity > 0
                opacity: root.notifActive && !root.deplie ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: root.notifActive ? Style.fondu : Style.rapide
                        easing.type: Easing.InQuad
                    }
                }
                RowLayout {
                    x: 18
                    y: (root.hauteurNotif - height) / 2
                    width: root.largeurDepliee - 36
                    spacing: 12
                    Kirigami.Icon {
                        visible: root.notifImage === ""
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        Layout.alignment: Qt.AlignVCenter
                        source: root.notifIcone
                    }
                    Vignette {
                        visible: root.notifImage !== ""
                        Layout.preferredWidth: 84
                        Layout.preferredHeight: root.hauteurNotif - 2 * Style.espaceGroupe
                        fichier: root.notifImage
                        avecRetrait: false
                        onGlisseChanged: root.vignetteGlissee = glisse
                        onOuvrir: {
                            Qt.openUrlExternally(root.notifImage);
                            root.cacherNotification();
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Style.espaceLigne
                        Texte {
                            Layout.fillWidth: true
                            text: root.notifApp
                            color: root.texteDoux
                            font.pixelSize: Style.legende
                            elide: Text.ElideRight
                        }
                        Texte {
                            Layout.fillWidth: true
                            text: root.notifTitre
                            color: root.texte
                            font.pixelSize: Style.corps
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        Texte {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: root.notifTexte
                            color: root.texteDoux
                            font.pixelSize: Style.corps
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }
                    BoutonTexte {
                        visible: root.notifCode !== ""
                        height: Style.rondPetit
                        texte: root.notifCopie ? "Copié" : "Copier " + root.notifCode
                        onActive: {
                            pressePapiers.content = root.notifCode;
                            root.notifCopie = true;
                            finNotif.interval = 900;
                            finNotif.restart();
                        }
                    }
                    Row {
                        visible: root.notifImage !== ""
                        spacing: 8
                        BoutonTexte {
                            height: Style.rondPetit
                            texte: "Annoter"
                            onActive: {
                                // Chemin entre apostrophes, apostrophes du nom échappées pour le shell.
                                const chemin = decodeURIComponent(root.notifImage.replace("file://", "")).replace(/'/g, "'\\''");
                                commandes.connectSource("spectacle --edit-existing '" + chemin + "'");
                                root.cacherNotification();
                            }
                        }
                        BoutonTexte {
                            visible: root.avecEtagere
                            height: Style.rondPetit
                            texte: "Garder"
                            onActive: {
                                const f = root.notifImage;
                                root.cacherNotification();
                                root.deposer([f]);
                            }
                        }
                    }
                }
                TapHandler {
                    onTapped: root.ouvrirNotification()
                }
            }

            // Clic sur la pilule (fenêtre de l'îlot) : déplie le panneau de la bulle visée.
            TapHandler {
                enabled: !root.deplie && !root.notifActive
                onTapped: point => {
                    // Activité affichée : panneau où elle se règle. Barre étendue : seule l'heure est là, au centre.
                    const bulle = root.activite === "volume" ? 0
                        : root.activite === "luminosite" || root.activite === "batterie" ? 2
                        : root.activite !== "" || root.barreLongue ? 1
                        : fondBarre.bulleSous(grande.x + point.position.x);
                    if (bulle >= 0) {       // -1 : à côté des bulles
                        root.ouvrirBulle(bulle);
                    }
                }
            }
            // Fichiers glissés sur la pilule : gardés sur l'étagère.
            DropArea {
                anchors.fill: parent
                enabled: root.avecEtagere
                onEntered: depot => {
                    if (!depot.hasUrls) {
                        depot.accepted = false;
                    } else if (!root.vignetteGlissee) {
                        root.montrerMessage("Déposer sur l'étagère", 30000);
                    }
                }
                onExited: if (root.activite === "message") root.activite = ""
                onDropped: depot => {
                    depot.accept(Qt.CopyAction);
                    root.activite = "";
                    root.deposer(depot.urls);
                }
            }
            Texte {
                anchors.horizontalCenter: parent.horizontalCenter
                height: root.hauteurPilule
                verticalAlignment: Text.AlignVCenter
                text: root.activiteTexte
                color: root.texte
                font.pixelSize: Style.corps
                font.weight: Font.DemiBold
                opacity: !root.deplie && !root.notifActive && root.activite === "message" ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: Style.rapide
                    }
                }
            }

            // Activités (volume, luminosité, batterie) dans la pilule de la fenêtre de l'îlot.
            Activite {
                width: parent.width
                height: root.hauteurPilule
                opacity: !root.deplie && !root.notifActive && (root.activite === "volume" || root.activite === "luminosite") ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: Style.rapide
                    }
                }
            }
            ActiviteBatterie {
                width: parent.width
                height: root.hauteurPilule
                opacity: !root.deplie && !root.notifActive && root.activite === "batterie" ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: Style.rapide
                    }
                }
            }

            // Panneau du centre (heure, date, minuteur, quotas, applis) : largeur fixe (pas de réagencement pendant l'animation), fondu en entrée.
            Panneau {
                bulle: 1
                visible: opacity > 0
                opacity: root.deplie && root.page === "" ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: root.deplie && root.page === "" ? Style.fondu : Style.rapide
                        easing.type: Easing.InQuad
                    }
                }
                Ressort {
                    id: glissement0
                    cible: root.deplie ? (0 - root.niveau) * root.glissement : 0
                    reponse: 0.81 * root.dureeRessort
                    amortissement: 1
                }

                ColumnLayout {
                    id: contenu
                    x: root.margeDepliee + parent.decalage + glissement0.valeur
                    y: root.margeDepliee
                    width: root.largeurDepliee - 2 * root.margeDepliee
                    spacing: Style.espaceBloc

                    // Heure et date.
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12
                        ColumnLayout {
                            spacing: Style.espaceLigne
                            Texte {
                                text: Qt.formatTime(root.maintenant, "HH:mm")
                                color: root.texte
                                font.pixelSize: Style.heure
                                font.weight: Font.Light
                            }
                            Texte {
                                text: {
                                    const d = root.maintenant.toLocaleDateString(Qt.locale(), "@@format_date_deplie@@");
                                    return d.charAt(0).toUpperCase() + d.slice(1);
                                }
                                color: root.texteDoux
                                font.pixelSize: Style.corps
                            }
                        }
                    }

                    // Minuteur : décompte en cours, ou durées toutes prêtes.
                    PageMinuteur {
                        Layout.fillWidth: true
                        minuteur: root.minuteur
                    }

                    // Quotas Claude (5 h, 7 jours).
                    Quotas {
                        Layout.fillWidth: true
                        ouvert: @@quotas_claude@@ && root.deplie && root.page === ""
                    }

                    // Applis en arrière-plan : icônes.
                    RowLayout {
                        Layout.fillWidth: true
                        visible: @@icones_arriere_plan@@ && root.applisVisibles > 0
                        spacing: 8
                        Repeater {
                            model: root.zoneNotif ? root.zoneNotif.systemTrayModel : null
                            delegate: Item {
                                id: appli
                                required property var model
                                // Applis en arrière-plan, et widgets de KDE actifs (clé USB, impression…).
                                readonly property bool montree: (model.itemType === "StatusNotifier"
                                                                 && model.effectiveStatus !== PlasmaCore.Types.HiddenStatus)
                                    || (root.widgetUtile(model) && (model.effectiveStatus === PlasmaCore.Types.ActiveStatus
                                        || model.effectiveStatus === PlasmaCore.Types.NeedsAttentionStatus))
                                visible: montree
                                // Décompte des icônes affichées (rangée masquée s'il n'y en a aucune).
                                onMontreeChanged: root.applisVisibles += montree ? 1 : -1
                                Component.onCompleted: root.applisVisibles += montree ? 1 : 0
                                Component.onDestruction: root.applisVisibles -= montree ? 1 : 0
                                Layout.preferredWidth: 40
                                Layout.preferredHeight: 40
                                Rectangle {
                                    anchors.fill: parent
                                    radius: Style.rayonBouton
                                    color: zoneAppli.containsMouse ? Style.survol : "transparent"
                                }
                                Kirigami.Icon {
                                    anchors.centerIn: parent
                                    width: 26
                                    height: 26
                                    source: appli.model.effectiveStatus === PlasmaCore.Types.NeedsAttentionStatus
                                            && appli.model.AttentionIconName ? appli.model.AttentionIconName
                                            : appli.model.itemType === "Plasmoid" && appli.model.applet ? appli.model.applet.plasmoid.icon
                                            : (appli.model.Icon || appli.model.IconName || "application-x-executable")
                                }
                                MouseArea {
                                    id: zoneAppli
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                    onClicked: m => root.actionAppli(m.button, appli.model)
                                }
                            }
                        }
                    }
                }
            }

            // Panneau de gauche : lecteur (pochette, titre, artiste, commandes, position), volume, étagère.
            Panneau {
                bulle: 0
                visible: opacity > 0
                opacity: root.deplie && root.page === "musique" ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: root.deplie && root.page === "musique" ? Style.fondu : Style.rapide
                        easing.type: Easing.InQuad
                    }
                }
                ColumnLayout {
                    id: panneauGauche
                    x: root.margeDepliee + parent.decalage
                    y: root.margeDepliee
                    width: root.largeurDepliee - 2 * root.margeDepliee
                    spacing: Style.espaceBloc
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 96
                        spacing: 16
                        Rectangle {
                            Layout.preferredWidth: 96
                            Layout.preferredHeight: 96
                            radius: Style.rayonLigne
                            color: Style.tuile
                            clip: true
                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: 36
                                height: 36
                                visible: pochette.status !== Image.Ready
                                source: "audio-x-generic-symbolic"
                                isMask: true
                                color: root.texteDoux
                            }
                            Image {
                                id: pochette
                                anchors.fill: parent
                                source: root.lecteur ? root.lecteur.artUrl : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Style.espaceLigne
                            Texte {
                                Layout.fillWidth: true
                                text: root.lecteur && root.lecteur.track ? root.lecteur.track : "Aucune lecture en cours"
                                color: root.texte
                                font.pixelSize: Style.titre
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Texte {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: root.lecteur ? (root.lecteur.artist || root.lecteur.identity || "") : ""
                                color: root.texteDoux
                                font.pixelSize: Style.corps
                                elide: Text.ElideRight
                            }
                            RowLayout {
                                Layout.topMargin: Style.espaceGroupe - Style.espaceLigne
                                visible: !!root.lecteur
                                spacing: 6
                                Bouton {
                                    icone: "media-skip-backward-symbolic"
                                    nom: "Précédent"
                                    enabled: root.lecteur && root.lecteur.canGoPrevious
                                    opacity: enabled ? 1 : 0.4
                                    onActive: root.lecteur.Previous()
                                }
                                Bouton {
                                    icone: root.musiqueEnCours ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"
                                    nom: root.musiqueEnCours ? "Pause" : "Lecture"
                                    onActive: root.lecteur.PlayPause()
                                }
                                Bouton {
                                    icone: "media-skip-forward-symbolic"
                                    nom: "Suivant"
                                    enabled: root.lecteur && root.lecteur.canGoNext
                                    opacity: enabled ? 1 : 0.4
                                    onActive: root.lecteur.Next()
                                }
                                Loader {
                                    active: @@onde_sonore@@ && root.deplie && root.page === "musique"
                                    Layout.leftMargin: 8
                                    sourceComponent: Onde {
                                        height: 20
                                        sortie: root.sortie
                                        active: root.musiqueEnCours
                                    }
                                }
                            }
                        }
                    }
                    PositionMusique {
                        id: positionMusique
                        Layout.fillWidth: true
                        Layout.preferredHeight: 22
                        visible: root.avecPosition
                        lecteur: root.lecteur
                        enCours: root.musiqueEnCours
                        ouvert: root.deplie && root.page === "musique"
                        onAppuyeChanged: root.curseurAppuye = appuye
                    }
                    // Volume : icône (clic = muet), curseur, pourcentage.
                    LigneVolume {
                        Layout.fillWidth: true
                    }
                    PageEtagere {
                        Layout.fillWidth: true
                        visible: root.avecEtagere
                        // Vignettes créées panneau ouvert seulement.
                        fichiers: root.page === "musique" ? root.etagere : []
                        onGlisseChanged: root.vignetteGlissee = glisse
                        onRetirer: fichier => root.ecrireEtagere(root.etagere.filter(u => u !== fichier))
                        onVider: root.ecrireEtagere([])
                        onOuvrir: fichier => root.ouvrirFichier(fichier)
                    }
                }
            }

            // Panneau de droite : batterie, accès à tous les réglages, Wi-Fi, Bluetooth, luminosité.
            Panneau {
                bulle: 2
                visible: opacity > 0
                opacity: root.deplie && root.page === "controle" ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: root.deplie && root.page === "controle" ? Style.fondu : Style.rapide
                        easing.type: Easing.InQuad
                    }
                }

                ColumnLayout {
                    id: panneauDroit
                    x: root.margeDepliee + parent.decalage + glissement0.valeur
                    y: root.margeDepliee
                    width: root.largeurDepliee - 2 * root.margeDepliee
                    spacing: Style.espaceBloc

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Pile {
                            visible: root.aBatterie
                            pourcentage: root.pourcentage
                            enCharge: root.enCharge
                            trait: root.texteDoux
                            plein: root.texte
                            vert: root.vert
                            rouge: root.rouge
                        }
                        Texte {
                            Layout.fillWidth: true
                            text: root.aBatterie ? root.pourcentage + " %" + (root.enCharge ? " · en charge" : "") : "Connexions"
                            color: root.texte
                            font.pixelSize: Style.titre
                            font.weight: Font.DemiBold
                        }
                        // Centre de contrôle (hub de réglages) : rond bleu bien visible, en haut à droite.
                        Rond {
                            width: Style.rondMoyen
                            height: Style.rondMoyen
                            icone: "adjustlevels-symbolic"
                            actif: true
                            onActive: root.page = "reglages"
                        }
                    }
                    // Clic sur l'icône : bascule ; clic sur la tuile : liste.
                    Row {
                        id: tuilesReseau
                        spacing: root.ecart
                        readonly property real largeurTuile: (panneauDroit.width - spacing) / 2
                        Tuile {
                            width: tuilesReseau.largeurTuile
                            height: root.cote
                            onActive: root.ouvrirSousPage("wifi")
                            TuileTexte {
                                icone: "network-wireless-symbolic"
                                actif: root.wifiActif
                                bascule: true
                                onBasculer: root.basculerWifi()
                                titre: "Wi-Fi"
                                sousTitre: root.nomReseau.replace(/^[^:]{1,20}:\s*/, "")     // « Wi-Fi: Connecté à … » : préfixe déjà dans le titre
                            }
                        }
                        Tuile {
                            width: tuilesReseau.largeurTuile
                            height: root.cote
                            onActive: root.ouvrirSousPage("bluetooth")
                            TuileTexte {
                                icone: "network-bluetooth-symbolic"
                                actif: root.bluetoothActif
                                bascule: true
                                onBasculer: root.basculerBluetooth()
                                titre: "Bluetooth"
                                sousTitre: root.bluetoothActif ? "Activé" : "Désactivé"
                            }
                        }
                    }
                    // Luminosité : un curseur par écran réglable.
                    LignesLuminosite {
                        Layout.fillWidth: true
                    }
                }
            }

            // Hub de réglages : même principe que le contenu déplié, sur sa propre largeur.
            Panneau {
                bulle: 2
                visible: opacity > 0
                opacity: root.deplie && root.page === "reglages" ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: root.deplie && root.page === "reglages" ? Style.fondu : Style.rapide
                        easing.type: Easing.InQuad
                    }
                }
                Ressort {
                    id: glissement1
                    cible: root.deplie ? (1 - root.niveau) * root.glissement : 0
                    reponse: 0.81 * root.dureeRessort
                    amortissement: 1
                }

                ColumnLayout {
                    id: hub
                    x: root.margeDepliee + parent.decalage + glissement1.valeur
                    y: root.margeDepliee
                    width: root.largeurHub - 2 * root.margeDepliee
                    spacing: Style.espaceBloc

                    // En-tête : retour, titre.
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Bouton {
                            icone: "go-previous-symbolic"
                            nom: "Retour"
                            onActive: root.retour()
                        }
                        Texte {
                            Layout.fillWidth: true
                            text: "Réglages"
                            color: root.texte
                            font.pixelSize: Style.titre
                            font.weight: Font.DemiBold
                        }
                    }

                    // Grille façon centre de contrôle : 5 colonnes de cases de « cote » px, 3 rangées :
                    //   connexions (2 × 2)       | écrans   | luminosité (1 × 3) | volume (1 × 3)
                    //                            | réglages |
                    //   Ne pas déranger (3 × 1)             |
                    GridLayout {
                        columns: 5
                        columnSpacing: root.ecart
                        rowSpacing: root.ecart

                        // Connexions (2 × 2) : Wi-Fi, Bluetooth, mode avion, économie d'énergie.
                        Tuile {
                            largeurCases: 2
                            hauteurCases: 2
                            cote: root.cote
                            ecart: root.ecart
                            Grid {
                                anchors.centerIn: parent
                                columns: 2
                                spacing: root.ecartRonds
                                Rond {
                                    width: root.rondConnexions
                                    height: root.rondConnexions
                                    icone: "network-wireless-symbolic"
                                    actif: root.wifiActif
                                    onActive: root.basculerWifi()
                                    avecDetails: true
                                    onDetails: root.ouvrirSousPage("wifi")
                                }
                                Rond {
                                    width: root.rondConnexions
                                    height: root.rondConnexions
                                    icone: "network-bluetooth-symbolic"
                                    actif: root.bluetoothActif
                                    onActive: root.basculerBluetooth()
                                    avecDetails: true
                                    onDetails: root.ouvrirSousPage("bluetooth")
                                }
                                Rond {
                                    width: root.rondConnexions
                                    height: root.rondConnexions
                                    icone: "network-flightmode-on-symbolic"
                                    actif: root.avionActif
                                    teinte: Style.orange
                                    onActive: root.basculerAvion()
                                }
                                Rond {
                                    width: root.rondConnexions
                                    height: root.rondConnexions
                                    icone: "battery-profile-powersave-symbolic"
                                    actif: root.economieActive
                                    teinte: Style.jaune
                                    onActive: root.basculerEconomie()
                                }
                            }
                        }

                        // Recopie de l'écran (1 × 1).
                        Tuile {
                            cote: root.cote
                            ecart: root.ecart
                            onActive: root.executer("qdbus-qt6 org.kde.kscreen.osdService /org/kde/kscreen/osdService org.kde.kscreen.osdService.showActionSelector")
                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: root.iconeTuile
                                height: root.iconeTuile
                                source: "preferences-desktop-display-randr-symbolic"
                                isMask: true
                                color: root.texte
                            }
                        }

                        // Luminosité, volume : grands curseurs verticaux (1 × 3) ; clic droit sur le volume = sorties audio.
                        CurseurVertical {
                            cote: root.cote
                            ecart: root.ecart
                            hauteurCases: 3
                            icone: "display-brightness-symbolic"
                            valeur: root.ecranValeur
                            enabled: root.ecranMax > 0
                            onAppuyeChanged: root.curseurAppuye = appuye
                            onDeplace: v => luminosite.setBrightness(root.ecranNom, Math.max(1, Math.round(v * root.ecranMax)))
                        }
                        CurseurVertical {
                            cote: root.cote
                            ecart: root.ecart
                            hauteurCases: 3
                            icone: root.iconeVolume
                            avecDetails: true
                            onDetails: root.ouvrirSousPage("audio")
                            valeur: root.muet ? 0 : root.volume
                            onAppuyeChanged: root.curseurAppuye = appuye
                            onDeplace: v => root.reglerVolume(v)
                        }

                        // Réglages système (1 × 1).
                        Tuile {
                            cote: root.cote
                            ecart: root.ecart
                            onActive: root.executer("systemsettings")
                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: root.iconeTuile
                                height: root.iconeTuile
                                source: "configure"
                                isMask: true
                                color: root.texte
                            }
                        }

                        // Ne pas déranger (3 × 1).
                        Tuile {
                            largeurCases: 3
                            cote: root.cote
                            ecart: root.ecart
                            onActive: root.basculerSilence()
                            TuileTexte {
                                icone: "notifications-disabled-symbolic"
                                actif: root.silenceActif
                                teinte: Style.violet
                                titre: "Ne pas déranger"
                                sousTitre: root.silenceActif ? "Activé" : "Désactivé"
                            }
                        }

                    }
                }
            }

            // Sous-pages du hub : réseaux Wi-Fi, appareils Bluetooth, sorties audio.
            Panneau {
                bulle: 2
                visible: opacity > 0
                opacity: root.deplie && root.sousPage ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: root.deplie && root.sousPage ? Style.fondu : Style.rapide
                        easing.type: Easing.InQuad
                    }
                }
                Ressort {
                    id: glissement2
                    cible: root.deplie ? (2 - root.niveau) * root.glissement : 0
                    reponse: 0.81 * root.dureeRessort
                    amortissement: 1
                }

                ColumnLayout {
                    id: sousPageContenu
                    x: root.margeDepliee + parent.decalage + glissement2.valeur
                    y: root.margeDepliee
                    width: root.largeurHub - 2 * root.margeDepliee
                    spacing: Style.espaceBloc

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Bouton {
                            icone: "go-previous-symbolic"
                            nom: "Retour"
                            onActive: root.retour()
                        }
                        Texte {
                            Layout.fillWidth: true
                            text: root.page === "wifi" ? "Wi-Fi" : root.page === "bluetooth" ? "Bluetooth" : "Son"
                            color: root.texte
                            font.pixelSize: Style.titre
                            font.weight: Font.DemiBold
                        }
                        // Bascule de la page (Wi-Fi, Bluetooth).
                        Rond {
                            visible: root.page === "wifi" || root.page === "bluetooth"
                            width: Style.rondPetit
                            height: Style.rondPetit
                            icone: root.page === "wifi" ? "network-wireless-symbolic" : "network-bluetooth-symbolic"
                            actif: root.page === "wifi" ? root.wifiActif : root.bluetoothActif
                            onActive: root.page === "wifi" ? root.basculerWifi() : root.basculerBluetooth()
                        }
                    }

                    // Réseaux Wi-Fi (connu : connexion directe ; inconnu : mot de passe demandé par KDE).
                    ListView {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(contentHeight, root.lignesMax * root.hauteurLigne)
                        visible: root.page === "wifi"
                        clip: true
                        interactive: contentHeight > height
                        model: root.page === "wifi" && root.wifiActif ? reseaux : null
                        delegate: LigneListe {
                            required property var model
                            visible: model.Type === Reseau.Enums.Wireless
                            icone: model.ConnectionIcon || "network-wireless-symbolic"
                            titre: model.ItemUniqueName || model.Name || ""
                            active: model.ConnectionState === Reseau.Enums.Activated
                            etat: model.ConnectionState === Reseau.Enums.Activated ? "Connecté"
                                : model.ConnectionState === Reseau.Enums.Activating ? "Connexion…"
                                : model.Uuid ? "Enregistré" : ""
                            cadenas: model.SecurityType > 0
                            onChoisie: root.choisirReseau(model)
                        }
                    }

                    // Appareils Bluetooth appairés : clic = connecter / déconnecter.
                    ListView {
                        id: listeAppareils
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(contentHeight, root.lignesMax * root.hauteurLigne)
                        visible: root.page === "bluetooth"
                        clip: true
                        interactive: contentHeight > height
                        model: root.page === "bluetooth" && root.bluetoothActif ? appareils : null
                        delegate: LigneListe {
                            required property var model
                            visible: model.Paired === true
                            icone: model.Icon || "network-bluetooth-symbolic"
                            titre: model.Name || model.Address || ""
                            active: model.Connected === true
                            etat: model.Connected ? "Connecté" : ""
                            onChoisie: model.Connected ? model.Device.disconnectFromDevice() : model.Device.connectToDevice()
                        }
                    }

                    // Sorties audio : clic = sortie par défaut.
                    ListView {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(contentHeight, root.lignesMax * root.hauteurLigne)
                        visible: root.page === "audio"
                        clip: true
                        interactive: contentHeight > height
                        model: root.page === "audio" ? sorties : null
                        delegate: LigneListe {
                            required property var model
                            icone: "audio-speakers-symbolic"
                            titre: model.Description || model.Name || ""
                            active: model.PulseObject ? model.PulseObject.default === true : false
                            onChoisie: {
                                if (model.PulseObject) {
                                    model.PulseObject.default = true;
                                }
                            }
                        }
                    }

                    // Volume de chaque application en cours de lecture.
                    Loader {
                        id: volumesApplis
                        Layout.fillWidth: true
                        visible: active && item !== null && item.nombre > 0
                        active: root.page === "audio"
                        sourceComponent: VolumesApplis {
                            hauteurLigne: root.hauteurLigne
                            onAppuyeChanged: root.curseurAppuye = appuye
                        }
                    }

                    // Liste vide ou bascule coupée.
                    Texte {
                        Layout.fillWidth: true
                        visible: (root.page === "wifi" && !root.wifiActif) || (root.page === "bluetooth" && (!root.bluetoothActif || listeAppareils.contentHeight === 0))
                        text: root.page === "wifi" ? "Wi-Fi désactivé" : !root.bluetoothActif ? "Bluetooth désactivé"
                            : "Aucun appareil appairé (Réglages système › Bluetooth)"
                        color: root.texteDoux
                        font.pixelSize: Style.corps
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }
        }

        // --- Contenu des bulles au repos, au-dessus de l'îlot : il suit chaque bulle, panneau ouvert à côté compris ---
        Item {
            id: contenuBulles
            y: root.hautContenu
            width: fenetre.width
            height: root.hauteurPilule
            // Bulles à côté du panneau ouvert : clic (sous leurs icônes, qui gardent le leur).
            Repeater {
                model: 3
                Item {
                    id: zoneVoisine
                    required property int index
                    readonly property bool active: root.separe && root.bulle !== index
                    readonly property rect zone: fondBarre.zone(index)
                    x: zone.x
                    width: zone.width
                    height: parent.height
                    enabled: active
                    TapHandler {
                        enabled: zoneVoisine.active
                        onTapped: root.ouvrirBulle(zoneVoisine.index)
                    }
                }
            }
            // Contenu de la pilule : absorbé par la barre étendue, rendu au retour.
            Item {
                id: contenuPilule
                Component.onCompleted: root.pilule = contenuPilule      // ancre des menus
                opacity: Math.max(0, 1 - 2 * fondBarre.progres)
                x: Math.round((parent.width - width) / 2)
                width: root.largeurCible
                height: root.hauteurPilule
                Replie {
                    id: contenuReplie
                    x: -contenuPilule.x         // abscisses des bulles : celles de la fenêtre
                    width: fenetre.width
                    height: parent.height
                }
            }
            // Horloge commune : la même en pilule et en barre étendue, au centre de l'écran ; ne bouge ni ne
            // s'efface pendant l'étalement. Cachée pendant une activité, une notification, ou quand sa bulle est dépliée.
            Texte {
                id: horlogeCommune
                // Dans la bulle du centre, l'heure se décale pour la date (et le minuteur) ; en barre étendue, elle revient
                // au milieu de l'écran.
                x: Math.round(fondBarre.centre1 - width / 2
                              + (8 + dateCentre.width + (root.minuteur.actif ? puceMinuteur.width + 12 : 0)) / 2
                                * Math.max(0, 1 - fondBarre.progres))
                scale: 1 - 0.1 * bousculade.tasses.y * fondBarre.libre
                y: Math.round((root.hauteurPilule - height) / 2)
                text: Qt.formatTime(root.maintenant, "HH:mm")
                color: root.texte
                font.pixelSize: Style.corps
                font.weight: Font.DemiBold
                opacity: root.reposVisible(1) ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: Style.rapide
                    }
                }
            }

            // Date du jour, avant l'heure ; en barre étendue, elle est déjà à droite.
            Texte {
                id: dateCentre
                x: horlogeCommune.x - 8 - width
                y: horlogeCommune.y
                scale: horlogeCommune.scale
                text: root.dateCourte
                color: root.texteDoux
                font.pixelSize: Style.corps
                opacity: horlogeCommune.opacity * Math.max(0, 1 - 2 * fondBarre.progres)
                visible: opacity > 0
            }

            // Minuteur en cours : anneau et décompte à gauche de l'heure, en pilule comme en barre étendue.
            Row {
                id: puceMinuteur
                visible: root.minuteur.actif && opacity > 0
                x: horlogeCommune.x - (8 + dateCentre.width) * Math.max(0, 1 - fondBarre.progres) - 12 - width
                height: root.hauteurPilule
                spacing: 6
                opacity: horlogeCommune.opacity
                Anneau {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 14
                    height: 14
                    epaisseur: 2.5
                    valeur: root.minuteur.progres
                    couleur: root.minuteur.pause ? root.texteDoux : Style.orange
                }
                Texte {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.minuteur.texte
                    color: root.minuteur.pause ? root.texteDoux : root.texte
                    font.pixelSize: Style.corps
                    font.features: { "tnum": 1 }
                }
                TapHandler {
                    margin: 4
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: root.ouvrirBulle(1)
                }
            }
        }
        // Appui sur une bulle, icônes comprises : au-dessus d'elles (elles gardent l'appui pour elles), en prise
        // passive, qui ne gêne aucun clic.
        Item {
            anchors.fill: parent
            PointHandler {
                acceptedButtons: Qt.LeftButton
                onActiveChanged: {
                    const i = active && point.position.y <= root.ecartHaut + root.hauteurPilule && (!root.deplie || root.separe)
                        ? fondBarre.bulleSous(point.position.x) : -1;
                    root.bulleAppuyee = root.separe && i === root.bulle ? -1 : i;
                }
            }
        }
    }

    // --- Fond du panneau rendu invisible (seule la pilule se voit) ---------------
    property var fondsMasques: []
    property bool fondMasque: true          // faux à la destruction : le fond reprend son opacité
    function masquer(item) {
        for (let i = 0; i < item.children.length; i++) {
            const enfant = item.children[i];
            // Zone de notification (ou applet de notifications d'une ancienne version) : retirée de la mise en
            // page ; la zone de notification est gardée pour ses icônes d'applis.
            if (enfant.applet && enfant.applet.plasmoid) {
                const nom = enfant.applet.plasmoid.pluginName;
                if (nom === "org.kde.plasma.appmenu") {
                    root.conteneurMenu = enfant;    // menu global : déplacé dans la fenêtre de l'îlot (porteMenu)
                }
                if (nom === "org.kde.plasma.systemtray") {
                    root.zoneNotif = enfant.applet.plasmoid;
                    root.zoneNotifItem = enfant.applet;
                    root.conteneurTray = enfant;
                    continue;           // déplacée dans la fenêtre de l'îlot (porteTray)
                }
                if ((nom === "org.kde.plasma.systemtray" || nom === "org.kde.plasma.notifications") && enfant.visible) {
                    enfant.visible = false;
                    fondsMasques.push(enfant);
                    continue;
                }
            }
            if (enfant.imagePath !== undefined && String(enfant.imagePath).indexOf("panel-background") !== -1
                    && fondsMasques.indexOf(enfant) < 0) {
                // Plasma réanime l'opacité du fond (changement de mode de la barre par le tiroir, masquage
                // automatique, transparence adaptative) : on la remet à 0 à chaque fois.
                const fond = enfant;
                fond.opacity = 0;
                fond.opacityChanged.connect(() => {
                    if (root.fondMasque && fond.opacity !== 0) {
                        fond.opacity = 0;
                    }
                });
                fondsMasques.push(fond);
            }
            masquer(enfant);
        }
    }
    function masquerFondPanneau() {
        // Panneau « sans fond » : Plasma ne lui dessine plus de fond et ne lui demande plus de flou (le thème
        // floute les popups en matière « verre », le panneau serait flouté sur toute sa surface).
        if (Plasmoid.containment && Plasmoid.containment.backgroundHints !== PlasmaCore.Types.NoBackground) {
            Plasmoid.containment.backgroundHints = PlasmaCore.Types.NoBackground;
        }
        const fenetrePanneau = root.Window.window;
        if (fenetrePanneau && fenetrePanneau.contentItem) {
            masquer(fenetrePanneau.contentItem);
        }
    }
    // Quelques passages au démarrage (le panneau finit de se construire), puis plus rien.
    Timer {
        property int essais: 0
        interval: 1000
        running: essais < 5
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            essais++;
            root.masquerFondPanneau();
        }
    }
    onHeightChanged: Qt.callLater(masquerFondPanneau)
    // Panneau de Plasma vide, sans place réservée : il laisse passer la souris vers les fenêtres montées derrière
    // lui, sauf en mode édition de Plasma.
    readonly property bool panneauTraverse: !(Plasmoid.containment && Plasmoid.containment.corona && Plasmoid.containment.corona.editMode)
    onPanneauTraverseChanged: traverserPanneau(panneauTraverse)
    Window.onWindowChanged: traverserPanneau(panneauTraverse)
    function traverserPanneau(oui) {
        const p = root.Window.window;
        if (p) {
            p.flags = oui ? p.flags | Qt.WindowTransparentForInput : p.flags & ~Qt.WindowTransparentForInput;
        }
    }
    Component.onDestruction: {
        traverserPanneau(false);
        fondMasque = false;
        if (zoneNotifItem && conteneurTray) {
            zoneNotifItem.parent = conteneurTray;
        }
        if (appletMenu && conteneurMenu) {
            appletMenu.parent = conteneurMenu;
        }
        for (const item of fondsMasques) {
            if (item) {
                item.opacity = 1;
                item.visible = true;
            }
        }
    }
}
