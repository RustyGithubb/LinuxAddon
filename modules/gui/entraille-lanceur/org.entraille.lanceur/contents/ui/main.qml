// Entraille — lanceur centré façon Spotlight (inspiré de la recherche Ctrl+Espace de WorkTable).
// La touche Windows (ou un clic sur l'icône de la barre) ouvre une fenêtre plein écran transparente
// (sans flou) : voile léger, palette de recherche centrée à 16 % du haut. Recherche : moteur de KRunner (Milou).
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.milou as Milou
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.private.sessions as Sessions
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    // --- Réglages (valeurs de la palette de WorkTable) -----------------------
    // Valeurs entre doubles arobases : variables du thème (module entraille-variables), écrites par install.sh.
    readonly property int largeur: @@largeur_spotlight@@
    readonly property real hauteurRelative: @@position_spotlight@@     // position verticale de la palette
    readonly property int rayon: @@rayon_spotlight@@
    readonly property int marge: @@marge_spotlight@@
    readonly property int fondu: @@fondu_spotlight@@                 // ms : ouverture / fermeture
    // Même matière que la pilule et le dock (entraille-ilot, entraille-dock) : noir de l'îlot, liseré blanc
    // « contour_alpha », textes de l'îlot.
    readonly property color texte: "@@texte_ilot@@"
    // Gris éclairci en verre dégradé : illisible sinon en bas des surfaces, presque sans teinte.
    readonly property color texteDoux: "@@matiere@@" === "verre_degrade" ? Qt.tint("@@texte_doux_ilot@@", "#b3ffffff") : "@@texte_doux_ilot@@"
    readonly property color contour: Qt.rgba(1, 1, 1, @@contour_alpha@@)
    readonly property color selection: Qt.rgba(1, 1, 1, @@selection_spotlight@@)
    readonly property color trait: Qt.rgba(1, 1, 1, @@trait_spotlight@@)
    // -------------------------------------------------------------------------

    // --- Mots-clés → tags (principe de WorkTable) ------------------------------
    // Un mot-clé suivi d'une espace devient un tag qui précise la recherche.
    // Un seul tag de source à la fois ; un tag de type de fichier peut s'y ajouter (fichiers seulement).
    readonly property var sources: [
        { nom: "Applis", actif: @@source_applis@@, runner: "krunner_services", mots: ["app", "apps", "appli", "applis", "application", "applications"] },
        { nom: "Fichiers", actif: @@source_fichiers@@, runner: "baloosearch", mots: ["fichier", "fichiers", "fic", "file", "files"] },
        { nom: "Dossiers", actif: @@source_dossiers@@, runner: "krunner_placesrunner", mots: ["dossier", "dossiers", "lieu", "lieux"] },
        { nom: "Réglages", actif: @@source_reglages@@, runner: "krunner_systemsettings", mots: ["reglage", "reglages", "param", "parametres", "settings"] },
        { nom: "Calcul", actif: @@source_calcul@@, runner: "calculator", mots: ["calc", "calcul"] },
        { nom: "Conversion", actif: @@source_conversion@@, runner: "unitconverter", mots: ["conv", "conversion", "convertir"] },
        { nom: "Fenêtres", actif: @@source_fenetres@@, runner: "windows", mots: ["fen", "fenetre", "fenetres"] },
        { nom: "Commande", actif: @@source_commande@@, runner: "krunner_shell", mots: ["cmd", "commande", "shell"] },
        { nom: "Récents", actif: @@source_recents@@, runner: "krunner_recentdocuments", mots: ["recent", "recents"] },
        { nom: "Web", actif: @@source_web@@, runner: "krunner_webshortcuts", mots: ["web"] }
    ].filter(s => s.actif)    // sources désactivées : mot-clé ignoré
    readonly property var types: [
        { nom: "PDF", ext: [".pdf"], mots: ["pdf"] },
        { nom: "PNG", ext: [".png"], mots: ["png"] },
        { nom: "JPG", ext: [".jpg", ".jpeg"], mots: ["jpg", "jpeg"] },
        { nom: "Documents", ext: [".doc", ".docx", ".odt"], mots: ["doc", "docx", "odt"] }
    ]
    property var tags: []     // éléments de « sources » ou de « types », dans l'ordre d'ajout

    // Source interrogée : celle du tag ; un tag de type seul implique les fichiers ; sinon tout.
    readonly property string runnerActif: {
        let r = "";
        for (const t of tags) {
            if (t.runner) {
                r = t.runner;
            } else if (t.ext && r === "") {
                r = "baloosearch";
            }
        }
        return r;
    }
    readonly property var extensions: {
        for (const t of tags) {
            if (t.ext) {
                return t.ext;
            }
        }
        return [];
    }
    onExtensionsChanged: filtre.invalidateFilter()

    function normaliser(m) {
        // Minuscules et sans accents (« Réglage » = « reglage »).
        return m.toLowerCase()
            .replace(/[éèêë]/g, "e").replace(/[àâä]/g, "a").replace(/[îï]/g, "i")
            .replace(/[ôö]/g, "o").replace(/[ùûü]/g, "u").replace(/ç/g, "c");
    }

    function definition(m) {
        const n = normaliser(m);
        for (const d of sources.concat(types)) {
            if (d.mots.indexOf(n) >= 0) {
                return d;
            }
        }
        return null;
    }

    // Ajoute un tag en respectant les règles (une source, un type, type ⇒ fichiers).
    function ajouterTag(liste, d) {
        let l = liste;
        if (d.runner) {
            l = l.filter(t => !t.runner && !(t.ext && d.runner !== "baloosearch"));
        } else {
            l = l.filter(t => !t.ext && !(t.runner && t.runner !== "baloosearch"));
        }
        l.push(d);
        return l;
    }

    // Transforme en tags les mots-clés déjà suivis d'une espace (le mot en cours de frappe est ignoré).
    function absorber() {
        const mots = champ.text.split(" ");
        if (mots.length < 2) {
            return;
        }
        let liste = tags.slice();
        const reste = [];
        let change = false;
        for (let k = 0; k < mots.length - 1; k++) {
            const d = mots[k] !== "" ? definition(mots[k]) : null;
            if (d) {
                liste = ajouterTag(liste, d);
                change = true;
            } else {
                reste.push(mots[k]);
            }
        }
        if (!change) {
            return;
        }
        reste.push(mots[mots.length - 1]);
        tags = liste;
        champ.text = reste.join(" ").replace(/^ +/, "");
        champ.cursorPosition = champ.text.length;
    }

    // --- Heure et alimentation -------------------------------------------------
    property date maintenant: new Date()
    Timer {
        interval: 1000
        repeat: true
        running: fenetre.visible
        triggeredOnStart: true
        onTriggered: root.maintenant = new Date()
    }

    Sessions.SessionManagement {
        id: session
    }
    // Boutons d'alimentation : icône, nom, action, disponibilité. Les trois derniers passent par
    // la confirmation habituelle de KDE.
    readonly property color vert: Qt.rgba(@@vert:qml@@, 1)
    readonly property color orange: Qt.rgba(@@orange:qml@@, 1)
    readonly property color rouge: Qt.rgba(@@rouge:qml@@, 1)
    readonly property color encre: Qt.rgba(@@glyphe:qml@@, 1)    // symbole des ronds au survol
    // Symboles tracés dans une case de 14 × 14 (trait fin), comme les boutons de l'écran de verrouillage.
    readonly property var alimentation: [
        { nom: "Verrouiller", couleur: vert, action: () => session.lock(), ok: session.canLock && @@alim_verrouiller@@,
          trace: "M 4.2 6.6 L 9.8 6.6 L 9.8 10.8 L 4.2 10.8 Z M 5.4 6.6 L 5.4 5.1 A 1.6 1.6 0 0 1 8.6 5.1 L 8.6 6.6" },
        { nom: "Veille", couleur: vert, action: () => session.suspend(), ok: session.canSuspend && @@alim_veille@@,
          trace: "M 8.4 3.1 A 4 4 0 1 0 10.9 8.7 A 3.3 3.3 0 0 1 8.4 3.1 Z" },
        { nom: "Déconnexion", couleur: orange, action: () => session.requestLogout(), ok: session.canLogout && @@alim_deconnexion@@,
          trace: "M 6.4 3.6 L 3.8 3.6 L 3.8 10.4 L 6.4 10.4 M 6 7 L 10.6 7 M 8.8 5.2 L 10.6 7 L 8.8 8.8" },
        { nom: "Redémarrer", couleur: orange, action: () => session.requestReboot(), ok: session.canReboot && @@alim_redemarrer@@,
          trace: "M 10.3 5.1 A 3.8 3.8 0 1 0 10.8 7.6 M 10.6 2.9 L 10.3 5.1 L 8.1 4.9" },
        { nom: "Éteindre", couleur: rouge, action: () => session.requestShutdown(), ok: session.canShutdown && @@alim_eteindre@@,
          trace: "M 4.9 4.6 A 3.7 3.7 0 1 0 9.1 4.6 M 7 2.9 L 7 7" }
    ]
    property string survolAlimentation: ""   // nom du rond survolé (affiché à la place de la date)

    // Commandes tapées dans la barre (texte entier, sans tag) : proposées en première ligne.
    readonly property var commandes: [
        { mot: "shutdown", nom: "Éteindre l'ordinateur", couleur: rouge, action: () => session.requestShutdown() },
        { mot: "restart", nom: "Redémarrer l'ordinateur", couleur: orange, action: () => session.requestReboot() },
        { mot: "sleep", nom: "Mettre en veille", couleur: vert, action: () => session.suspend() }
    ]
    function trouverCommande(t) {
        if (tags.length > 0) {
            return null;
        }
        const n = normaliser(t.trim());
        for (const c of commandes) {
            if (c.mot === n) {
                return c;
            }
        }
        return commandeMinuteur(n);
    }
    // Minuteur de l'îlot (entraille-ilot) : « timer 10 » (minutes), « timer 90s », « timer 1h30 », « timer 2:30 »,
    // « timer stop » ; « minuteur » marche aussi.
    function dureeMinuteur(d) {
        let m = d.match(/^(\d+):([0-5]\d)$/);
        if (m) {
            return (m[1] * 60 + Number(m[2])) * 1000;
        }
        m = d.match(/^(\d+)\s*(?:m|mn|min|mins|minutes?)?$/);
        if (m) {
            return m[1] * 60000;
        }
        m = d.match(/^(?:(\d+)\s*h)?\s*(?:(\d+)\s*(?:m|mn|min)?)?\s*(?:(\d+)\s*s(?:ec)?)?$/);
        return m ? ((m[1] || 0) * 3600 + (m[2] || 0) * 60 + Number(m[3] || 0)) * 1000 : 0;
    }
    function commandeMinuteur(n) {
        const m = n.match(/^(?:timer|minuteur)\s+(.+)$/);
        if (!m) {
            return null;
        }
        if (/^(stop|off|annuler|arreter)$/.test(m[1])) {
            return { nom: "Arrêter le minuteur", couleur: rouge, action: () => ecrireMinuteur("") };
        }
        const d = /^\d+\s*s(ec)?$/.test(m[1]) ? parseInt(m[1]) * 1000 : dureeMinuteur(m[1]);
        if (!(d > 0 && d <= 86400000)) {
            return null;
        }
        const h = Math.floor(d / 3600000), min = Math.floor(d / 60000) % 60, s = d / 1000 % 60;
        const texte = [h ? h + " h" : "", min ? min + " min" : "", s ? s + " s" : ""].filter(x => x !== "").join(" ");
        return { nom: "Minuteur de " + texte, couleur: orange,
                 action: () => ecrireMinuteur([Date.now() + d, d, 0].join(";")) };
    }
    // État du minuteur (chiffres et points-virgules seulement), écrit dans la configuration de chaque pilule.
    function ecrireMinuteur(etat) {
        commandesHote.connectSource("$(command -v qdbus-qt6 || command -v qdbus6 || echo qdbus) org.kde.plasmashell "
            + "/PlasmaShell org.kde.PlasmaShell.evaluateScript 'panels().forEach(function (p) { "
            + "p.widgets(\"org.entraille.ilot\").forEach(function (w) { w.currentConfigGroup = [\"General\"]; "
            + "w.writeConfig(\"minuteur\", \"" + etat + "\"); }); });'");
    }
    P5Support.DataSource {
        id: commandesHote
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }
    readonly property var commande: trouverCommande(champ.text)

    function executer(c) {
        fermer();
        c.action();
    }

    function retirerTag(i) {
        const l = tags.slice();
        l.splice(i, 1);
        tags = l;
        champ.forceActiveFocus();
    }

    preferredRepresentation: compactRepresentation
    activationTogglesExpanded: false
    fullRepresentation: Item {}
    // Plasma ouvre parfois d'office la fenêtre du widget (vide ici) sous l'icône : on la referme
    // aussitôt, seule la palette centrée doit apparaître.
    onExpandedChanged: {
        if (root.expanded) {
            root.expanded = false;
        }
    }

    // Touche Windows : plasmashell active le lanceur de la barre.
    Connections {
        target: Plasmoid
        function onActivated() {
            root.basculer();
        }
    }

    compactRepresentation: MouseArea {
        // Icône cachée (réglage « iconeCachee », posé par entraille-ilot) : largeur nulle, touche Windows seule.
        readonly property bool cachee: Plasmoid.configuration.iconeCachee
        visible: !cachee
        Layout.minimumWidth: cachee ? 0 : Kirigami.Units.iconSizes.small
        Layout.preferredWidth: cachee ? 0 : height
        Layout.maximumWidth: cachee ? 0 : -1
        onClicked: root.basculer()
        Kirigami.Icon {
            anchors.fill: parent
            anchors.margins: Math.round(parent.height * 0.15)
            source: "search"
            isMask: true
            color: root.texte
        }
    }

    function basculer() {
        if (fenetre.visible) {
            fermer();
        } else {
            champ.text = "";
            tags = [];
            scene.opacity = 0;
            // Même écran que la barre.
            for (const e of Qt.application.screens) {
                if (e.name === root.Screen.name) {
                    fenetre.screen = e;
                }
            }
            fenetre.x = root.Screen.virtualX;
            fenetre.y = root.Screen.virtualY;
            fenetre.width = root.Screen.width;
            fenetre.height = root.Screen.height;
            fenetre.showFullScreen();
            fenetre.requestActivate();
        }
    }

    function fermer() {
        if (fenetre.visible && !sortie.running) {
            entree.stop();
            sortie.start();
        }
    }

    function lancer(i) {
        if (i < 0 || i >= liste.count || !liste.get(i)) {
            return;
        }
        modele.run(filtre.mapToSource(filtre.index(liste.get(i).source, 0)));
        fermer();
    }

    // --- Résultats affichés : 10 au plus, fenêtres ouvertes d'abord, puis applis, puis le reste
    // (ordre de KRunner gardé dans chaque groupe). ---
    readonly property int maxResultats: 10
    function priorite(ident, categorie) {
        if (ident.startsWith("windows") || categorie === "Fenêtres") {
            return 0;
        }
        if (ident.startsWith("krunner_services") || categorie === "Applications") {
            return 1;
        }
        return 2;
    }
    function ranger() {
        const lignes = [];
        for (let k = 0; k < lecteur.count; k++) {
            const o = lecteur.objectAt(k);
            if (o) {
                lignes.push({ source: k, rang: k, prio: root.priorite(o.ident, o.categorie), category: o.categorie });
            }
        }
        lignes.sort((a, b) => a.prio - b.prio || a.rang - b.rang);
        const avant = resultats.currentIndex;
        const surCommande = root.commande !== null && avant < 0;   // ligne de commande choisie
        liste.clear();
        for (const l of lignes.slice(0, root.maxResultats)) {
            liste.append({ source: l.source, category: l.category });
        }
        // Sélection gardée si elle existe encore ; sinon la première ligne (ou la commande).
        resultats.currentIndex = surCommande ? -1 : (avant >= 0 && avant < liste.count ? avant : (liste.count > 0 ? 0 : -1));
    }
    ListModel {
        id: liste
    }
    // Lit les lignes de KRunner (après le filtre d'extension) pour les classer.
    Instantiator {
        id: lecteur
        model: filtre
        delegate: QtObject {
            required property var model
            readonly property string ident: String(model.id || "")
            readonly property string categorie: String(model.category || "")
            readonly property string titre: String(model.display || "")
            readonly property string detail: String(model.subtext || "")
            readonly property var icone: model.decoration
        }
        onObjectAdded: Qt.callLater(root.ranger)
        onObjectRemoved: Qt.callLater(root.ranger)
    }
    // KRunner réordonne ses lignes à mesure que les résultats arrivent : on reclasse.
    Connections {
        target: filtre
        function onRowsMoved() { Qt.callLater(root.ranger); }
        function onModelReset() { Qt.callLater(root.ranger); }
        function onLayoutChanged() { Qt.callLater(root.ranger); }
        function onDataChanged() { Qt.callLater(root.ranger); }
    }

    function touche(e) {
        const n = resultats.count;
        const i = resultats.currentIndex;
        const min = commande ? -1 : 0;        // -1 = ligne de commande (shutdown, restart, sleep)
        if (e.key === Qt.Key_Escape) {
            fermer();
        } else if (e.key === Qt.Key_Backspace && champ.text === "" && tags.length > 0) {
            retirerTag(tags.length - 1);      // Retour arrière dans un champ vide : retire le dernier tag
        } else if (e.key === Qt.Key_Down && (n > 0 || commande)) {
            resultats.currentIndex = i + 1 < n ? i + 1 : min;
        } else if (e.key === Qt.Key_Up && (n > 0 || commande)) {
            resultats.currentIndex = i - 1 >= min ? i - 1 : n - 1;
        } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
            if (i < 0 && commande) {
                executer(commande);
            } else {
                lancer(i);
            }
        } else {
            return;
        }
        e.accepted = true;
    }

    // Fenêtre plein écran transparente, sans décoration ni flou, sur l'écran de la barre.
    Window {
        id: fenetre
        visible: false
        color: "transparent"
        flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
        // Créée d'emblée à la taille de l'écran : pas d'image intermédiaire en haut à gauche.
        width: root.Screen.width
        height: root.Screen.height
        onVisibleChanged: {
            if (visible) {
                champ.forceActiveFocus();
                attentePleinEcran.restart();
            }
        }
        // Le fondu ne démarre qu'une fois la fenêtre en plein écran (ou après 150 ms au plus).
        onVisibilityChanged: {
            if (fenetre.visibility === Window.FullScreen && attentePleinEcran.running) {
                attentePleinEcran.stop();
                entree.start();
            }
        }
        Timer {
            id: attentePleinEcran
            interval: 150
            onTriggered: entree.start()
        }
        // Clic dans une autre fenêtre ou sur un autre écran : fermeture.
        onActiveChanged: {
            if (!active && visible) {
                root.fermer();
            }
        }

        Item {
            id: scene
            anchors.fill: parent
            opacity: 0

            NumberAnimation {
                id: entree
                onStarted: palette.montree = true
                target: scene
                property: "opacity"
                to: 1
                duration: root.fondu
                easing.type: Easing.OutCubic
            }
            SequentialAnimation {
                id: sortie
                onStarted: palette.montree = false
                NumberAnimation {
                    target: scene
                    property: "opacity"
                    to: 0
                    duration: root.fondu
                    easing.type: Easing.InCubic
                }
                ScriptAction {
                    script: {
                        fenetre.close();
                        echellePalette.placer(echellePalette.cible);
                    }
                }
            }

            // Voile léger ; un clic à côté de la palette ferme.
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, @@voile_spotlight@@)
            }
            MouseArea {
                anchors.fill: parent
                onClicked: root.fermer()
            }

            Rectangle {
                id: palette
                // Apparition : léger agrandissement sur le ressort commun, en plus du fondu.
                property bool montree: false
                transformOrigin: Item.Top
                scale: echellePalette.valeur
                Ressort {
                    id: echellePalette
                    cible: palette.montree ? 1 : 0.96
                    reponse: palette.montree ? 300 : 200
                    amortissement: palette.montree ? 0.72 : 1
                    seuil: 0.0005
                }
                width: Math.min(root.largeur, scene.width - 40)
                height: colonne.implicitHeight + 2 * root.marge
                x: Math.round((scene.width - width) / 2)
                y: Math.round(scene.height * root.hauteurRelative)
                radius: root.rayon
                // Fond dessiné par la matière du thème (ci-dessous) ; ici le liseré seul.
                color: "transparent"
                border.width: 1
                border.color: root.contour

                // Matière du thème (Matiere.qml, copié depuis entraille-variables) : même matière que la pilule
                // et le dock, avec l'ombre commune (taille entière). Sous le liseré, qu'elle ne recouvre pas.
                Matiere {
                    id: matiere
                    anchors.fill: parent
                    anchors.margins: palette.border.width
                    rayon: root.rayon - palette.border.width
                    alphaOpaque: @@opacite_spotlight@@
                    ecran: Plasmoid.containment.screen
                    // Aquarelle : la fenêtre couvre tout l'écran, la position de la palette y est celle à l'écran.
                    positionEcran: Qt.point(palette.x + x, palette.y + y)
                    tailleEcran: Qt.size(scene.width, scene.height)
                }

                MouseArea {
                    anchors.fill: parent      // les clics dans la palette ne la ferment pas
                }

                ColumnLayout {
                    id: colonne
                    x: root.marge
                    y: root.marge
                    width: parent.width - 2 * root.marge
                    spacing: 10

                    // Ligne de saisie : loupe + champ.
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Kirigami.Icon {
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                            source: "search"
                            isMask: true
                            color: root.texteDoux
                        }
                        // Tags.
                        Repeater {
                            model: root.tags
                            delegate: Rectangle {
                                id: tag
                                required property var modelData
                                required property int index
                                Layout.preferredHeight: 26
                                Layout.preferredWidth: contenuTag.implicitWidth + 22
                                radius: height / 2
                                color: Qt.rgba(1, 1, 1, zoneTag.containsMouse ? @@tuile_survol_alpha@@ : @@tuile_alpha@@)   // tuiles de l'îlot
                                border.width: 1
                                border.color: root.contour
                                Row {
                                    id: contenuTag
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Texte {
                                        text: tag.modelData.nom
                                        color: root.texte
                                        font.pixelSize: 13
                                    }
                                    Texte {
                                        text: "✕"
                                        color: root.texteDoux
                                        font.pixelSize: 11
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                                MouseArea {
                                    id: zoneTag
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.retirerTag(tag.index)
                                }
                            }
                        }
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32
                            TextInput {
                                id: champ
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                font.pixelSize: @@police_champ_spotlight@@
                                color: root.texte
                                selectionColor: "@@selection@@"
                                selectedTextColor: root.texte
                                clip: true
                                Keys.onPressed: e => root.touche(e)
                                onTextChanged: {
                                    root.absorber();
                                    resultats.currentIndex = root.trouverCommande(champ.text) ? -1 : 0;
                                    resultats.positionViewAtBeginning();
                                }
                            }
                            Texte {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: champ.text === ""
                                text: root.tags.length > 0 ? "Ajouter un mot…" : "Rechercher une appli, un fichier, un réglage…"
                                font.pixelSize: @@police_champ_spotlight@@
                                color: root.texteDoux
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: root.trait
                        visible: resultats.count > 0 || aucun.visible || root.commande !== null
                    }

                    // Commande tapée (shutdown, restart, sleep).
                    Item {
                        id: ligneCommande
                        readonly property bool courante: resultats.currentIndex < 0
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        visible: root.commande !== null
                        Rectangle {
                            anchors.fill: parent
                            radius: 8
                            color: ligneCommande.courante ? root.selection : "transparent"
                        }
                        Rectangle {
                            x: 16
                            anchors.verticalCenter: parent.verticalCenter
                            width: 12
                            height: 12
                            radius: 6
                            color: root.commande ? root.commande.couleur : "transparent"
                            border.width: 1
                            border.color: Qt.rgba(0, 0, 0, @@bord_bouton_alpha@@)
                        }
                        Texte {
                            x: 44
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.commande ? root.commande.nom : ""
                            color: root.texte
                            font.pixelSize: @@police_resultats_spotlight@@
                        }
                        Texte {
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            visible: ligneCommande.courante
                            text: "Entrée ↵"
                            color: root.texteDoux
                            font.pixelSize: 11
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: resultats.currentIndex = -1
                            onClicked: root.executer(root.commande)
                        }
                    }

                    ListView {
                        id: resultats
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(contentHeight, scene.height * @@hauteur_resultats@@)
                        visible: count > 0
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        highlightMoveDuration: 0
                        currentIndex: 0
                        model: liste
                        KItemModels.KSortFilterProxyModel {
                            id: filtre
                            sourceModel: Milou.ResultsModel {
                                id: modele
                                queryString: champ.text
                                singleRunner: root.runnerActif
                                limit: 30
                            }
                            // Tag de type (pdf, png…) : seulement les fichiers de cette extension.
                            filterRowCallback: (ligne, parent) => {
                                if (root.extensions.length === 0) {
                                    return true;
                                }
                                const nom = String(modele.data(modele.index(ligne, 0, parent), Qt.DisplayRole) || "").toLowerCase();
                                return root.extensions.some(e => nom.endsWith(e));
                            }
                        }

                        section.property: "category"
                        section.criteria: ViewSection.FullString
                        section.delegate: Texte {
                            required property string section
                            width: ListView.view.width
                            height: 26
                            leftPadding: 8
                            verticalAlignment: Text.AlignBottom
                            bottomPadding: 4
                            text: section.toUpperCase()
                            color: root.texteDoux
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }

                        delegate: Item {
                            id: ligne
                            required property int index
                            required property int source
                            readonly property var ligneSource: lecteur.objectAt(source)
                            readonly property var model: ({
                                display: ligneSource ? ligneSource.titre : "",
                                subtext: ligneSource ? ligneSource.detail : "",
                                decoration: ligneSource ? ligneSource.icone : "",
                                category: ligneSource ? ligneSource.categorie : ""
                            })
                            readonly property bool courante: ListView.isCurrentItem
                            width: ListView.view.width
                            height: 40

                            Rectangle {
                                anchors.fill: parent
                                radius: 8
                                color: ligne.courante ? root.selection : "transparent"
                            }
                            Kirigami.Icon {
                                x: 8
                                anchors.verticalCenter: parent.verticalCenter
                                width: 26
                                height: 26
                                source: ligne.model.decoration
                            }
                            Column {
                                x: 44
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - x - (ligne.courante ? 80 : 10)
                                Texte {
                                    width: parent.width
                                    text: ligne.model.display || ""
                                    color: root.texte
                                    font.pixelSize: @@police_resultats_spotlight@@
                                    elide: Text.ElideRight
                                }
                                // Pas de sous-titre pour les applis : le nom seul, centré à côté de l'icône.
                                Texte {
                                    width: parent.width
                                    text: ligne.model.category === "Applications" ? "" : (ligne.model.subtext || "")
                                    visible: text !== ""
                                    color: root.texteDoux
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }
                            }
                            Texte {
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                visible: ligne.courante
                                text: "Entrée ↵"
                                color: root.texteDoux
                                font.pixelSize: 11
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onPositionChanged: resultats.currentIndex = ligne.index
                                onClicked: root.lancer(ligne.index)
                            }
                        }
                    }

                    // Rien trouvé.
                    Column {
                        id: aucun
                        Layout.fillWidth: true
                        visible: champ.text.trim() !== "" && resultats.count === 0 && !modele.querying && root.commande === null
                        topPadding: 6
                        bottomPadding: 6
                        spacing: 4
                        Texte {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: "Aucun résultat"
                            color: root.texte
                            font.pixelSize: @@police_resultats_spotlight@@
                        }
                        Texte {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: "Essaie un nom d'appli, « 12*4 », « 10 km en miles »…"
                            color: root.texteDoux
                            font.pixelSize: 12
                        }
                    }

                    // Séparation avant la rangée du bas.
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: root.trait
                    }

                    // Heure et date à gauche, pastilles d'alimentation à droite.
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 2
                        spacing: 8
                        Texte {
                            visible: @@heure_spotlight@@
                            text: Qt.formatTime(root.maintenant, "HH:mm")
                            color: root.texte
                            font.pixelSize: 22
                            font.weight: Font.DemiBold
                        }
                        // Date (majuscule en tête, comme l'écran de verrouillage) ; nom de l'action au survol d'un rond.
                        Texte {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            text: root.survolAlimentation !== "" ? root.survolAlimentation
                                : @@heure_spotlight@@ ? (d => d.charAt(0).toUpperCase() + d.slice(1))(root.maintenant.toLocaleDateString(Qt.locale(), "dddd d MMMM")) : ""
                            color: root.texteDoux
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                        // Ronds d'alimentation (DA de l'écran de verrouillage et des boutons de fenêtre) : symbole
                        // fin, discret au repos, net au survol de la rangée.
                        Row {
                            id: ronds
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 12
                            Repeater {
                                model: root.alimentation
                                delegate: Item {
                                    id: bouton
                                    required property var modelData
                                    visible: modelData.ok
                                    width: 34
                                    height: 34
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: width / 2
                                        color: zoneBouton.pressed ? Qt.darker(bouton.modelData.couleur, 1.25) : bouton.modelData.couleur
                                        border.width: 1
                                        border.color: Qt.rgba(0, 0, 0, @@bord_bouton_alpha@@)
                                    }
                                    Shape {
                                        anchors.fill: parent
                                        preferredRendererType: Shape.CurveRenderer
                                        transform: Scale { xScale: bouton.width / 14; yScale: bouton.height / 14 }
                                        ShapePath {
                                            strokeColor: root.survolAlimentation !== "" ? root.encre : Qt.darker(bouton.modelData.couleur, 1.7)
                                            strokeWidth: 0.9
                                            fillColor: "transparent"
                                            capStyle: ShapePath.RoundCap
                                            joinStyle: ShapePath.RoundJoin
                                            PathSvg { path: bouton.modelData.trace }
                                        }
                                    }
                                    MouseArea {
                                        id: zoneBouton
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onContainsMouseChanged: root.survolAlimentation = containsMouse ? bouton.modelData.nom
                                            : (root.survolAlimentation === bouton.modelData.nom ? "" : root.survolAlimentation)
                                        onClicked: {
                                            root.survolAlimentation = "";
                                            root.fermer();
                                            bouton.modelData.action();
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
