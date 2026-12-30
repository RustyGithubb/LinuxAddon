/*
 * Entraille Dock : gestionnaire de tâches avec zoom au survol façon macOS.
 *
 * Le panneau qui l'accueille est plus haut que le dock : la partie haute reste transparente
 * et sert de place aux icônes agrandies et au nom de l'appli survolée. Le fond du dock est
 * dessiné ici, le fond du panneau Plasma est masqué (voir masquerFondPanneau).
 *
 * Comme sur macOS, le point survolé reste toujours exactement sous la souris : les icônes
 * sont placées à la main (pas de Row), la rangée s'étend autour du curseur.
 */
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import org.kde.pipewire as PipeWire

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.constraintHints: Plasmoid.CanFillArea

    // --- Réglages ---------------------------------------------------------
    readonly property real zoom: Plasmoid.configuration.zoom   // taille max / taille au repos
    // Taille du dock (1 = 100 %) : icônes, marge, écart, arrondi et point suivent ensemble. La hauteur du panneau,
    // dont dépend la taille des icônes, est calculée par install.sh avec la même échelle.
    readonly property real echelle: @@taille_dock@@ / 100
    readonly property int pad: Math.round(@@pad_dock@@ * echelle)      // marge entre le fond et les icônes
    readonly property int ecart: Math.round(@@ecart_dock@@ * echelle)  // espace entre deux icônes
    readonly property int marge: @@marge_dock@@        // espace sous le dock
    // Valeurs entre doubles arobases (ici et plus bas) : variables du thème (module entraille-variables), écrites par install.sh.
    readonly property int rayon: Math.round(@@rayon_popup@@ * echelle)   // arrondi du fond
    readonly property int hauteurEtiquette: @@etiquette_dock@@   // place en haut pour le nom de l'appli survolée
    readonly property real tempsSuivi: @@temps_suivi_dock@@      // s : temps pour que le zoom rejoigne la souris (plus haut = plus doux)
    readonly property real tempsApparition: @@temps_apparition_dock@@ // s : montée / descente du zoom à l'entrée / sortie
    readonly property real largeurVague: @@vague_dock@@     // étendue du zoom sur les voisines, en tailles d'icône
    readonly property real tempsOrdre: @@temps_ordre_dock@@      // s : glissement des icônes qui s'écartent pendant un déplacement
    // ----------------------------------------------------------------------

    // Taille d'une icône au repos : l'icône zoomée et l'étiquette doivent tenir dans le panneau.
    readonly property real base: Math.max(16, (height - marge - pad - hauteurEtiquette) / zoom)
    readonly property real pas: base + ecart                     // distance entre deux icônes au repos
    readonly property real sigma: base * largeurVague            // étendue du zoom autour de la souris
    readonly property real inv2Sigma2: 1 / (2 * sigma * sigma)
    readonly property int nombre: tasksModel.count
    // Emplacements affichés : les icônes, plus une place vide pendant un dépôt venu de l'extérieur.
    readonly property int nbEmplacements: nombre + (depotIndex >= 0 ? 1 : 0)
    readonly property real largeurRepos: largeurPour(nbEmplacements)
    readonly property real gaucheRepos: (width - largeurRepos) / 2
    // Élargissement maximal d'un côté (souris sur une icône du bord) : réservé pour que le panneau
    // ne change jamais de taille pendant le zoom.
    readonly property real reserveCote: {
        let somme = 0;
        for (let k = 0; k <= nombre; k++) {
            somme += Math.exp(-(k * pas) * (k * pas) * inv2Sigma2);
        }
        return base * (zoom - 1) * somme;
    }

    // Souris, en coordonnées de la rangée « au repos ».
    property real sourisCible: 0    // position réelle
    property real sourisLisse: 0    // position suivie par le zoom (rejoint sourisCible en douceur)
    property bool dedans: false     // souris sur le dock
    property int indexSurvol: -1    // icône sous la souris (pour l'étiquette)
    property real intensite: 0      // 0 = repos, 1 = zoom complet
    property real vitesseSouris: 0  // vitesses internes du lissage
    property real vitesseIntensite: 0
    // Glisser-déposer.
    property int glisseIndex: -1    // icône en cours de déplacement (-1 : aucune)
    property int cibleIndex: -1     // emplacement visé par l'icône déplacée
    property real glisseX: 0        // position du curseur pendant le déplacement
    property int depotIndex: -1     // emplacement visé par une appli glissée depuis l'extérieur
    // Changement d'ordre : on ne lisse pas les positions (le zoom resterait en retard), seulement
    // le saut provoqué par le nouvel ordre. Chaque icône et chaque bord du fond reçoit un décalage
    // qui se résorbe en douceur ; le fond et les icônes suivent ainsi exactement le même mouvement.
    property bool animOrdre: false  // des décalages sont en cours de résorption
    property var posAff: []         // dernières positions affichées, par icône
    property var offAff: []         // décalages / vitesses, par icône
    property var velAff: []
    property var bords: ({ g: 0, d: 0, offG: 0, offD: 0, velG: 0, velD: 0 })   // bords du fond
    property string ordrePrec: ""
    // Résultat du calcul, écrit une fois par image : positions (xs), tailles (ts), bord gauche et largeur.
    property var disposition: ({ xs: [], ts: [], gauche: 0, largeur: 0 })

    Layout.fillHeight: true
    // + pas : place pour l'emplacement vide d'un dépôt.
    Layout.preferredWidth: largeurPour(nombre) + pas + 2 * pad + 2 * reserveCote + 16
    Layout.minimumWidth: Layout.preferredWidth

    TaskManager.VirtualDesktopInfo { id: virtualDesktopInfo }
    TaskManager.ActivityInfo { id: activityInfo }

    TaskManager.TasksModel {
        id: tasksModel
        virtualDesktop: virtualDesktopInfo.currentDesktop
        screenGeometry: Plasmoid.containment.screenGeometry
        activity: activityInfo.currentActivity
        filterByVirtualDesktop: true
        filterByScreen: false
        filterByActivity: true
        groupMode: TaskManager.TasksModel.GroupApplications
        groupInline: false
        separateLaunchers: false
        hideActivatedLaunchers: true
        launchInPlace: true
        sortMode: TaskManager.TasksModel.SortManual
        onLauncherListChanged: Plasmoid.configuration.launchers = launcherList
        Component.onCompleted: {
            launcherList = Plasmoid.configuration.launchers;
            // Les fenêtres déjà ouvertes ont été chargées avant la liste des applis épinglées et ne
            // rejoindraient leur place qu'au prochain changement de leurs données (saut visible au
            // lancement d'une appli). Couper / rétablir launchInPlace force un retri complet.
            launchInPlace = false;
            launchInPlace = true;
        }
    }

    // --- Calcul de la disposition ------------------------------------------
    // Tailles : courbe en cloche autour de la souris. Positions : icônes mises bout à bout, puis la
    // rangée est décalée pour que le point survolé (en coordonnées « repos ») reste sous la souris.
    function largeurPour(m) {
        return m * base + Math.max(0, m - 1) * ecart;
    }

    // Ordre d'affichage des icônes : l'icône déplacée est mise à l'emplacement visé ;
    // -1 = emplacement vide (dépôt venu de l'extérieur).
    function ordre() {
        const o = [];
        for (let i = 0; i < nombre; i++) {
            if (i !== glisseIndex) {
                o.push(i);
            }
        }
        if (glisseIndex >= 0) {
            o.splice(cibleIndex, 0, glisseIndex);
        } else if (depotIndex >= 0) {
            o.splice(depotIndex, 0, -1);
        }
        return o;
    }

    // Emplacement le plus proche de la position x (coordonnées du widget), parmi m emplacements.
    function emplacement(x, m) {
        const c = x - (width - largeurPour(m)) / 2;
        return Math.max(0, Math.min(m - 1, Math.round((c - base / 2) / pas)));
    }

    function calculer(dt) {
        const n = nombre;
        const o = ordre();
        const m = o.length;
        const c = sourisLisse;
        const xs = new Array(n);
        const ts = new Array(n);
        let L = 0;
        let z = c;              // position du point survolé dans la rangée zoomée
        let trouve = c < 0;     // à gauche de la première icône : aucun décalage
        for (let s = 0; s < m; s++) {
            const d = c - (s * pas + base / 2);
            const t = base * (1 + (zoom - 1) * intensite * Math.exp(-d * d * inv2Sigma2));
            if (o[s] >= 0) {
                ts[o[s]] = t;
                xs[o[s]] = L;
            }
            if (!trouve) {
                const local = c - s * pas;
                if (local <= base) {                          // sur l'icône
                    z = L + local / base * t;
                    trouve = true;
                } else if (local <= pas || s === m - 1) {     // dans l'écart, ou après la dernière
                    z = L + t + (local - base);
                    trouve = true;
                }
            }
            L += t + (s < m - 1 ? ecart : 0);
        }
        const gauche = gaucheRepos + c - z;
        for (let i = 0; i < n; i++) {
            xs[i] += gauche;
        }
        const b = bords;
        const cibleG = gauche;
        const cibleD = gauche + L;

        const cle = o.join(",");
        if (posAff.length !== n) {
            // Une appli ajoutée ou fermée : pas d'animation d'ordre, on repart à zéro.
            offAff = new Array(n).fill(0);
            velAff = new Array(n).fill(0);
            b.offG = b.offD = b.velG = b.velD = 0;
        } else if (cle !== ordrePrec) {
            // L'ordre vient de changer : décalages qui gardent tout à sa place visuelle actuelle.
            for (let i = 0; i < n; i++) {
                offAff[i] = posAff[i] - xs[i];
            }
            b.offG = b.g - cibleG;
            b.offD = b.d - cibleD;
            animOrdre = true;
        }
        ordrePrec = cle;

        // Résorption des décalages (même lissage pour les icônes et les bords du fond).
        if (animOrdre && dt > 0) {
            let immobile = true;
            for (let i = 0; i < n; i++) {
                const r = lisser(offAff[i], 0, velAff[i], tempsOrdre, dt);
                offAff[i] = r[0];
                velAff[i] = r[1];
                immobile = immobile && Math.abs(r[0]) < 0.3 && Math.abs(r[1]) < 0.5;
            }
            const rg = lisser(b.offG, 0, b.velG, tempsOrdre, dt);
            const rd = lisser(b.offD, 0, b.velD, tempsOrdre, dt);
            b.offG = rg[0]; b.velG = rg[1];
            b.offD = rd[0]; b.velD = rd[1];
            immobile = immobile && Math.abs(b.offG) < 0.3 && Math.abs(b.offD) < 0.3;
            if (immobile && glisseIndex < 0 && depotIndex < 0) {
                animOrdre = false;
                offAff.fill(0);
                velAff.fill(0);
                b.offG = b.offD = b.velG = b.velD = 0;
            }
        }

        for (let i = 0; i < n; i++) {
            xs[i] += offAff[i];
        }
        posAff = xs.slice();
        b.g = cibleG + b.offG;
        b.d = cibleD + b.offD;
        disposition = { xs: xs, ts: ts, gauche: b.g, largeur: b.d - b.g };
    }

    // --- Glisser-déposer à l'intérieur du dock -------------------------------
    function commencerGlissement(i, x) {
        glisseIndex = i;
        cibleIndex = i;
        deplacerGlissement(x);
    }

    function deplacerGlissement(x) {
        glisseX = x;
        sourisCible = x - gaucheRepos;
        cibleIndex = emplacement(x, nombre);
        indexSurvol = -1;
        dedans = true;
    }

    function permuter(tableau, de, vers) {
        tableau.splice(vers, 0, tableau.splice(de, 1)[0]);
    }

    function finirGlissement(x, y) {
        if (glisseIndex < 0) {
            return;                         // glisser déjà annulé
        }
        const de = glisseIndex;
        const vers = cibleIndex;
        // L'icône part de sous le curseur et glisse vers sa place.
        posAff[de] = glisseX - (disposition.ts[de] || base) / 2;
        glisseIndex = -1;
        cibleIndex = -1;
        dedans = x >= 0 && x <= width && y >= 0 && y <= height;
        if (dedans && vers !== de) {
            // Les tableaux par icône suivent le nouvel ordre du modèle.
            permuter(posAff, de, vers);
            permuter(offAff, de, vers);
            permuter(velAff, de, vers);
            ordrePrec = "";             // force la prise en compte du nouvel ordre
            tasksModel.move(de, vers);
        }
        calculer(0);                    // recalcul immédiat (sinon une image avec l'ancien ordre)
        if (dedans) {
            sauvegarder();
        }                               // lâchée hors du dock : l'icône revient, rien ne change
    }

    function annulerGlissement() {
        glisseIndex = -1;
        cibleIndex = -1;
        calculer(0);
    }

    // --- Dépôt d'une appli venue de l'extérieur (lanceur, fichier .desktop) --
    function nomFichier(url) {
        return String(url).split(/[\/:]/).pop();
    }

    // Renvoie false si ce n'est pas une appli.
    function ajouterLanceur(url, position) {
        const nom = nomFichier(url);
        if (!nom.endsWith(".desktop")) {
            return false;                   // seules les applis sont acceptées
        }
        tasksModel.requestAddLauncher(url);     // sans effet si l'appli est déjà épinglée
        placer(nom, position, 3);
        return true;
    }

    // Met l'appli à la place vide du dépôt, puis referme la place. La place vide et la nouvelle
    // icône sont au même endroit : aucun saut visible.
    function placer(nom, position, essais) {
        let trouve = false;
        for (let i = 0; i < tasksModel.count; i++) {
            const u = tasksModel.data(tasksModel.makeModelIndex(i),
                                      TaskManager.AbstractTasksModel.LauncherUrlWithoutIcon);
            if (nomFichier(u) === nom) {
                const vers = Math.min(position, tasksModel.count - 1);
                if (i !== vers) {
                    tasksModel.move(i, vers);
                }
                trouve = true;
                break;
            }
        }
        if (!trouve && essais > 0) {
            Qt.callLater(() => placer(nom, position, essais - 1));   // l'appli n'est pas encore dans le modèle
            return;
        }
        depotIndex = -1;
        posAff = [];                    // repart de la disposition finale, sans animation
        calculer(0);
        sauvegarder();
    }

    // Ordre des applis épinglées repris de l'affichage, puis enregistré dans la configuration.
    function sauvegarder() {
        tasksModel.syncLaunchers();
        Plasmoid.configuration.launchers = tasksModel.launcherList;
        if (typeof Plasmoid.configNeedsSaving === "function") {
            Plasmoid.configNeedsSaving();       // demande à Plasma d'écrire la configuration sur le disque
        }
    }

    DropArea {
        anchors.fill: parent

        function suivre(x) {
            root.dedans = true;
            root.depotIndex = root.emplacement(x, root.nombre + 1);
            root.sourisCible = x - root.gaucheRepos;
            if (root.intensite < 0.05) {
                root.sourisLisse = root.sourisCible;
                root.vitesseSouris = 0;
            }
        }

        onEntered: glisser => {
            if (!glisser.hasUrls) {
                glisser.accepted = false;
                return;
            }
            suivre(glisser.x);
        }
        onPositionChanged: glisser => suivre(glisser.x)
        onExited: {
            root.depotIndex = -1;
            root.dedans = false;
        }
        onDropped: depot => {
            // La place vide reste ouverte jusqu'à ce que l'appli y soit mise (voir placer).
            const position = root.depotIndex;
            let accepte = false;
            for (const url of depot.urls) {
                accepte = root.ajouterLanceur(url, position) || accepte;
            }
            if (!accepte) {
                root.depotIndex = -1;
            }
            depot.accept(Qt.CopyAction);
        }
    }

    // --- Position des icônes pour KWin ---------------------------------------
    // KWin s'en sert pour la réduction façon génie (effet « lampe magique ») : la fenêtre est
    // aspirée dans son icône du dock et en ressort à la restauration. Publiée au repos (zoom
    // retombé), après chaque changement d'applis ou de taille, et juste avant une réduction.
    function publierGeometries() {
        const role = TaskManager.AbstractTasksModel;
        for (let i = 0; i < nombre; i++) {
            const d = repTaches.itemAt(i);
            const idx = tasksModel.makeModelIndex(i);
            // Réglage « le génie vise l'icône du dock » : sans géométrie publiée, KWin vise le bas de l'écran.
            if (!@@genie_dock@@ || !d || tasksModel.data(idx, role.IsLauncher) === true) {
                continue;
            }
            const p = d.mapToGlobal(0, 0);
            tasksModel.requestPublishDelegateGeometry(idx, Qt.rect(p.x, p.y, d.width, d.height), d);
        }
    }
    Timer {
        id: publication
        interval: 250
        // Seulement au repos : pendant le zoom, les icônes sont agrandies. Republié quand le zoom retombe
        // (onIntensiteChanged). La réduction appelle publierGeometries() directement.
        onTriggered: {
            if (root.intensite === 0) {
                root.publierGeometries();
            }
        }
    }
    onIntensiteChanged: {
        if (intensite === 0) {
            publication.restart();
        }
    }

    onNombreChanged: {
        publication.restart();
        // Une appli ouverte ou fermée pendant un glisser : les numéros ont changé, on annule.
        if (glisseIndex >= 0) {
            annulerGlissement();
        }
        calculer(0);
    }
    onBaseChanged: calculer(0)
    onWidthChanged: {
        calculer(0);
        publication.restart();
    }
    Component.onCompleted: calculer(0)

    // Suivi de la souris sur toute la zone du widget (ne bloque pas les clics des icônes).
    HoverHandler {
        id: survol
        onPointChanged: {
            if (!hovered || root.glisseIndex >= 0) {
                return;
            }
            const c = point.position.x - root.gaucheRepos;
            root.sourisCible = c;
            const k = Math.floor((c + root.ecart / 2) / root.pas);
            root.indexSurvol = (k >= 0 && k < root.nombre) ? k : -1;
            if (!root.dedans) {
                // À l'entrée, si le zoom est retombé, il repart directement de la souris.
                // S'il est encore visible (sortie puis retour rapide), on ne le place pas d'un coup :
                // il glisse en douceur de son ancienne position vers la souris.
                if (root.intensite < 0.05) {
                    root.sourisLisse = c;
                    root.vitesseSouris = 0;
                }
                root.dedans = true;
            }
        }
        onHoveredChanged: {
            if (!hovered) {
                root.dedans = false;
                root.indexSurvol = -1;
            }
        }
    }

    // Lissage « ressort amorti critique » : la valeur accélère puis décélère en douceur vers sa cible,
    // sans jamais la dépasser (pas de rebond). Renvoie [nouvelle valeur, nouvelle vitesse].
    function lisser(valeur, cible, vitesse, temps, dt) {
        const omega = 2 / temps;
        const x = omega * dt;
        const amorti = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x);
        const ecartCible = valeur - cible;
        const t = (vitesse + omega * ecartCible) * dt;
        return [cible + (ecartCible + t) * amorti, (vitesse - omega * t) * amorti];
    }

    // Mise à jour image par image (indépendante de la fréquence d'affichage), arrêtée au repos.
    FrameAnimation {
        running: root.animOrdre || (root.dedans
            ? (Math.abs(root.sourisCible - root.sourisLisse) > 0.05 || Math.abs(root.vitesseSouris) > 0.05
               || root.intensite < 0.999)
            : root.intensite > 0)
        onTriggered: {
            const dt = Math.min(frameTime, 0.05);
            const p = root.lisser(root.sourisLisse, root.sourisCible, root.vitesseSouris, root.tempsSuivi, dt);
            root.sourisLisse = p[0];
            root.vitesseSouris = p[1];
            const i = root.lisser(root.intensite, root.dedans ? 1 : 0, root.vitesseIntensite, root.tempsApparition, dt);
            root.intensite = Math.max(0, Math.min(1, i[0]));
            root.vitesseIntensite = i[1];
            if (!root.dedans && root.intensite < 0.002) {
                root.intensite = 0;
                root.vitesseIntensite = 0;
            }
            root.calculer(dt);
        }
    }

    // --- Dessin ------------------------------------------------------------
    // Ombre commune du thème, à la moitié de sa taille et de son décalage (place réservée dans le panneau).
    // Fond : dessinée par la matière (Matiere.qml, echelleOmbre 0,5). Bulle des aperçus (opaque) : 4 rectangles
    // très transparents, sans flou, étalés jusqu'à ombreTaille, opacité totale ≈ ombre_opacite.
    readonly property real ombreTaille: @@ombre_taille@@ * 0.5
    readonly property real ombreDecalage: @@ombre_decalage@@ * 0.5
    readonly property real ombreCouche: @@ombre_opacite@@ * 0.2      // couche intérieure (0,1 pour 0,5)

    // Matière du thème (Matiere.qml, copié depuis entraille-variables) : même matière que la pilule et Spotlight.
    Matiere {
        id: matiere
        anchors.fill: fond
        rayon: root.rayon
        ecran: Plasmoid.containment.screen
        echelleOmbre: 0.5
        // Aquarelle : position du fond sur son écran (le panneau ne bouge pas, seul le fond suit la rangée).
        positionEcran: {
            fond.x; fond.y; fond.width; root.height;
            const g = fond.mapToGlobal(0, 0);
            const e = Plasmoid.containment.screenGeometry;
            return Qt.point(g.x - e.x, g.y - e.y);
        }
        tailleEcran: Qt.size(Plasmoid.containment.screenGeometry.width, Plasmoid.containment.screenGeometry.height)
    }

    // Fond du dock : suit la rangée.
    Rectangle {
        id: fond
        Kirigami.Theme.colorSet: Kirigami.Theme.Window
        Kirigami.Theme.inherit: false
        x: root.disposition.gauche - root.pad
        y: root.height - root.marge - height
        width: root.disposition.largeur + 2 * root.pad
        height: root.base + 2 * root.pad
        radius: root.rayon
        // Fond dessiné par la matière (ci-dessus) ; ici le liseré seul, même que la pilule (Style.contour).
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, @@contour_alpha@@)
    }

    Repeater {
        id: repTaches
        model: tasksModel

        delegate: Item {
            id: tache

            required property int index
            required property var model

            readonly property real taille: root.disposition.ts[index] || root.base
            readonly property bool deplacee: root.glisseIndex === index

            // L'icône déplacée suit le curseur, au-dessus des autres.
            x: deplacee ? root.glisseX - taille / 2 : (root.disposition.xs[index] || 0)
            z: deplacee ? 1 : 0
            y: root.height - root.marge - root.pad - taille
            width: taille
            height: taille

            function indexModele() {
                return tasksModel.makeModelIndex(index);
            }

            // Icône dessinée une seule fois à sa taille maximale (texture avec mipmaps),
            // puis réduite par mise à l'échelle : le zoom ne la redessine jamais.
            Kirigami.Icon {
                readonly property real grande: root.base * root.zoom
                width: grande
                height: grande
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                transformOrigin: Item.Bottom
                scale: tache.taille / grande
                roundToIconSize: false
                smooth: true
                layer.enabled: true
                layer.mipmap: true
                layer.smooth: true
                source: tache.model.decoration
                opacity: tache.model.IsStartup ? 0.6 : 1
            }

            // Point sous les applis ouvertes (plus clair pour l'appli active).
            Rectangle {
                visible: !tache.model.IsLauncher && !tache.model.IsStartup
                width: Math.round(4 * root.echelle)
                height: width
                radius: width / 2
                color: tache.model.IsActive ? "@@texte@@" : "@@texte_discret@@"
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.bottom
                anchors.topMargin: (root.pad - height) / 2
            }

            // Nom de l'appli, dessiné dans le dock (pas d'infobulle Plasma, coûteuse à déplacer).
            Rectangle {
                Kirigami.Theme.colorSet: Kirigami.Theme.Window
                Kirigami.Theme.inherit: false
                opacity: @@nom_dock@@ && root.indexSurvol === tache.index && root.intensite > 0.5 && root.indexApercu < 0 ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    NumberAnimation { duration: 120 }
                }
                width: nom.implicitWidth + 16
                height: 20
                x: (tache.width - width) / 2
                y: 2 - tache.y
                radius: 6
                color: Kirigami.Theme.backgroundColor
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, @@contour_alpha@@)

                Text {
                    id: nom
                    anchors.centerIn: parent
                    text: tache.model.display || ""
                    textFormat: Text.PlainText      // titre de fenêtre : balises jamais interprétées
                    color: Kirigami.Theme.textColor
                    font.pixelSize: 12
                }
            }

            MouseArea {
                property real departX: 0
                property bool aGlisse: false

                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                preventStealing: true

                onPressed: souris => {
                    root.fermerApercu(true);
                    departX = mapToItem(root, souris.x, souris.y).x;
                    aGlisse = false;
                }
                onPositionChanged: souris => {
                    if (!(souris.buttons & Qt.LeftButton)) {
                        return;
                    }
                    const p = mapToItem(root, souris.x, souris.y);
                    if (!aGlisse && Math.abs(p.x - departX) > Qt.styleHints.startDragDistance) {
                        aGlisse = true;
                        root.commencerGlissement(tache.index, p.x);
                    }
                    if (aGlisse) {
                        root.deplacerGlissement(p.x);
                    }
                }
                onReleased: souris => {
                    if (aGlisse) {
                        const p = mapToItem(root, souris.x, souris.y);
                        root.finirGlissement(p.x, p.y);
                    }
                }
                onCanceled: {
                    if (aGlisse) {
                        root.annulerGlissement();
                    }
                    aGlisse = false;
                }
                onClicked: souris => {
                    if (aGlisse) {
                        aGlisse = false;
                        return;                     // c'était un déplacement, pas un clic
                    }
                    const idx = tache.indexModele();
                    if (souris.button === Qt.MiddleButton) {
                        tasksModel.requestNewInstance(idx);
                    } else if (souris.button === Qt.RightButton) {
                        tache.ouvrirMenu(true);                   // fenêtres + actions
                    } else if (tache.model.IsLauncher) {
                        tasksModel.requestActivate(idx);          // lance l'appli
                    } else if ((tache.model.ChildCount || 0) > 1) {
                        tache.ouvrirMenu(false);                  // plusieurs fenêtres : on choisit
                    } else if (tache.model.IsActive) {
                        root.reduireAvecCapture(tache.index);     // capture, puis réduit
                    } else {
                        tasksModel.requestActivate(idx);          // met au premier plan
                    }
                }
            }

            // Menu construit à l'ouverture : liste des fenêtres (si plusieurs) et/ou actions.
            PlasmaExtras.Menu {
                id: menu
                visualParent: tache
                placement: PlasmaExtras.Menu.TopPosedLeftAlignedPopup
            }

            Component {
                id: elementMenu
                PlasmaExtras.MenuItem {
                    property var action: null
                    onClicked: {
                        if (action) {
                            action();
                        }
                    }
                }
            }

            function ajouter(texte, icone, action, coche) {
                const e = elementMenu.createObject(menu, { text: texte, icon: icone, action: action });
                if (coche !== undefined) {
                    e.checkable = true;
                    e.checked = coche;
                }
                menu.addMenuItem(e);
            }

            // Titre de section ou séparateur : éléments de menu spéciaux (le menu Plasma n'a pas de addSeparator).
            function ajouterSpecial(proprietes) {
                menu.addMenuItem(elementMenu.createObject(menu, proprietes));
            }

            // clearMenuItems supprime aussi les éléments : rien d'autre à libérer.
            function vider() {
                menu.clearMenuItems();
            }

            function ouvrirMenu(avecActions) {
                vider();
                const nb = tache.model.ChildCount || 0;
                const role = TaskManager.AbstractTasksModel;

                // Fenêtres de l'appli (seulement si elle en a plusieurs).
                if (nb > 1) {
                    tache.ajouterSpecial({ text: "Fenêtres", section: true });
                    for (let k = 0; k < nb; k++) {
                        const fenetre = tasksModel.makePersistentModelIndex(tache.index, k);
                        const titre = tasksModel.data(fenetre, Qt.DisplayRole) || "Fenêtre " + (k + 1);
                        const reduite = tasksModel.data(fenetre, role.IsMinimized);
                        tache.ajouter(reduite ? titre + "  (réduite)" : titre,
                                      tasksModel.data(fenetre, Qt.DecorationRole),
                                      () => tasksModel.requestActivate(fenetre),
                                      tasksModel.data(fenetre, role.IsActive) === true);
                    }
                }

                if (avecActions) {
                    if (nb > 1) {
                        tache.ajouterSpecial({ separator: true });
                    }
                    const url = tache.model.LauncherUrlWithoutIcon;
                    const epingle = tasksModel.launcherPosition(url) !== -1;
                    tache.ajouter("Nouvelle fenêtre", "window-new",
                                  () => tasksModel.requestNewInstance(tache.indexModele()));
                    tache.ajouter(epingle ? "Retirer du dock" : "Garder dans le dock",
                                  epingle ? "window-unpin" : "window-pin",
                                  () => {
                                      if (epingle) {
                                          tasksModel.requestRemoveLauncher(url);
                                      } else {
                                          tasksModel.requestAddLauncher(url);
                                      }
                                      root.sauvegarder();
                                  });
                    if (!tache.model.IsLauncher) {
                        tache.ajouter(nb > 1 ? "Tout fermer" : "Fermer", "window-close",
                                      () => tasksModel.requestClose(tache.indexModele()));
                    }
                }
                menu.openRelative();
            }
        }
    }

    // --- Aperçu des fenêtres ouvertes (façon macOS) --------------------------
    // Survol prolongé d'une appli ouverte : bulle au-dessus de l'icône avec l'aperçu en direct
    // de chacune de ses fenêtres (flux PipeWire fourni par KWin, comme le dock de Plasma).
    readonly property int delaiApercu: @@delai_apercu@@       // ms de survol avant l'ouverture
    readonly property int largeurApercu: @@largeur_apercu@@     // px : largeur d'une case d'aperçu
    readonly property int hauteurApercu: @@hauteur_apercu@@     // px : hauteur de la zone d'image d'une case
    readonly property int rayonApercu: @@rayon_apercu@@         // arrondi des aperçus
    readonly property int dureeEntreeApercu: @@duree_entree_apercu@@ // ms : apparition (flou → net)
    readonly property int dureeSortieApercu: @@duree_sortie_apercu@@ // ms : disparition (net → flou)
    readonly property int decalageApercu: @@decalage_apercu@@     // ms : décalage entre deux aperçus à l'apparition
    property int indexApercu: -1                 // appli dont l'aperçu est affiché (-1 : aucun)
    property bool survolApercu: false            // souris sur la bulle
    property var listeApercu: []                 // fenêtres de l'appli : { uuid, titre, index, active, reduite }
    // Dernière capture de chaque fenêtre (par identifiant), prise quand son aperçu est visible :
    // affichée quand la fenêtre est réduite (KWin ne la dessine plus, pas d'image en direct).
    property var capturesApercu: ({})

    function memoriserCapture(uuid, resultat) {
        const c = Object.assign({}, capturesApercu);
        c[uuid] = resultat;              // garder l'objet : son url n'est valable que tant qu'il existe
        capturesApercu = c;
    }

    // Réduction depuis le dock : on capture la fenêtre juste avant (le temps d'une image),
    // pour que son aperçu une fois réduite soit à jour.
    property string uuidAReduire: ""
    property var indexAReduire: null

    function reduireAvecCapture(i) {
        const ids = tasksModel.data(tasksModel.makeModelIndex(i), TaskManager.AbstractTasksModel.WinIdList) || [];
        indexAReduire = tasksModel.makePersistentModelIndex(i);
        if (!ids.length) {
            terminerReduction();
            return;
        }
        uuidAReduire = String(ids[0]);
        delaiMaxCapture.restart();
    }

    function terminerReduction() {
        delaiMaxCapture.stop();
        publierGeometries();        // le génie part vers l'icône telle qu'elle est affichée
        if (indexAReduire) {
            tasksModel.requestToggleMinimized(indexAReduire);
        }
        indexAReduire = null;
        uuidAReduire = "";
    }

    // Sécurité : si l'image n'arrive pas vite, on réduit quand même.
    Timer {
        id: delaiMaxCapture
        interval: 400
        onTriggered: root.terminerReduction()
    }

    // Flux de capture, quasi invisible (un élément transparent n'est pas rendu par KPipeWire).
    PipeWire.PipeWireSourceItem {
        id: fluxCapture
        x: 0
        y: 0
        width: root.largeurApercu
        height: Math.round(root.largeurApercu * 0.62)
        opacity: 0.01
        enabled: false
        visible: root.uuidAReduire !== ""
        nodeId: demandeCapture.nodeId
        objectSerial: demandeCapture.objectSerial

        TaskManager.ScreencastingRequest {
            id: demandeCapture
            uuid: root.uuidAReduire
        }

        // Une petite attente après « prêt » : la première image doit être peinte avant la capture.
        Timer {
            interval: 60
            running: fluxCapture.ready && root.uuidAReduire !== ""
            onTriggered: {
                const uuid = root.uuidAReduire;
                fluxCapture.grabToImage(resultat => {
                    root.memoriserCapture(uuid, resultat);
                    // Arrivée trop tard (délai dépassé, autre réduction lancée) : ne rien réduire.
                    if (root.uuidAReduire === uuid) {
                        root.terminerReduction();
                    }
                });
            }
        }
    }

    function aDesFenetres(i) {
        const idx = tasksModel.makeModelIndex(i);
        const role = TaskManager.AbstractTasksModel;
        return i >= 0 && i < nombre && tasksModel.data(idx, role.IsLauncher) !== true
            && tasksModel.data(idx, role.IsStartup) !== true;
    }

    function majApercu() {
        const i = indexApercu;
        const liste = [];
        if (i >= 0 && aDesFenetres(i)) {
            const role = TaskManager.AbstractTasksModel;
            const idx = tasksModel.makeModelIndex(i);
            const nb = tasksModel.data(idx, role.ChildCount) || 0;
            const ajouterFenetre = (mi, pi) => {
                const ids = tasksModel.data(mi, role.WinIdList) || [];
                liste.push({
                    uuid: ids.length ? String(ids[0]) : "",
                    titre: tasksModel.data(mi, Qt.DisplayRole) || "",
                    icone: tasksModel.data(mi, Qt.DecorationRole),
                    index: pi,
                    active: tasksModel.data(mi, role.IsActive) === true,
                    reduite: tasksModel.data(mi, role.IsMinimized) === true
                });
            };
            if (nb > 1) {
                for (let k = 0; k < nb; k++) {
                    ajouterFenetre(tasksModel.makeModelIndex(i, k), tasksModel.makePersistentModelIndex(i, k));
                }
            } else {
                ajouterFenetre(idx, tasksModel.makePersistentModelIndex(i));
            }
        }
        listeApercu = liste;
        // Plus aucune fenêtre (fermée depuis la bulle…) : fermeture propre, l'étiquette du nom revient.
        if (liste.length === 0 && indexApercu >= 0) {
            fermerApercu(true);
        }
    }

    // Supprime les captures des fenêtres qui n'existent plus (sinon la mémoire grossit sans fin).
    function nettoyerCaptures() {
        const vivantes = {};
        const role = TaskManager.AbstractTasksModel;
        const noter = mi => {
            for (const id of (tasksModel.data(mi, role.WinIdList) || [])) {
                vivantes[String(id)] = true;
            }
        };
        for (let i = 0; i < tasksModel.count; i++) {
            const mi = tasksModel.makeModelIndex(i);
            noter(mi);
            const nb = tasksModel.data(mi, role.ChildCount) || 0;
            for (let k = 0; k < nb; k++) {
                noter(tasksModel.makeModelIndex(i, k));     // fenêtres d'une appli groupée
            }
        }
        const c = {};
        let change = false;
        for (const uuid in capturesApercu) {
            if (vivantes[uuid]) {
                c[uuid] = capturesApercu[uuid];
            } else {
                change = true;
            }
        }
        if (change) {
            capturesApercu = c;
        }
    }

    // Fermeture : animée (les aperçus s'estompent en flou, puis la bulle se ferme) ou immédiate
    // (clic sur une icône, début d'un glisser).
    property bool sortieApercu: false
    property bool bulleStable: false     // bulle ouverte et son animation d'apparition terminée

    function fermerApercu(immediat) {
        ouvertureApercu.stop();
        fermetureApercu.stop();
        if (immediat || indexApercu < 0) {
            finSortieApercu.stop();
            sortieApercu = false;
            indexApercu = -1;
        } else if (!sortieApercu) {
            sortieApercu = true;
            finSortieApercu.restart();
        }
    }

    function modeleChange(parent) {
        if (parent && parent.valid) {
            if (indexApercu >= 0) {
                Qt.callLater(majApercu);
            }
        } else {
            fermerApercu(true);
            indexSurvol = -1;
        }
    }

    // La souris revient pendant la disparition : les aperçus réapparaissent.
    function reprendreApercu() {
        if (sortieApercu) {
            finSortieApercu.stop();
            sortieApercu = false;
        }
    }

    Timer {
        id: finSortieApercu
        interval: root.dureeSortieApercu + 20
        onTriggered: {
            root.indexApercu = -1;
            root.sortieApercu = false;
        }
    }

    onIndexApercuChanged: {
        majApercu();
        placerBulle();
    }

    // Position de la bulle : au-dessus de l'icône survolée telle qu'elle sera une fois le zoom
    // terminé (pas à sa position du moment, en plein mouvement). La bulle de Plasma ne se replace
    // que lorsque son repère change : on alterne entre deux repères invisibles.
    function centreFinal(k) {
        const n = nombre;
        const c = sourisCible;
        let L = 0;
        let z = c;
        let trouve = c < 0;
        let xk = 0;
        let tk = base;
        for (let i = 0; i < n; i++) {
            const d = c - (i * pas + base / 2);
            const t = base * (1 + (zoom - 1) * Math.exp(-d * d * inv2Sigma2));
            if (i === k) {
                xk = L;
                tk = t;
            }
            if (!trouve) {
                const local = c - i * pas;
                if (local <= base) {
                    z = L + local / base * t;
                    trouve = true;
                } else if (local <= pas || i === n - 1) {
                    z = L + t + (local - base);
                    trouve = true;
                }
            }
            L += t + (i < n - 1 ? ecart : 0);
        }
        return gaucheRepos + c - z + xk + tk / 2;
    }

    function placerBulle() {
        if (indexApercu < 0) {
            return;
        }
        const suivant = bulle.visualParent === ancreA ? ancreB : ancreA;
        suivant.x = centreFinal(indexApercu) - suivant.width / 2;
        bulle.visualParent = suivant;
    }

    // Repères de la bulle : taille et hauteur d'une icône zoomée, sous la zone du nom.
    Item {
        id: ancreA
        y: root.hauteurEtiquette
        width: root.base * root.zoom
        height: root.base * root.zoom
    }
    Item {
        id: ancreB
        y: root.hauteurEtiquette
        width: root.base * root.zoom
        height: root.base * root.zoom
    }

    // Survol d'une icône : ouverture après un délai, ou bascule immédiate si une bulle est déjà ouverte.
    onIndexSurvolChanged: {
        if (glisseIndex >= 0) {
            return;
        }
        if (aDesFenetres(indexSurvol)) {
            fermetureApercu.stop();
            reprendreApercu();
            if (indexApercu >= 0) {
                indexApercu = indexSurvol;
            } else {
                ouvertureApercu.restart();
            }
        } else {
            ouvertureApercu.stop();
            if (!survolApercu && indexApercu >= 0) {
                fermetureApercu.restart();
            }
        }
    }
    onSurvolApercuChanged: {
        if (survolApercu) {
            fermetureApercu.stop();
            reprendreApercu();
        } else if (indexSurvol < 0) {
            fermetureApercu.restart();
        }
    }
    onGlisseIndexChanged: {
        if (glisseIndex >= 0) {
            fermerApercu(true);
        }
    }

    Timer {
        id: ouvertureApercu
        interval: root.delaiApercu
        onTriggered: {
            if (@@apercus_dock@@ && root.aDesFenetres(root.indexSurvol)) {   // réglage : aperçus activés
                root.indexApercu = root.indexSurvol;
            }
        }
    }
    Timer {
        id: fermetureApercu
        interval: 300
        onTriggered: root.fermerApercu(false)
    }

    // Titres, fenêtres ouvertes ou fermées : la bulle se met à jour.
    Connections {
        target: tasksModel
        // Titres, état réduit/actif : mise à jour du contenu de la bulle.
        function onDataChanged() {
            // Une appli lancée devient une fenêtre, etc. Pas de relance si le minuteur tourne déjà : un
            // titre qui change sans arrêt (terminal) repousserait la publication indéfiniment.
            if (!publication.running) {
                publication.start();
            }
            if (root.indexApercu >= 0) Qt.callLater(root.majApercu);
        }
        // Une appli ajoutée, retirée ou déplacée décale les numéros de ligne : la bulle et l'icône
        // survolée ne correspondent plus. On ferme la bulle (le survol se recalcule au prochain mouvement).
        // Fenêtre d'une appli (ligne enfant) : on met simplement la bulle à jour.
        function onRowsInserted(parent, first, last) { root.modeleChange(parent); }
        function onRowsRemoved(parent, first, last) {
            root.modeleChange(parent);
            Qt.callLater(root.nettoyerCaptures);
        }
        function onRowsMoved(parent, start, end, destination, row) { root.modeleChange(parent); }
    }

    PlasmaCore.Dialog {
        id: bulle
        type: PlasmaCore.Dialog.Tooltip
        flags: Qt.WindowDoesNotAcceptFocus
        location: Plasmoid.location
        hideOnWindowDeactivate: false
        // Pas de fond Plasma : le fond est dessiné dans la bulle, pour être animé avec elle.
        backgroundHints: PlasmaCore.Dialog.NoBackground
        visualParent: ancreA     // repère placé par placerBulle()
        visible: root.indexApercu >= 0 && root.listeApercu.length > 0 && root.glisseIndex < 0

        // Taille calculée directement : la Row ne se dispose qu'après l'affichage,
        // la bulle aurait une taille nulle au moment de s'ouvrir.
        mainItem: Item {
            id: fenetreBulle
            readonly property int nb: root.listeApercu.length
            readonly property int marge: 18      // place pour l'ombre et le flou autour de la bulle
            readonly property int interieur: 8   // espace entre le fond et les aperçus
            width: Math.max(1, nb * root.largeurApercu + Math.max(0, nb - 1) * rangeeApercus.spacing)
                   + 2 * (marge + interieur)
            height: root.hauteurApercu + 26 + 2 * (marge + interieur)

            HoverHandler {
                onHoveredChanged: root.survolApercu = hovered
            }

            // Toute la bulle (ombre, fond, aperçus) : animée à l'ouverture et à la fermeture.
            Item {
                id: bulleContenu
                anchors.fill: parent
                anchors.margins: fenetreBulle.marge
                transformOrigin: Item.Bottom      // grandit depuis le dock
                property real flou: 1
                opacity: 0
                // Taille sur le ressort commun : fermée puis rouverte en route, la bulle garde son élan.
                property bool grande: false
                scale: echelleBulle.valeur
                Ressort {
                    id: echelleBulle
                    cible: bulleContenu.grande ? 1 : 0.9
                    reponse: bulleContenu.grande ? root.dureeEntreeApercu : 1.2 * root.dureeSortieApercu
                    amortissement: bulleContenu.grande ? 0.72 : 1
                    seuil: 0.0005
                }

                layer.enabled: flou > 0.001
                layer.effect: MultiEffect {
                    blurEnabled: true
                    blur: bulleContenu.flou
                    blurMax: 40
                    autoPaddingEnabled: true
                }

                SequentialAnimation {
                    id: entreeBulle
                    onStarted: bulleContenu.grande = true
                    ParallelAnimation {
                        NumberAnimation { target: bulleContenu; property: "flou"; to: 0; duration: root.dureeEntreeApercu; easing.type: Easing.OutCubic }
                        NumberAnimation { target: bulleContenu; property: "opacity"; to: 1; duration: root.dureeEntreeApercu * 0.8; easing.type: Easing.OutCubic }
                    }
                    ScriptAction { script: root.bulleStable = true }
                }
                ParallelAnimation {
                    id: sortieBulle
                    onStarted: bulleContenu.grande = false
                    NumberAnimation { target: bulleContenu; property: "flou"; to: 1; duration: root.dureeSortieApercu; easing.type: Easing.InCubic }
                    NumberAnimation { target: bulleContenu; property: "opacity"; to: 0; duration: root.dureeSortieApercu; easing.type: Easing.InCubic }
                }
                Connections {
                    target: root
                    function onIndexApercuChanged() {
                        if (root.indexApercu < 0) {
                            // Fermée : prête pour la prochaine ouverture.
                            entreeBulle.stop();
                            sortieBulle.stop();
                            root.bulleStable = false;
                            bulleContenu.flou = 1;
                            bulleContenu.opacity = 0;
                            bulleContenu.grande = false;
                            echelleBulle.placer(0.9);
                        } else if (!root.bulleStable && !entreeBulle.running) {
                            entreeBulle.start();
                        }
                    }
                    function onSortieApercuChanged() {
                        if (root.sortieApercu) {
                            entreeBulle.stop();
                            root.bulleStable = false;
                            sortieBulle.start();
                        } else {
                            sortieBulle.stop();
                            entreeBulle.start();
                        }
                    }
                }

                // Ombre : même ombre que le fond du dock (ombre commune du thème, moitié de taille et de décalage).
                Repeater {
                    model: root.ombreTaille > 0 ? 4 : 0
                    delegate: Rectangle {
                        required property int index
                        readonly property real etalement: root.ombreTaille * (index + 1) / 4
                        x: -etalement
                        y: -etalement + root.ombreDecalage
                        width: bulleContenu.width + 2 * etalement
                        height: bulleContenu.height + 2 * etalement
                        radius: root.rayonApercu + 6 + etalement
                        color: "black"
                        opacity: root.ombreCouche * (1 - index / 4)
                    }
                }

                // Fond de la bulle.
                Rectangle {
                    anchors.fill: parent
                    Kirigami.Theme.colorSet: Kirigami.Theme.Window
                    Kirigami.Theme.inherit: false
                    radius: root.rayonApercu + 6
                    color: Kirigami.Theme.backgroundColor
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, @@contour_alpha@@)
                }

                Row {
                    id: rangeeApercus
                    x: fenetreBulle.interieur
                    y: fenetreBulle.interieur
                    spacing: 6

                    Repeater {
                        model: root.listeApercu

                        delegate: Item {
                            id: apercu
                            required property var modelData
                            required property int index
                            readonly property bool survole: zoneApercu.containsMouse

                            // Animation : flou + transparence + légère réduction, à l'apparition et à la disparition.
                            property real flou: 1
                            opacity: 0
                            property bool affiche: false
                            scale: echelleApercu.valeur
                            Ressort {
                                id: echelleApercu
                                cible: apercu.affiche ? 1 : 0.92
                                reponse: root.dureeEntreeApercu
                                seuil: 0.0005
                            }

                            width: root.largeurApercu
                            height: root.hauteurApercu + 26

                            SequentialAnimation {
                                id: entree
                                PauseAnimation { duration: apercu.index * root.decalageApercu }
                                ScriptAction { script: apercu.affiche = true }
                                ParallelAnimation {
                                    NumberAnimation { target: apercu; property: "flou"; to: 0; duration: root.dureeEntreeApercu; easing.type: Easing.OutCubic }
                                    NumberAnimation { target: apercu; property: "opacity"; to: 1; duration: root.dureeEntreeApercu * 0.8; easing.type: Easing.OutCubic }
                                }
                            }
                            // À l'ouverture, c'est toute la bulle qui s'anime : l'aperçu est affiché net d'emblée.
                            // Changement d'appli bulle déjà ouverte : les nouveaux aperçus apparaissent un à un.
                            Component.onCompleted: {
                                if (root.bulleStable) {
                                    entree.start();
                                } else {
                                    flou = 0;
                                    opacity = 1;
                                    affiche = true;
                                    echelleApercu.placer(1);
                                }
                            }

                            // Contenu de la carte ; le flou n'est calculé que pendant l'animation.
                            Item {
                                anchors.fill: parent
                                layer.enabled: apercu.flou > 0.001
                                layer.effect: MultiEffect {
                                    blurEnabled: true
                                    blur: apercu.flou
                                    blurMax: 32
                                    autoPaddingEnabled: true
                                }

                                // Fond de survol / fenêtre active.
                                Rectangle {
                                    anchors.fill: parent
                                    radius: root.rayonApercu + 2
                                    color: "white"
                                    opacity: apercu.survole ? 0.08 : (apercu.modelData.active ? 0.04 : 0)
                                    Behavior on opacity { NumberAnimation { duration: 120 } }
                                }

                                // Zone d'image : l'aperçu garde les proportions de la fenêtre, centré.
                                Item {
                                    id: boite
                                    anchors { top: parent.top; left: parent.left; right: parent.right; margins: 6 }
                                    height: root.hauteurApercu - 6

                                    readonly property real ratio: {
                                        if (flux.ready && !apercu.modelData.reduite && flux.streamSize.height > 0) {
                                            return flux.streamSize.width / flux.streamSize.height;
                                        }
                                        if (capture.status === Image.Ready && capture.implicitHeight > 0) {
                                            return capture.implicitWidth / capture.implicitHeight;
                                        }
                                        return 16 / 10;
                                    }

                                    Item {
                                        id: cadre
                                        anchors.centerIn: parent
                                        width: Math.min(parent.width, parent.height * boite.ratio)
                                        height: Math.min(parent.height, parent.width / boite.ratio)
                                        scale: zoomCadre.valeur
                                        Ressort {
                                            id: zoomCadre
                                            cible: apercu.survole ? 1.03 : 1
                                            reponse: 220
                                            amortissement: 1
                                            seuil: 0.0005
                                        }

                                        // Coins arrondis : masque sur l'image.
                                        layer.enabled: true
                                        layer.effect: MultiEffect {
                                            maskEnabled: true
                                            maskSource: masque
                                            maskThresholdMin: 0.5
                                            maskSpreadAtMin: 1.0
                                        }

                                        Rectangle {
                                            anchors.fill: parent
                                            color: Qt.rgba(1, 1, 1, 0.04)
                                        }

                                        // Derrière l'aperçu en direct, tant qu'il n'a pas d'image : dernière capture, sinon icône.
                                        Image {
                                            id: capture
                                            readonly property var resultat: root.capturesApercu[apercu.modelData.uuid]
                                            anchors.fill: parent
                                            fillMode: Image.PreserveAspectCrop
                                            smooth: true
                                            source: resultat ? resultat.url : ""
                                            // Fenêtre réduite : KWin fournit un flux, mais vide. La capture passe devant.
                                            visible: source != "" && (apercu.modelData.reduite || !flux.ready)
                                            z: 1
                                        }
                                        Kirigami.Icon {
                                            anchors.centerIn: parent
                                            width: Math.min(parent.width, parent.height) * 0.5
                                            height: width
                                            visible: !flux.ready && !capture.visible
                                            source: apercu.modelData.icone
                                        }

                                        // Toujours visible : KPipeWire ne prépare le flux que si l'élément est affiché.
                                        PipeWire.PipeWireSourceItem {
                                            id: flux
                                            anchors.fill: parent
                                            nodeId: demande.nodeId
                                            objectSerial: demande.objectSerial

                                            TaskManager.ScreencastingRequest {
                                                id: demande
                                                uuid: apercu.modelData.uuid
                                            }

                                            // Capture mémorisée peu après l'arrivée de l'image d'une fenêtre visible.
                                            Timer {
                                                interval: 400
                                                running: flux.ready && !apercu.modelData.reduite && apercu.modelData.uuid !== ""
                                                onTriggered: {
                                                    const uuid = apercu.modelData.uuid;
                                                    flux.grabToImage(resultat => root.memoriserCapture(uuid, resultat));
                                                }
                                            }
                                        }
                                    }

                                    // Forme du masque (même taille que l'image).
                                    Rectangle {
                                        id: masque
                                        width: cadre.width
                                        height: cadre.height
                                        radius: root.rayonApercu
                                        visible: false
                                        layer.enabled: true
                                    }

                                    // Contour fin, plus clair au survol.
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: cadre.width
                                        height: cadre.height
                                        scale: cadre.scale
                                        radius: root.rayonApercu
                                        color: "transparent"
                                        border.width: 1
                                        border.color: Qt.rgba(1, 1, 1, apercu.survole ? 0.28 : 0.10)
                                    }
                                }

                                Text {
                                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6; bottomMargin: 5 }
                                    height: 15
                                    text: apercu.modelData.reduite ? apercu.modelData.titre + "  (réduite)" : apercu.modelData.titre
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    horizontalAlignment: Text.AlignHCenter
                                    color: apercu.modelData.active || apercu.survole ? Kirigami.Theme.textColor
                                                                                     : Kirigami.Theme.disabledTextColor
                                    font.pixelSize: 11
                                }
                            }

                            MouseArea {
                                id: zoneApercu
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                onClicked: souris => {
                                    if (souris.button === Qt.MiddleButton) {
                                        tasksModel.requestClose(apercu.modelData.index);
                                    } else {
                                        tasksModel.requestActivate(apercu.modelData.index);
                                        root.fermerApercu(false);
                                    }
                                }
                            }

                            // Bouton de fermeture : même style que celui des fenêtres (module entraille-fenetres) —
                            // rond rouge, contour sombre, croix sombre au survol du bouton, plus foncé au clic.
                            Rectangle {
                                readonly property int taille: @@bouton_apercu@@
                                readonly property color rouge: Qt.rgba(@@rouge:qml@@, 1)
                                visible: apercu.survole
                                x: boite.x + (boite.width + cadre.width) / 2 - width / 2 - 3
                                y: boite.y + (boite.height - cadre.height) / 2 - height / 2 + 3
                                width: taille
                                height: taille
                                radius: taille / 2
                                color: zoneFermer.pressed ? Qt.darker(rouge, 1.25) : rouge
                                border.width: 1
                                border.color: Qt.rgba(0, 0, 0, @@bord_bouton_alpha@@)

                                // Croix : deux traits, visibles au survol du bouton.
                                Repeater {
                                    model: [45, -45]
                                    delegate: Rectangle {
                                        required property var modelData
                                        anchors.centerIn: parent
                                        width: parent.taille * 0.48
                                        height: 1.8
                                        radius: 0.9
                                        rotation: modelData
                                        color: Qt.rgba(@@glyphe:qml@@, 1)
                                        visible: zoneFermer.containsMouse
                                    }
                                }
                                MouseArea {
                                    id: zoneFermer
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: tasksModel.requestClose(apercu.modelData.index)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // --- Fond du panneau Plasma -------------------------------------------
    // Le panneau est plus haut que le dock : on masque son fond pour que la partie
    // haute (place du zoom) soit transparente. Remis à la suppression du widget.
    property var fondsMasques: []

    function masquer(item) {
        for (let i = 0; i < item.children.length; i++) {
            const enfant = item.children[i];
            if (enfant.imagePath !== undefined && String(enfant.imagePath).indexOf("panel-background") !== -1
                    && enfant.opacity !== 0) {
                enfant.opacity = 0;
                fondsMasques.push(enfant);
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
        const fenetre = root.Window.window;
        if (fenetre && fenetre.contentItem) {
            masquer(fenetre.contentItem);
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
    onHeightChanged: {
        Qt.callLater(masquerFondPanneau);
        publication.restart();
    }

    Component.onDestruction: {
        for (const item of fondsMasques) {
            if (item) {
                item.opacity = 1;
            }
        }
    }
}
