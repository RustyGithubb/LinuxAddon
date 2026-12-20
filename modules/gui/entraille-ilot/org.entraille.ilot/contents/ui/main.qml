// Entraille — îlot : pilule noire flottante en haut de l'écran (inspirée des îlots dynamiques). Remplace la barre du haut, dont le fond est rendu invisible.
// Étape 1 : îlot replié (heure à gauche, batterie à droite).
// Étape 3 : volume ou luminosité changés (touches) → la pilule s'élargit 1,6 s avec icône, jauge et
//           pourcentage ; les bulles de KDE sont masquées par le script KWin entraille_ilot_osd.
// Étape 4 : chargeur branché / débranché, batterie faible (20, 10, 5 %) → la pilule s'élargit avec un
//           message, le pourcentage et la pile.
// Étape 5 : notifications. La zone de notification de KDE, cachée dans le panneau, reçoit les notifications ;
//           ses bulles sont masquées par le script KWin entraille_ilot_osd et l'îlot les affiche 5 s (clic = action par défaut).
// Étape 6 : icônes des applis en arrière-plan (zone de notification de KDE cachée dans le panneau) dans
//           l'îlot déplié : clic = ouvrir, clic droit = menu, clic milieu = action secondaire.
// Hub de réglages (A1-A2) : bouton « Réglages » de l'îlot déplié → l'îlot prend la forme d'un centre de
//           contrôle (tuiles : connexions, Ne pas déranger, éclairage nocturne, écrans, sortie audio, grands
//           curseurs luminosité / volume, batterie, réglages système) ; refermé avec l'îlot.
// Étape B5 : détection d'une fenêtre agrandie (TasksModel filtré : écran, bureau, activité).
// Barre longue : fenêtre agrandie → la pilule s'élargit en barre noire sur toute la largeur (macOS).
//           A3 : sous-pages Wi-Fi, Bluetooth (clic droit / appui long sur leur rond), sortie audio (tuile).
// Étape 2 : au survol, une fenêtre posée exactement par-dessus la pilule la fait grandir vers le bas
//           (date, heure, batterie, réseau, volume, luminosité), puis la replie quand la souris s'en va.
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

