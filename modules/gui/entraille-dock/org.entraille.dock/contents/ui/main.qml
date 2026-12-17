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
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.constraintHints: Plasmoid.CanFillArea

    // --- Réglages ---------------------------------------------------------
    readonly property real zoom: Plasmoid.configuration.zoom   // taille max / taille au repos
    readonly property int pad: 6          // marge entre le fond et les icônes
    readonly property int ecart: 6        // espace entre deux icônes
    readonly property int marge: 6        // espace sous le dock
    readonly property int rayon: 10       // arrondi du fond
    readonly property int hauteurEtiquette: 24   // place en haut pour le nom de l'appli survolée
    readonly property real tempsSuivi: 0.12      // s : temps pour que le zoom rejoigne la souris (plus haut = plus doux)
    readonly property real tempsApparition: 0.18 // s : montée / descente du zoom à l'entrée / sortie
    readonly property real largeurVague: 1.7     // étendue du zoom sur les voisines, en tailles d'icône
    // ----------------------------------------------------------------------

    // Taille d'une icône au repos : l'icône zoomée et l'étiquette doivent tenir dans le panneau.
    readonly property real base: Math.max(16, (height - marge - pad - hauteurEtiquette) / zoom)
    readonly property real pas: base + ecart                     // distance entre deux icônes au repos
    readonly property real sigma: base * largeurVague            // étendue du zoom autour de la souris
    readonly property real inv2Sigma2: 1 / (2 * sigma * sigma)
    readonly property int nombre: tasksModel.count
    readonly property real largeurRepos: nombre * base + Math.max(0, nombre - 1) * ecart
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
    // Résultat du calcul, écrit une fois par image : positions (xs), tailles (ts), bord gauche et largeur.
    property var disposition: ({ xs: [], ts: [], gauche: 0, largeur: 0 })

    Layout.fillHeight: true
    Layout.preferredWidth: largeurRepos + 2 * pad + 2 * reserveCote + 16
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
        Component.onCompleted: launcherList = Plasmoid.configuration.launchers
    }

    // --- Calcul de la disposition ------------------------------------------
    // Tailles : courbe en cloche autour de la souris. Positions : icônes mises bout à bout, puis la
    // rangée est décalée pour que le point survolé (en coordonnées « repos ») reste sous la souris.
    function calculer() {
        const n = nombre;
        const c = sourisLisse;
        const xs = new Array(n);
        const ts = new Array(n);
        let L = 0;
        let z = c;              // position du point survolé dans la rangée zoomée
        let trouve = c < 0;     // à gauche de la première icône : aucun décalage
        for (let i = 0; i < n; i++) {
            const d = c - (i * pas + base / 2);
            const t = base * (1 + (zoom - 1) * intensite * Math.exp(-d * d * inv2Sigma2));
            ts[i] = t;
            xs[i] = L;
            if (!trouve) {
                const local = c - i * pas;
                if (local <= base) {                          // sur l'icône
                    z = L + local / base * t;
                    trouve = true;
                } else if (local <= pas || i === n - 1) {     // dans l'écart, ou après la dernière
                    z = L + t + (local - base);
                    trouve = true;
                }
            }
            L += t + (i < n - 1 ? ecart : 0);
        }
        const gauche = gaucheRepos + c - z;
        for (let i = 0; i < n; i++) {
            xs[i] += gauche;
        }
        disposition = { xs: xs, ts: ts, gauche: gauche, largeur: L };
    }

    onNombreChanged: calculer()
    onBaseChanged: calculer()
    onWidthChanged: calculer()
    Component.onCompleted: calculer()

    // Suivi de la souris sur toute la zone du widget (ne bloque pas les clics des icônes).
    HoverHandler {
        id: survol
        onPointChanged: {
            if (!hovered) {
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
        running: root.dedans
            ? (Math.abs(root.sourisCible - root.sourisLisse) > 0.05 || Math.abs(root.vitesseSouris) > 0.05
               || root.intensite < 0.999)
            : root.intensite > 0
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
            root.calculer();
        }
    }

    // --- Dessin ------------------------------------------------------------
    // Ombre du fond : quelques rectangles très transparents, sans flou.
    Repeater {
        model: 4
        delegate: Rectangle {
            required property int index
            readonly property int etalement: 2 + index * 3
            x: fond.x - etalement
            y: fond.y - etalement + 2
            width: fond.width + 2 * etalement
            height: fond.height + 2 * etalement
            radius: root.rayon + etalement
            color: "black"
            opacity: 0.10 - index * 0.02
        }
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
        color: Kirigami.Theme.backgroundColor
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.08)
    }

    Repeater {
        model: tasksModel

        delegate: Item {
            id: tache

            required property int index
            required property var model

            readonly property real taille: root.disposition.ts[index] || root.base
            property bool epingle: false

            x: root.disposition.xs[index] || 0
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
                width: 4
                height: 4
                radius: 2
                color: tache.model.IsActive ? "#e6e6e6" : "#8c8c8c"
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.bottom
                anchors.topMargin: (root.pad - height) / 2
            }

            // Nom de l'appli, dessiné dans le dock (pas d'infobulle Plasma, coûteuse à déplacer).
            Rectangle {
                Kirigami.Theme.colorSet: Kirigami.Theme.Window
                Kirigami.Theme.inherit: false
                opacity: root.indexSurvol === tache.index && root.intensite > 0.5 ? 1 : 0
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
                border.color: Qt.rgba(1, 1, 1, 0.08)

                Text {
                    id: nom
                    anchors.centerIn: parent
                    text: tache.model.display || ""
                    color: Kirigami.Theme.textColor
                    font.pixelSize: 12
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                onClicked: souris => {
                    const idx = tache.indexModele();
                    if (souris.button === Qt.MiddleButton) {
                        tasksModel.requestNewInstance(idx);
                    } else if (souris.button === Qt.RightButton) {
                        tache.epingle = tasksModel.launcherPosition(tache.model.LauncherUrlWithoutIcon) !== -1;
                        menu.openRelative();
                    } else if (tache.model.IsLauncher) {
                        tasksModel.requestActivate(idx);          // lance l'appli
                    } else if (tache.model.IsActive) {
                        tasksModel.requestToggleMinimized(idx);   // réduit
                    } else {
                        tasksModel.requestActivate(idx);          // met au premier plan
                    }
                }
            }

            PlasmaExtras.Menu {
                id: menu
                visualParent: tache
                placement: PlasmaExtras.Menu.TopPosedCenterAlignedPopup

                PlasmaExtras.MenuItem {
                    text: "Nouvelle fenêtre"
                    icon: "window-new"
                    onClicked: tasksModel.requestNewInstance(tache.indexModele())
                }
                PlasmaExtras.MenuItem {
                    text: tache.epingle ? "Retirer du dock" : "Garder dans le dock"
                    icon: tache.epingle ? "window-unpin" : "window-pin"
                    onClicked: {
                        const url = tache.model.LauncherUrlWithoutIcon;
                        if (tache.epingle) {
                            tasksModel.requestRemoveLauncher(url);
                        } else {
                            tasksModel.requestAddLauncher(url);
                        }
                    }
                }
                PlasmaExtras.MenuItem {
                    visible: !tache.model.IsLauncher
                    text: "Fermer"
                    icon: "window-close"
                    onClicked: tasksModel.requestClose(tache.indexModele())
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
    onHeightChanged: Qt.callLater(masquerFondPanneau)

    Component.onDestruction: {
        for (const item of fondsMasques) {
            if (item) {
                item.opacity = 1;
            }
        }
    }
}