PlasmoidItem {
    id: root

    // --- Réglages -------------------------------------------------------------
    // Largeur UNIQUE de l'îlot : pilule, îlot déplié, notifications, page musique, hub et sous-pages ont
    // toujours la même largeur (les cases du hub s'y adaptent, voir « cote »). Seule valeur à changer.
    readonly property real largeurIlot: 440
    readonly property real largeurRepliee: largeurIlot
    readonly property real largeurDepliee: largeurIlot
    readonly property int dureeActivite: 1600    // ms d'affichage après le dernier changement
    readonly property int dureeBatterie: 2500    // ms pour branché / débranché
    readonly property int dureeFaible: 4000      // ms pour batterie faible
    readonly property var seuilsFaible: [20, 10, 5]
    readonly property real hauteurNotif: 72
    readonly property int dureeNotif: 5000       // ms ; une notification critique reste 10 s
    readonly property real ecartHaut: 5          // espace entre le bord de l'écran et la pilule
    readonly property real hauteurPilule: 28
    readonly property real rayonDeplie: Style.rayonIlot       // coins de l'îlot déplié
    readonly property real margeInterieure: 16
    readonly property real margeDepliee: 22
    readonly property int dureeRessort: Style.ressort      // ms
    readonly property int delaiOuverture: 120    // ms de survol avant de déplier
    readonly property int delaiFermeture: 300    // ms hors de l'îlot avant de replier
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
        if (!pret || deplie || notifActive) {
            return;
        }
        activite = type;
        activiteValeur = Math.max(0, Math.min(1, valeur));
        activiteIcone = icone;
        finActivite.interval = dureeActivite;
        finActivite.restart();
    }
    function montrerBatterie(message, couleur, duree) {
        if (!pret || deplie || notifActive || !aBatterie) {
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
    readonly property real hauteurDepliee: contenu.implicitHeight + 2 * margeDepliee
    // Page de l'îlot déplié : "" (accueil) ou "reglages" (hub).
    property string page: ""
    // Case de la grille du hub (4 colonnes) : déduite de la largeur de l'îlot.
    readonly property real cote: (largeurIlot - 3 * ecart - 2 * margeDepliee) / 4
    readonly property real ecart: 12
    readonly property real largeurHub: largeurIlot
    readonly property real hauteurHub: hub.implicitHeight + 2 * margeDepliee
    // Sous-pages du hub : "wifi", "bluetooth", "audio".
    readonly property bool sousPage: page === "wifi" || page === "bluetooth" || page === "audio"
    readonly property real hauteurSousPage: sousPageContenu.implicitHeight + 2 * margeDepliee
    readonly property real largeurOuverte: largeurIlot
    readonly property real hauteurOuverte: page === "reglages" ? hauteurHub : sousPage ? hauteurSousPage
                                         : page === "musique" ? hauteurMusique : hauteurDepliee
    // Page « musique » : lecture en cours de n'importe quel lecteur MPRIS (Spotify, Firefox, VLC…).
    readonly property real hauteurMusique: 96 + 2 * margeDepliee
    Mpris.Mpris2Model {
        id: mpris
    }
    readonly property var lecteur: mpris.currentPlayer
    readonly property bool musiqueEnCours: lecteur !== null && lecteur !== undefined
                                          && lecteur.playbackStatus === Mpris.PlaybackStatus.Playing
    function ouvrirMusique() {
        page = "musique";
        deplier();
    }
    // Survol de la pilule : léger zoom (aucune ouverture, l'îlot se déplie au clic).
    property bool survolPilule: false
    readonly property real zoomPilule: survolPilule && !barreLongue && !deplie ? 1.04 : 1
    property real zoomAffiche: zoomPilule
    Behavior on zoomAffiche {
        NumberAnimation {
            duration: Style.rapide
            easing.type: Easing.OutCubic
        }
    }
    readonly property real hauteurLigne: 44
    // Niveau de la page affichée, pour le glissement latéral façon iOS (vers la gauche en entrant).
    readonly property int niveau: page === "" ? 0 : page === "reglages" || page === "musique" ? 1 : 2
    readonly property real glissement: 48
    readonly property int lignesMax: 6           // au-delà, la liste défile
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
    // virtuel et l'activité en cours. Sert au tiroir (étape B6) : l'îlot se range pour libérer le haut.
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

    // --- Barre longue (remplace le tiroir) ------------------------------------------------------
    // Fenêtre agrandie : la pilule s'élargit en barre noire sur toute la largeur de l'écran, collée en haut,
    // comme la barre de menus de macOS (menu global à gauche, contenu de la pilule au centre). La barre du
    // panneau ne change jamais de mode ni de position (toujours visible, 36 px réservés) : plus de
    // redimensionnement des fenêtres ni de glissement du panneau, source des saccades du tiroir.
    property bool barreLongue: false
    // 0 = pilule, 1 = barre étendue. Forme sur la courbe partagée courbeForme (aller et retour).
    // contenuBarre : 0 = contenu de la barre (menu global, zone de notification, date et heure) flou et
    // invisible, 1 = net. Aller : la forme s'étend, PUIS le contenu se dévoile ; retour : le contenu se
    // brouille et s'efface, PUIS la forme se rétracte. contenuMonte : contenu présent dans la mise en page
    // (ajouté et retiré seulement barre pleine, pour que la pilule ne bouge jamais pendant l'étalement).
    property real progresBarre: 0
    property real contenuBarre: 0
    property bool contenuMonte: false
    // Durée et courbe PARTAGÉES avec l'étirement des fenêtres (effet KWin entraille_agrandir, module
    // entraille-animations) : une seule source, ~/.config/kwinrc [Effect-entraille_agrandir] Duree / Courbe
    // (nom d'une courbe Qt, ex. InOutCubic), lue au démarrage (lireMouvement). Changer l'une change l'autre.
    // Valeurs ci-dessous = défaut si la clé est absente (même défaut que l'effet KWin).
    property int dureeEtalement: 300
    property int courbeForme: Easing.InOutCubic
    SequentialAnimation {
        id: versBarre
        // Forme et fondu de la pilule sur le fil principal (NumberAnimation) : pilote d'animation Qt calé
        // sur la synchro verticale de l'écran (4,17 ms à 240 Hz, QSG_INFO), une valeur par image affichée.
        ParallelAnimation {
            NumberAnimation {
                target: root.formeBarre
                property: "progres"
                from: root.departForme
                to: 1
                duration: root.dureeForme
                easing.type: root.courbeForme
            }
            NumberAnimation {
                target: root.pilule
                property: "opacity"
                to: root.activite === "" ? 0 : 1
                duration: root.dureeForme
                easing.type: root.courbeForme
            }
        }
        // Valeur finale garantie : au démarrage de Plasma (fenêtre pas encore affichée), l'animateur du
        // fil de rendu peut s'arrêter sans l'écrire.
        ScriptAction {
            script: {
                if (root.formeBarre) {
                    root.formeBarre.progres = 1;
                }
                root.progresBarre = 1;
                root.contenuMonte = true;
            }
        }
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
        id: versPilule
        // Contenu de la barre inerte dès le départ ; il se brouille et s'efface pendant que la forme se retire
        // (en parallèle : la forme part en même temps que la restauration de la fenêtre).
        ScriptAction {
            script: root.contenuMonte = false
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "contenuBarre"
                to: 0
                duration: root.dureeContenu
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root.formeBarre
                property: "progres"
                from: root.departForme
                to: 0
                duration: root.dureeForme
                easing.type: root.courbeForme
            }
            NumberAnimation {
                target: root.pilule
                property: "opacity"
                to: 1
                duration: root.dureeForme
                easing.type: root.courbeForme
            }
        }
        ScriptAction {
            script: {
                relaisPilule.restart();
                if (root.formeBarre) {
                    root.formeBarre.progres = 0;
                }
                root.progresBarre = 0;
                root.flouActif = false;
            }
        }
    }
    // Durées figées au départ, au prorata du chemin restant (inversion en cours de route sans à-coup).
    property int dureeForme: dureeEtalement
    property int dureeContenu: Style.rapide
    property var formeBarre: null       // ShaderEffect du fond de barre (fullRepresentation)
    // Forme créée après le passage en barre (démarrage avec une fenêtre déjà agrandie) : recalée sur l'état.
    onFormeBarreChanged: if (formeBarre) formeBarre.progres = progresBarre
    property real departForme: 0        // point de départ de l'uniforme (inversion en cours de route)
    // Mesuré (écran 240 Hz) : les premières images après le déclenchement arrivent en retard (réveil du
    // rendu). L'animation attend donc 1 image « à vide » (forme encore immobile) avant de partir : ce
    // retard tombe hors du mouvement (~4 ms de délai).
    property int imagesAttente: 0
    property bool imagesBranchees: false
    function animerBarre() {
        if (barreLongue) {
            lireFondEcran();
        }
        progresBarre = progresEstime();      // avant l'arrêt (inversion en cours de route)
        flouActif = true;
        versBarre.stop();
        versPilule.stop();
        const fen = formeBarre ? formeBarre.Window.window : null;
        if (!fen) {
            lancerBarre();
            return;
        }
        if (!imagesBranchees) {
            imagesBranchees = true;
            fen.frameSwapped.connect(() => {
                if (root.imagesAttente > 0 && --root.imagesAttente === 0) {
                    Qt.callLater(root.lancerBarre);
                }
            });
        }
        imagesAttente = 1;
        secoursImages.restart();
        fen.requestUpdate();
        formeBarre.update();
    }
    // Secours si aucune image n'arrive (fenêtre cachée) : départ quand même.
    Timer {
        id: secoursImages
        interval: 60
        onTriggered: if (root.imagesAttente > 0) { root.imagesAttente = 0; root.lancerBarre(); }
    }
    // Progression de la forme au moment d'une inversion en cours de route, estimée d'après le temps écoulé.
    property real debutForme: 0
    property bool formeVersBarre: true
    // Valeur de la courbe partagée à t (Qt.easing n'existe pas en QML 6) : courbes Qt usuelles, sinon linéaire.
    function appliquerCourbe(c, t) {
        switch (c) {
        case Easing.InOutSine: return -(Math.cos(Math.PI * t) - 1) / 2;
        case Easing.InOutQuad: return t < 0.5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2;
        case Easing.InOutCubic: return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2;
        case Easing.InOutQuart: return t < 0.5 ? 8 * Math.pow(t, 4) : 1 - Math.pow(-2 * t + 2, 4) / 2;
        case Easing.OutQuad: return 1 - Math.pow(1 - t, 2);
        case Easing.OutCubic: return 1 - Math.pow(1 - t, 3);
        case Easing.OutQuart: return 1 - Math.pow(1 - t, 4);
        case Easing.OutBack: return 1 + 2.70158 * Math.pow(t - 1, 3) + 1.70158 * Math.pow(t - 1, 2);
        case Easing.OutElastic:   // amplitude 1, période 0,3 (défauts Qt)
            return (t <= 0 || t >= 1) ? t : Math.pow(2, -10 * t) * Math.sin((t - 0.075) * 2 * Math.PI / 0.3) + 1;
        case Easing.InOutElastic: {
            if (t <= 0 || t >= 1) return t;
            const u = 2 * t - 1, w = Math.sin((u - 0.1125) * 2 * Math.PI / 0.45);
            return u < 0 ? -0.5 * Math.pow(2, 10 * u) * w : Math.pow(2, -10 * u) * w * 0.5 + 1;
        }
        default: return t;
        }
    }
    function progresEstime() {
        const enCours = versBarre.running || versPilule.running;
        if (!enCours || debutForme === 0) {
            return progresBarre;
        }
        const t = Math.min(1, (Date.now() - debutForme) / Math.max(1, dureeForme));
        const e = appliquerCourbe(courbeForme, t);
        return formeVersBarre ? departForme + (1 - departForme) * e : departForme * (1 - e);
    }
    function lancerBarre() {
        secoursImages.stop();
        formeVersBarre = barreLongue;
        departForme = progresBarre;
        dureeForme = Math.max(1, Math.round(dureeEtalement * (barreLongue ? 1 - progresBarre : progresBarre)));
        dureeContenu = Math.max(1, Math.round(Style.rapide * contenuBarre));
        debutForme = Date.now();
        (barreLongue ? versBarre : versPilule).start();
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
    // Calques du flou créés pendant l'image d'attente (hors mouvement), supprimés une fois le contenu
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
    P5Support.DataSource {
        id: lecteurMouvement
        engine: "executable"
        onNewData: (source, data) => {
            const l = String(data["stdout"] || "").trim().split("\n");
            const d = parseInt(l[0]);
            const c = Easing[String(l[1] || "").trim()];
            if (d > 0) {
                root.dureeEtalement = d;
            }
            if (typeof c === "number") {
                root.courbeForme = c;
            }
            disconnectSource(source);
        }
    }
    function lireMouvement() {
        lecteurMouvement.connectSource("k=$(command -v kreadconfig6 || echo kreadconfig5); "
            + "$k --file kwinrc --group Effect-entraille_agrandir --key Duree --default 300; "
            + "$k --file kwinrc --group Effect-entraille_agrandir --key Courbe --default InOutCubic");
    }
    function lireFondEcran() {
        if (!Style.fondAquarelle) {
            return;
        }
        lecteurFond.connectSource("bash '" + String(Qt.resolvedUrl("../code/fond-ecran.sh")).replace("file://", "") + "'");
    }
    onConteneurMenuChanged: {
        if (conteneurMenu && conteneurMenu.applet) {
            appletMenu = conteneurMenu.applet;
            deplacer(appletMenu, porteMenu);
            brouiller(porteMenu);
        }
    }
    // Fenêtre agrandie ou restaurée : la barre s'étend ou redevient pilule aussitôt, en même temps que
    // l'étirement de la fenêtre (même durée, même courbe).
    Timer {
        id: tiroir
        interval: 200
        onTriggered: root.barreLongue = root.fenetreAgrandie
    }
    onFenetreAgrandieChanged: {
        if (fenetreAgrandie) {
            tiroir.stop();
            barreLongue = true;
        } else {
            tiroir.stop();
            barreLongue = false;
        }
    }
    // Barre longue : icônes de la zone de notification réaffichées à droite (comme la barre MacTahoe), leurs
    // fenêtres rattachées à la zone elle-même ; pilule seule : zone cachée de nouveau.
    property var conteneurTray: null
    property real largeurGroupeDroite: 0
    onLargeurGroupeDroiteChanged: if (conteneurTray) conteneurTray.Layout.rightMargin = largeurGroupeDroite + 24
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
    // déclenchement, pendant l'image d'attente.
    onBarreLongueChanged: {
        appliquerBarre();
        animerBarre();
    }
    function appliquerBarre() {
        if (!conteneurTray) {
            return;
        }
        // Zone de notification toujours dans la mise en page (invisible et inerte en pilule) : plus aucune
        // remise en page au dévoilement du contenu (mesuré : à-coup de ~20 ms à l'entrée du contenu).
        conteneurTray.visible = true;
        // Place libérée à droite pour le Centre de contrôle et l'heure (ordre de macOS).
        conteneurTray.Layout.rightMargin = largeurGroupeDroite + 24;
        const f = fenetreWidgets();
        if (f && barreLongue && zoneNotifItem) {
            f.visualParent = zoneNotifItem;
        }
    }
    // Barre laissée en masquage automatique par l'ancien tiroir : remise toujours visible au démarrage.
    Component.onCompleted: {
        Qt.callLater(montrerIlot);
        lireMouvement();
        lireFondEcran();
        tiroir.restart();
        const script = "panels().forEach(function (p) { if (p.widgets(\"org.entraille.ilot\").length && p.hiding != \"none\") p.hiding = \"none\"; });";
        commandes.connectSource("$(command -v qdbus-qt6 || command -v qdbus6 || echo qdbus) org.kde.plasmashell "
                                + "/PlasmaShell org.kde.PlasmaShell.evaluateScript '" + script + "'");
    }

    // --- Heure, batterie ----------------------------------------------------------
    property date maintenant: new Date()
    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.maintenant = new Date()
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
    property Item pilule: null            // pilule du panneau : ancre des menus (sa fenêtre reste ouverte)
    property string survolAppli: ""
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
        // Menus et fenêtres s'ouvrent sous la pilule du panneau : l'îlot déplié se replie aussitôt.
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
        // Au démarrage, les lignes reçues sont l'historique : pas d'affichage.
        if (!pret) {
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
            if (survolFenetre.hovered) {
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
    readonly property bool nuitActive: !Luminosite.NightLightInhibitor.inhibited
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
        if (fenetre.visible) {
            return;
        }
        const e = ecranDuPanneau();
        if (e) {
            fenetre.screen = e;
        }
        fenetre.visible = true;
    }
    function deplier() {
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
            page = "reglages";
        } else if (page === "musique") {
            replier();
        } else if (page !== "") {
            page = "";
        } else {
            replier();
        }
    }
    function replier() {
        page = "";
        root.deplie = false;
        masquage.restart();
    }
    Timer {
        id: ouverture
        interval: root.delaiOuverture
        onTriggered: root.deplier()
    }
    // Hub et sous-pages : sortie de souris tolérée plus longtemps (on vise souvent un peu large).
    readonly property int delaiFermetureHub: 1200
    Timer {
        id: attenteMotDePasse
        interval: 60000             // la fenêtre de mot de passe de KDE ne referme pas l'îlot pendant 1 min
    }
    Timer {
        id: fermeture
        interval: root.page !== "" ? root.delaiFermetureHub : root.delaiFermeture
        onTriggered: {
            if (survolFenetre.hovered) {
                return;                 // la sortie de la souris relancera le minuteur
            }
            if (root.curseurAppuye || attenteMotDePasse.running) {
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
                return;
            }
            // Fenêtre de l'îlot affichée en permanence : c'est la barre elle-même.
        }
    }
    // Barre étendue ou en transition : la fenêtre de l'îlot prend toute la largeur de l'écran (une seule
    // barre qui change de forme). relaisPilule : la fenêtre ne se resserre qu'un instant après le retour.
    readonly property real hauteurBarre: root.Window.window ? root.Window.window.height : 36
    readonly property real largeurBarre: root.Window.window ? root.Window.window.width : 2048
    // Suit la forme elle-même (progres > 0) et non le seul état des animations : celles-ci ne partent qu'une
    // image après le changement d'état (sinon la fenêtre se resserrait 2 images en pleine barre au retour).
    readonly property bool panneauActif: barreLongue || fondBarre.progres > 0 || versBarre.running || versPilule.running || relaisPilule.running
    Timer {
        id: relaisPilule
        interval: 150
    }
    property bool curseurAppuye: false     // un curseur (volume, luminosité) est en cours de glissé

    // Contenu replié (loupe, heure, Bluetooth, Wi-Fi, pile), partagé par la pilule du panneau et la fenêtre.
    // Heure centrée, comme l'horloge commune de la pilule et de la barre étendue (horlogeCommune) : mêmes
    // police et position, aucun saut quand l'îlot se déplie. avecHeure faux : l'horloge commune s'en charge.
    component Replie: Item {
        property bool avecHeure: true
        Text {
            visible: parent.avecHeure
            anchors.centerIn: parent
            text: Qt.formatTime(root.maintenant, "HH:mm")
            color: root.texte
            font.pixelSize: Style.corps
            font.weight: Font.DemiBold
        }
        // À gauche : loupe (Spotlight). Ouvre le lanceur de la barre (touche Windows) : entraille-lanceur
        // s'il est installé, sinon le menu des applications de KDE.
        Kirigami.Icon {
            anchors.left: parent.left
            anchors.leftMargin: root.margeInterieure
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
        // Musique : note, éclairée pendant une lecture ; clic = page « musique » de l'îlot.
        Kirigami.Icon {
            x: root.margeInterieure + 15 + 14
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            source: "audio-x-generic-symbolic"
            isMask: true
            color: survolNote.hovered || root.musiqueEnCours ? root.texte : root.texteDoux
            HoverHandler {
                id: survolNote
            }
            TapHandler {
                margin: 6
                gesturePolicy: TapHandler.ReleaseWithinBounds
                onTapped: root.ouvrirMusique()
            }
        }
        // À droite : Bluetooth, Wi-Fi (icône de la connexion : force du signal, filaire ou déconnecté), pile
        // sans pourcentage.
        Row {
            anchors.right: parent.right
            anchors.rightMargin: root.margeInterieure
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
                width: Math.max(parent.height, parent.width * root.activiteValeur)
                height: parent.height
                radius: parent.radius
                color: root.texte
                Behavior on width {
                    NumberAnimation {
                        duration: Style.rapide
                        easing.type: Easing.OutQuad
                    }
                }
            }
        }
        Text {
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
        Text {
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
            Text {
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

    // Petit bouton rond à icône (survol éclairci), nom en infobulle d'îlot.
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
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: margeDroite
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        Rond {
            id: rondTexte
            anchors.verticalCenter: parent.verticalCenter
            width: Style.rondPetit
            height: Style.rondPetit
            icone: parent.icone
            actif: parent.actif
            teinte: parent.teinte
            enabled: false
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - rondTexte.width - parent.spacing
            Text {
                width: parent.width
                text: parent.parent.titre
                color: root.texte
                font.pixelSize: Style.corps
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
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
            Text {
                width: parent.width
                text: ligne.titre
                color: root.texte
                font.pixelSize: Style.corps
                elide: Text.ElideRight
            }
            Text {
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
            Layout.preferredWidth: 18
            Layout.preferredHeight: 18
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
        Text {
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
        spacing: 14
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
                    Layout.preferredWidth: 18
                    Layout.preferredHeight: 18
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
                Text {
                    Layout.preferredWidth: 38
                    horizontalAlignment: Text.AlignRight
                    text: (ligneLum.maxBrightness > 0 ? Math.round(100 * ligneLum.brightness / ligneLum.maxBrightness) : 0) + " %"
                    color: root.texteDoux
                    font.pixelSize: Style.corps
                }
            }
        }
    }

    // --- Pilule dans le panneau -------------------------------------------------
    fullRepresentation: Item {
        id: zone
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumWidth: root.largeurRepliee
        // Décalage de la zone dans la barre (menu global à gauche) : la pilule se centre sur l'écran, comme la
        // fenêtre de l'îlot déplié (ancrée au centre), et non sur la place qui reste à l'îlot.
        property real decalage: 0
        property real decalageY: 0
        function recentrer() {
            const p = zone.mapToItem(null, 0, 0);
            decalage = p.x;
            decalageY = p.y;
        }
        onXChanged: Qt.callLater(recentrer)
        onWidthChanged: Qt.callLater(recentrer)
        Component.onCompleted: Qt.callLater(recentrer)
        Timer {
            // Le réagencement de la barre ne déplace pas toujours la zone elle-même (parent décalé) : filet.
            running: true
            repeat: true
            interval: 2000
            onTriggered: zone.recentrer()
        }

        // Barre unique : forme, pilule, contenu de la barre étendue (zone de notification, menu global,
        // date, heure) sont tous dans la fenêtre de l'îlot. Cette zone ne fait que réserver la place dans la
        // barre du panneau (36 px en haut de l'écran).
    }

    // --- Îlot déplié : fenêtre « layer shell » collée en haut, centrée, au-dessus de la pilule ----
    Window {
        id: fenetre
        visible: false
        color: "transparent"
        flags: Qt.FramelessWindowHint
        // Taille fixe pendant toute l'animation (enveloppe : ancienne taille, nouvelle taille, dépassement du
        // rebond), réduite à la taille visée une fois l'animation finie : un redimensionnement de la surface à
        // chaque image fait saccader. Hors animation, la fenêtre colle à l'îlot (la partie transparente
        // bloquerait les clics sur les fenêtres en dessous).
        readonly property real largeurVisee: root.deplie ? root.largeurOuverte : root.notifActive ? root.largeurDepliee : root.largeurCible
        readonly property real hauteurVisee: root.deplie ? root.hauteurOuverte : root.notifActive ? root.hauteurNotif : root.hauteurPilule
        property real largeurEnveloppe: largeurVisee
        property real hauteurEnveloppe: hauteurVisee
        function elargir() {
            // Rebond OutBack (overshoot 1) : dépasse d'environ 10 % de l'écart ; marge de 15 %.
            largeurEnveloppe = Math.max(largeurEnveloppe, largeurVisee, grande.width) + 0.15 * Math.abs(largeurVisee - grande.width);
            hauteurEnveloppe = Math.max(hauteurEnveloppe, hauteurVisee, grande.height) + 0.15 * Math.abs(hauteurVisee - grande.height);
            ajustement.restart();
        }
        onLargeurViseeChanged: elargir()
        onHauteurViseeChanged: elargir()
        Timer {
            id: ajustement
            interval: root.dureeRessort + 40
            onTriggered: {
                fenetre.largeurEnveloppe = fenetre.largeurVisee;
                fenetre.hauteurEnveloppe = fenetre.hauteurVisee;
            }
        }
        // Marge de l'ombre (Style.margeOmbre) autour de la forme, en bas et sur les côtés : ces quelques px
        // transparents captent les clics (aucune zone cliquable réglable depuis QML).
        // Barre étendue (ou en transition) : toute la largeur de l'écran ; une fois la barre posée, hauteur
        // ramenée à celle de la barre (rien ne déborde sur les fenêtres agrandies).
        // Forme réellement étendue (progres = 1) : sinon la fenêtre passait 2 images à 36 px au départ, ombre coupée.
        readonly property bool barreEtablie: root.barreLongue && fondBarre.progres >= 1 && !versBarre.running
                                             && !root.deplie && !root.notifActive
        // Taille fixe (toute la largeur × hauteur de la barre) entre pilule et barre étendue : chaque redimensionnement
        // d'une fenêtre « layer shell » pouvait afficher 1-2 images fausses (KWin applique la taille puis recentre ;
        // mesuré : ligne en fin d'extension, barre redessinée après le retour). Seul l'îlot déplié ou une notification
        // l'agrandit, vers le bas (le bord haut et la position ne bougent pas).
        readonly property real hauteurDepliee: Math.ceil(root.ecartHaut + hauteurEnveloppe) + 4 + Style.margeOmbre
        readonly property bool agrandie: hauteurEnveloppe > root.hauteurPilule + 1
        width: root.largeurBarre
        height: agrandie ? Math.max(root.hauteurBarre, hauteurDepliee) : root.hauteurBarre

        LayerShell.Window.scope: "entraille-ilot"
        // Couche Overlay : au-dessus des bulles de notification de KDE (invisibles) placées sous l'îlot.
        LayerShell.Window.layer: LayerShell.Window.LayerOverlay
        LayerShell.Window.anchors: LayerShell.Window.AnchorTop
        LayerShell.Window.exclusionZone: -1
        // Clavier (Échap) seulement dans le hub, ouvert par un clic : le simple survol ne vole pas le focus.
        LayerShell.Window.keyboardInteractivity: root.deplie && root.page !== "" ? LayerShell.Window.KeyboardInteractivityOnDemand
                                                             : LayerShell.Window.KeyboardInteractivityNone
        LayerShell.Window.activateOnShow: false

        // --- Barre unique : forme pilule ↔ barre étendue (shaders/barre.frag), contenu de la barre ----------
        // L'élément couvre toute la fenêtre ; seule l'uniforme « progres » bouge (0 = pilule, 1 = barre).
        ShaderEffect {
            id: fondBarre
            Component.onCompleted: root.formeBarre = fondBarre
            // Toujours affiché : il dessine la forme de l'îlot (pilule, déplié, notification) et son ombre portée,
            // puis la barre étendue ; l'ombre suit donc la forme dans tous ses états.
            width: fenetre.width
            height: fenetre.height
            property real progres: 0
            property real rayonPilule: grande.rayon * root.zoomAffiche
            property size taille: Qt.size(width, height)
            property real basBarre: root.hauteurBarre
            // Rectangle de la pilule (forme de l'îlot), zoom de survol compris.
            property rect pilule: Qt.rect(grande.x - grande.width * (root.zoomAffiche - 1) / 2,
                                          grande.y - grande.height * (root.zoomAffiche - 1) / 2,
                                          grande.width * root.zoomAffiche, grande.height * root.zoomAffiche)
            property real ombre: Style.ombrePilule ? 1 : 0
            // Portée de l'ombre : courte (3 px) en pilule, la fenêtre s'arrêtant au bas de la barre ; longue déplié.
            property real portee: fenetre.agrandie ? 7 : 2
            property color couleur: Style.fondAquarelle ? Style.fondVoile : Style.fond
            property real avecFond: Style.fondAquarelle && imageFond.status === Image.Ready ? 1 : 0
            property var source: textureFond
            property real colle: Style.ilotColle ? 1 : 0
            property real oreille: Style.oreilleEncoche
            fragmentShader: Qt.resolvedUrl("../shaders/barre.frag.qsb")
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
            onWidthChanged: root.largeurGroupeDroite = width
            Component.onCompleted: root.largeurGroupeDroite = width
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
                        root.deplier();
                        root.page = "reglages";
                    }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: {
                    const d = root.maintenant.toLocaleDateString(Qt.locale(), "ddd d MMM");
                    return d.charAt(0).toUpperCase() + d.slice(1);
                }
                color: root.texte
                font.pixelSize: Style.corps
                font.weight: Font.Medium
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.deplier()
                }
            }
        }

        Forme {
            id: grande
            width: root.deplie ? root.largeurOuverte : root.notifActive ? root.largeurDepliee : root.largeurCible
            height: root.deplie ? root.hauteurOuverte : root.notifActive ? root.hauteurNotif : root.hauteurPilule
            x: Math.round((fenetre.width - width) / 2)
            y: root.ecartHaut
            rayon: root.deplie || root.notifActive ? root.rayonDeplie : root.hauteurPilule / 2
            // Pendant la barre étendue et ses transitions, la forme est dessinée par fondBarre (même surface).
            // Fond dessiné par fondBarre (avec l'ombre). Déplié ou notification : la forme se peint aussi, par-dessus
            // la barre étendue si elle est là (sinon les deux coïncident).
            couleur: root.deplie || root.notifActive ? root.noir : "transparent"
            bord: root.deplie || root.notifActive ? Style.contour : "transparent"
            clip: true                  // pages en glissement : rien ne dépasse de l'îlot
            scale: root.zoomAffiche     // léger zoom au survol de la pilule (zoomPilule)
            Behavior on width {
                NumberAnimation {
                    duration: root.dureeRessort
                    easing.type: root.deplie || root.notifActive ? Easing.OutBack : Easing.OutQuint
                    easing.overshoot: 1.0
                }
            }
            Behavior on height {
                NumberAnimation {
                    duration: root.dureeRessort
                    easing.type: root.deplie || root.notifActive ? Easing.OutBack : Easing.OutQuint
                    easing.overshoot: 1.0
                }
            }
            Behavior on rayon {
                NumberAnimation {
                    duration: root.dureeRessort
                    easing.type: Easing.OutQuint
                }
            }

            // Échap (dans le hub) : remonte d'un niveau (sous-page → hub → îlot).
            Item {
                focus: true
                Keys.onEscapePressed: root.retour()
            }

            HoverHandler {
                id: survolFenetre
                onHoveredChanged: {
                    root.survolPilule = hovered;     // zoom de la pilule (fenêtre de l'îlot)
                    if (root.notifActive) {
                        return;
                    }
                    hovered ? fermeture.stop() : fermeture.restart();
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
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        Layout.alignment: Qt.AlignVCenter
                        source: root.notifIcone
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            Layout.fillWidth: true
                            text: root.notifApp
                            color: root.texteDoux
                            font.pixelSize: Style.legende
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.notifTitre
                            color: root.texte
                            font.pixelSize: Style.corps
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: root.notifTexte
                            color: root.texteDoux
                            font.pixelSize: Style.corps
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }
                }
                TapHandler {
                    onTapped: root.ouvrirNotification()
                }
            }

            // Clic sur la pilule (fenêtre de l'îlot) : déplie l'accueil.
            TapHandler {
                enabled: !root.deplie && !root.notifActive
                onTapped: {
                    root.page = "";
                    root.deplier();
                }
            }
            // Contenu replié : s'efface dès que l'îlot grandit ou pendant une activité.
            // Contenu de la pilule : absorbé par la barre étendue, rendu au retour (versBarre / versPilule).
            Item {
                id: contenuPilule
                Component.onCompleted: root.pilule = contenuPilule
                width: parent.width
                height: root.hauteurPilule
                Replie {
                    anchors.fill: parent
                    avecHeure: false        // horlogeCommune, qui reste affichée en barre étendue
                    opacity: root.deplie || root.notifActive || root.activite !== "" ? 0 : 1
                    Behavior on opacity {
                        NumberAnimation {
                            duration: Style.rapide
                        }
                    }
                }
            }
            // Horloge commune : la même en pilule et en barre étendue, au centre de l'écran ; ne bouge ni ne
            // s'efface pendant l'étalement. Cachée pendant une activité, l'îlot déplié ou une notification.
            Text {
                id: horlogeCommune
                x: Math.round((parent.width - width) / 2)
                y: Math.round((root.hauteurPilule - height) / 2)
                text: Qt.formatTime(root.maintenant, "HH:mm")
                color: root.texte
                font.pixelSize: Style.corps
                font.weight: Font.DemiBold
                opacity: root.deplie || root.notifActive || root.activite !== "" ? 0 : 1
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

            // Contenu déplié : largeur fixe (pas de réagencement pendant l'animation), fondu en entrée.
            Item {
                anchors.fill: parent
                clip: true
                visible: opacity > 0
                opacity: root.deplie && root.page === "" ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: root.deplie && root.page === "" ? Style.fondu : Style.rapide
                        easing.type: Easing.InQuad
                    }
                }
                transform: Translate {
                    x: root.deplie ? (0 - root.niveau) * root.glissement : 0
                    Behavior on x {
                        NumberAnimation {
                            duration: Style.ressort
                            easing.type: Easing.OutQuint
                        }
                    }
                }

                ColumnLayout {
                    id: contenu
                    x: root.margeDepliee
                    y: root.margeDepliee
                    width: root.largeurDepliee - 2 * root.margeDepliee
                    spacing: 14

                    // Heure et date à gauche ; batterie et réseau à droite.
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12
                        ColumnLayout {
                            spacing: 0
                            Text {
                                text: Qt.formatTime(root.maintenant, "HH:mm")
                                color: root.texte
                                font.pixelSize: Style.heure
                                font.weight: Font.Light
                            }
                            Text {
                                text: {
                                    const d = root.maintenant.toLocaleDateString(Qt.locale(), "dddd d MMMM");
                                    return d.charAt(0).toUpperCase() + d.slice(1);
                                }
                                color: root.texteDoux
                                font.pixelSize: Style.corps
                            }
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        ColumnLayout {
                            Layout.alignment: Qt.AlignTop | Qt.AlignRight
                            Layout.maximumWidth: 180
                            spacing: 6
                            RowLayout {
                                visible: root.aBatterie
                                Layout.alignment: Qt.AlignRight
                                spacing: 6
                                Text {
                                    text: root.pourcentage + " %" + (root.enCharge ? " · en charge" : "")
                                    color: root.texte
                                    font.pixelSize: Style.corps
                                }
                                Pile {
                                    pourcentage: root.pourcentage
                                    enCharge: root.enCharge
                                    trait: root.texteDoux
                                    plein: root.texte
                                    vert: root.vert
                                    rouge: root.rouge
                                }
                            }
                            RowLayout {
                                Layout.alignment: Qt.AlignRight
                                Layout.maximumWidth: 180
                                spacing: 6
                                Text {
                                    Layout.maximumWidth: 152
                                    text: root.nomReseau
                                    color: root.texteDoux
                                    font.pixelSize: Style.corps
                                    elide: Text.ElideRight
                                }
                                Kirigami.Icon {
                                    Layout.preferredWidth: 16
                                    Layout.preferredHeight: 16
                                    source: iconeReseau.connectionIcon
                                    isMask: true
                                    color: root.texteDoux
                                }
                            }
                        }
                        // Centre de contrôle (hub de réglages) : rond bleu bien visible, en haut à droite.
                        Rond {
                            Layout.alignment: Qt.AlignTop
                            width: Style.rondMoyen
                            height: Style.rondMoyen
                            icone: "adjustlevels-symbolic"
                            actif: true
                            onActive: root.page = "reglages"
                        }
                    }

                    // Volume : icône (clic = muet), curseur, pourcentage.
                    LigneVolume {
                        Layout.fillWidth: true
                    }

                    // Applis en arrière-plan : icônes, nom au survol.
                    RowLayout {
                        Layout.fillWidth: true
                        visible: root.applisVisibles > 0
                        Layout.topMargin: 2
                        spacing: 6
                        Repeater {
                            id: applis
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
                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 28
                                Rectangle {
                                    anchors.fill: parent
                                    radius: Style.rayonBouton
                                    color: zoneAppli.containsMouse ? Style.survol : "transparent"
                                }
                                Kirigami.Icon {
                                    anchors.centerIn: parent
                                    width: 20
                                    height: 20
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
                                    onContainsMouseChanged: root.survolAppli = containsMouse
                                        ? (appli.model.itemType === "Plasmoid" && appli.model.applet ? appli.model.applet.plasmoid.title
                                           : (appli.model.ToolTipTitle || appli.model.Title || appli.model.display || "")) : ""
                                    onClicked: m => root.actionAppli(m.button, appli.model)
                                }
                            }
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        Text {
                            Layout.maximumWidth: 180
                            text: root.survolAppli
                            color: root.texteDoux
                            font.pixelSize: Style.corps
                            elide: Text.ElideRight
                        }
                    }

                    // Luminosité : un curseur par écran réglable.
                    LignesLuminosite {
                        Layout.fillWidth: true
                    }
                }
            }

            // Page « musique » : pochette, titre, artiste, précédent / lecture / suivant.
            Item {
                anchors.fill: parent
                clip: true
                visible: opacity > 0
                opacity: root.deplie && root.page === "musique" ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: root.deplie && root.page === "musique" ? Style.fondu : Style.rapide
                        easing.type: Easing.InQuad
                    }
                }
                RowLayout {
                    x: root.margeDepliee
                    y: root.margeDepliee
                    width: root.largeurDepliee - 2 * root.margeDepliee
                    height: 96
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
                        spacing: 4
                        Text {
                            Layout.fillWidth: true
                            text: root.lecteur && root.lecteur.track ? root.lecteur.track : "Aucune lecture en cours"
                            color: root.texte
                            font.pixelSize: Style.titre
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: root.lecteur ? (root.lecteur.artist || root.lecteur.identity || "") : ""
                            color: root.texteDoux
                            font.pixelSize: Style.corps
                            elide: Text.ElideRight
                        }
                        RowLayout {
                            Layout.topMargin: 6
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
                        }
                    }
                }
            }

            // Hub de réglages : même principe que le contenu déplié, sur sa propre largeur.
            Item {
                anchors.fill: parent
                clip: true
                visible: opacity > 0
                opacity: root.deplie && root.page === "reglages" ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: root.deplie && root.page === "reglages" ? Style.fondu : Style.rapide
                        easing.type: Easing.InQuad
                    }
                }
                transform: Translate {
                    x: root.deplie ? (1 - root.niveau) * root.glissement : 0
                    Behavior on x {
                        NumberAnimation {
                            duration: Style.ressort
                            easing.type: Easing.OutQuint
                        }
                    }
                }

                ColumnLayout {
                    id: hub
                    x: root.margeDepliee
                    y: root.margeDepliee
                    width: root.largeurHub - 2 * root.margeDepliee
                    spacing: 14

                    // En-tête : retour, titre.
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Bouton {
                            icone: "go-previous-symbolic"
                            nom: "Retour"
                            onActive: root.page = ""
                        }
                        Text {
                            Layout.fillWidth: true
                            text: "Réglages"
                            color: root.texte
                            font.pixelSize: Style.titre
                            font.weight: Font.DemiBold
                        }
                    }

                    // Grille façon centre de contrôle : 4 colonnes de cases de « cote » px.
                    GridLayout {
                        columns: 4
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
                                spacing: 22
                                Rond {
                                    icone: "network-wireless-symbolic"
                                    actif: root.wifiActif
                                    onActive: root.basculerWifi()
                                    avecDetails: true
                                    onDetails: root.page = "wifi"
                                }
                                Rond {
                                    icone: "network-bluetooth-symbolic"
                                    actif: root.bluetoothActif
                                    onActive: root.basculerBluetooth()
                                    avecDetails: true
                                    onDetails: root.page = "bluetooth"
                                }
                                Rond {
                                    icone: "network-flightmode-on-symbolic"
                                    actif: root.avionActif
                                    teinte: Style.orange
                                    onActive: root.basculerAvion()
                                }
                                Rond {
                                    icone: "battery-profile-powersave-symbolic"
                                    actif: root.economieActive
                                    teinte: Style.jaune
                                    onActive: root.basculerEconomie()
                                }
                            }
                        }

                        // Ne pas déranger (2 × 1).
                        Tuile {
                            largeurCases: 2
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

                        // Éclairage nocturne, recopie de l'écran (1 × 1).
                        Tuile {
                            cote: root.cote
                            ecart: root.ecart
                            onActive: Luminosite.NightLightInhibitor.toggleInhibition()
                            Rond {
                                anchors.centerIn: parent
                                icone: "redshift-status-on"
                                actif: root.nuitActive
                                teinte: Style.orange
                                onActive: Luminosite.NightLightInhibitor.toggleInhibition()
                            }
                        }
                        Tuile {
                            cote: root.cote
                            ecart: root.ecart
                            onActive: root.executer("qdbus-qt6 org.kde.kscreen.osdService /org/kde/kscreen/osdService org.kde.kscreen.osdService.showActionSelector")
                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: 26
                                height: 26
                                source: "preferences-desktop-display-randr-symbolic"
                                isMask: true
                                color: root.texte
                            }
                        }

                        // Sortie audio (2 × 1) : ouvre la liste des sorties.
                        Tuile {
                            largeurCases: 2
                            cote: root.cote
                            ecart: root.ecart
                            onActive: root.page = "audio"
                            Kirigami.Icon {
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                width: 14
                                height: 14
                                source: "go-next-symbolic"
                                isMask: true
                                color: root.texteDoux
                            }
                            TuileTexte {
                                margeDroite: 28
                                icone: "audio-speakers-symbolic"
                                actif: true
                                teinte: Style.controle
                                titre: "Sortie audio"
                                sousTitre: root.sortie ? (root.sortie.description || root.sortie.name) : "Aucune"
                            }
                        }

                        // Luminosité, volume : grands curseurs verticaux (1 × 2).
                        CurseurVertical {
                            cote: root.cote
                            ecart: root.ecart
                            icone: "display-brightness-symbolic"
                            valeur: root.ecranValeur
                            enabled: root.ecranMax > 0
                            onAppuyeChanged: root.curseurAppuye = appuye
                            onDeplace: v => luminosite.setBrightness(root.ecranNom, Math.max(1, Math.round(v * root.ecranMax)))
                        }
                        CurseurVertical {
                            cote: root.cote
                            ecart: root.ecart
                            icone: root.iconeVolume
                            valeur: root.muet ? 0 : root.volume
                            onAppuyeChanged: root.curseurAppuye = appuye
                            onDeplace: v => root.reglerVolume(v)
                        }

                        // Batterie, réglages système (1 × 1).
                        Tuile {
                            cote: root.cote
                            ecart: root.ecart
                            Column {
                                anchors.centerIn: parent
                                spacing: 6
                                Pile {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    pourcentage: root.pourcentage
                                    enCharge: root.enCharge
                                    trait: root.texteDoux
                                    plein: root.texte
                                    vert: root.vert
                                    rouge: root.rouge
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: root.pourcentage + " %"
                                    color: root.texte
                                    font.pixelSize: Style.corps
                                }
                            }
                        }
                        Tuile {
                            cote: root.cote
                            ecart: root.ecart
                            onActive: root.executer("systemsettings")
                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: 26
                                height: 26
                                source: "configure"
                                isMask: true
                                color: root.texte
                            }
                        }

                        // Plus (4 × 1) : autres widgets de KDE (presse-papiers, périphériques, météo, clavier…),
                        // ouverts sous l'îlot. Défile s'ils sont nombreux.
                        Tuile {
                            largeurCases: 4
                            cote: root.cote
                            ecart: root.ecart
                            visible: rangeePlus.width > 0
                            Flickable {
                                id: defilePlus
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                contentWidth: rangeePlus.width
                                interactive: contentWidth > width
                                clip: true
                                // Molette verticale → défilement horizontal.
                                WheelHandler {
                                    onWheel: e => defilePlus.contentX = Math.max(0, Math.min(defilePlus.contentWidth - defilePlus.width,
                                                                                             defilePlus.contentX - e.angleDelta.y / 2))
                                }
                                Row {
                                    id: rangeePlus
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 4
                                    Repeater {
                                        model: root.zoneNotif ? root.zoneNotif.systemTrayModel : null
                                        delegate: Item {
                                            id: widget
                                            required property var model
                                            visible: root.widgetUtile(model) && model.effectiveStatus !== PlasmaCore.Types.HiddenStatus
                                            width: 60
                                            height: 60
                                            Rond {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                width: Style.rondMoyen
                                                height: Style.rondMoyen
                                                icone: widget.model.applet ? widget.model.applet.plasmoid.icon : ""
                                                onActive: root.ouvrirWidget(widget.model.applet)
                                            }
                                            Text {
                                                anchors.bottom: parent.bottom
                                                width: parent.width
                                                horizontalAlignment: Text.AlignHCenter
                                                text: widget.model.applet ? widget.model.applet.plasmoid.title : ""
                                                color: root.texteDoux
                                                font.pixelSize: Style.legende
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Sous-pages du hub : réseaux Wi-Fi, appareils Bluetooth, sorties audio.
            Item {
                anchors.fill: parent
                clip: true
                visible: opacity > 0
                opacity: root.deplie && root.sousPage ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: root.deplie && root.sousPage ? Style.fondu : Style.rapide
                        easing.type: Easing.InQuad
                    }
                }
                transform: Translate {
                    x: root.deplie ? (2 - root.niveau) * root.glissement : 0
                    Behavior on x {
                        NumberAnimation {
                            duration: Style.ressort
                            easing.type: Easing.OutQuint
                        }
                    }
                }

                ColumnLayout {
                    id: sousPageContenu
                    x: root.margeDepliee
                    y: root.margeDepliee
                    width: root.largeurHub - 2 * root.margeDepliee
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Bouton {
                            icone: "go-previous-symbolic"
                            nom: "Retour"
                            onActive: root.page = "reglages"
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.page === "wifi" ? "Wi-Fi" : root.page === "bluetooth" ? "Bluetooth" : "Sortie audio"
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

                    // Liste vide ou bascule coupée.
                    Text {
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
                    root.conteneurMenu = enfant;    // menu global : dévoilé avec le contenu de la barre
                }
                if (nom === "org.entraille.ilot") {
                    enfant.z = -1;      // fond de la barre longue sous le menu global
                }
                if (nom === "org.kde.plasma.systemtray") {
                    root.zoneNotif = enfant.applet.plasmoid;
                    root.zoneNotifItem = enfant.applet;
                    root.conteneurTray = enfant;
                    continue;           // gardée dans la mise en page, cachée par son opacité (brouiller)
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
    Component.onDestruction: {
        fondMasque = false;
        if (zoneNotifItem && conteneurTray) {
            zoneNotifItem.parent = conteneurTray;
        }
        if (appletMenu && conteneurMenu) {
            appletMenu.parent = conteneurMenu;
        }
        for (const item of [conteneurTray, conteneurMenu]) {
            if (item) {
                item.layer.enabled = false;
                item.opacity = 1;
                item.enabled = true;
            }
        }
        if (conteneurTray) {
            conteneurTray.Layout.rightMargin = 0;
        }
        for (const item of fondsMasques) {
            if (item) {
                item.opacity = 1;
                item.visible = true;
            }
        }
    }
}
