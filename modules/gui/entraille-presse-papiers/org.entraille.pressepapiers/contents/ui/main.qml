// Entraille — historique du presse-papiers (Windows+V), même palette que le lanceur (entraille-lanceur).
// Données : historique de KDE (Klipper), rien n'est stocké ici. Le widget n'a pas d'icône : seul son raccourci
// l'ouvre. Lignes et images créées à l'ouverture seulement.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.private.clipboard as PressePapiers

PlasmoidItem {
    id: root

    // Valeurs entre doubles arobases : variables du thème (module entraille-variables), écrites par install.sh.
    readonly property color texte: "@@texte_ilot@@"
    // Gris éclairci en verre dégradé : illisible sinon en bas des surfaces, presque sans teinte.
    readonly property color texteDoux: "@@matiere@@" === "verre_degrade" ? Qt.tint("@@texte_doux_ilot@@", "#b3ffffff") : "@@texte_doux_ilot@@"
    readonly property color contour: Qt.rgba(1, 1, 1, @@contour_alpha@@)
    readonly property int marge: @@marge_spotlight@@
    readonly property int rayon: @@rayon_spotlight@@
    readonly property int fondu: @@fondu_spotlight@@
    readonly property int typeImage: 4        // rôle « type » de Klipper : 2 texte, 4 image, 8 fichiers

    property bool favoris: false              // onglet « Favoris »

    preferredRepresentation: compactRepresentation
    activationTogglesExpanded: false
    fullRepresentation: Item {}
    onExpandedChanged: {
        if (root.expanded) {
            root.expanded = false;
        }
    }
    compactRepresentation: Item {
        visible: false
        Layout.minimumWidth: 0
        Layout.preferredWidth: 0
        Layout.maximumWidth: 0
    }
    Connections {
        target: Plasmoid
        function onActivated() {
            root.basculer();
        }
    }

    PressePapiers.HistoryModel {
        id: historique
        starredOnly: root.favoris
    }

    function basculer() {
        if (fenetre.visible) {
            fermer();
            return;
        }
        champ.text = "";
        favoris = false;
        scene.opacity = 0;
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
    function fermer() {
        if (fenetre.visible && !sortie.running) {
            entree.stop();
            sortie.start();
        }
    }
    // Remet l'élément en tête : il redevient le contenu du presse-papiers, à coller avec Ctrl+V.
    function choisir(ligne) {
        if (ligne) {
            historique.moveToTop(ligne.model.uuid);
            fermer();
        }
    }
    function supprimer(ligne) {
        if (ligne) {
            const i = liste.currentIndex;
            historique.remove(ligne.model.uuid);
            liste.currentIndex = Math.min(i, liste.count - 1);
        }
    }
    function epingler(ligne) {
        if (ligne) {
            ligne.model.starred = !ligne.model.starred;
        }
    }
    function touche(e) {
        const n = liste.count;
        if (e.key === Qt.Key_Escape) {
            fermer();
        } else if (e.key === Qt.Key_Down && n > 0) {
            liste.currentIndex = (liste.currentIndex + 1) % n;
        } else if (e.key === Qt.Key_Up && n > 0) {
            liste.currentIndex = (liste.currentIndex + n - 1) % n;
        } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
            choisir(liste.currentItem);
        } else if (e.key === Qt.Key_Tab) {
            favoris = !favoris;
        } else if (e.key === Qt.Key_Delete && champ.cursorPosition === champ.length) {
            supprimer(liste.currentItem);
        } else if (e.key === Qt.Key_D && (e.modifiers & Qt.ControlModifier)) {
            epingler(liste.currentItem);
        } else {
            return;
        }
        e.accepted = true;
    }

    Window {
        id: fenetre
        visible: false
        color: "transparent"
        flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
        width: root.Screen.width
        height: root.Screen.height
        onVisibleChanged: {
            if (visible) {
                champ.forceActiveFocus();
                attentePleinEcran.restart();
            }
        }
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
                width: Math.min(@@largeur_spotlight@@, scene.width - 40)
                height: colonne.implicitHeight + 2 * root.marge
                x: Math.round((scene.width - width) / 2)
                y: Math.round(scene.height * @@position_spotlight@@)
                radius: root.rayon
                color: "transparent"
                border.width: 1
                border.color: root.contour

                Matiere {
                    anchors.fill: parent
                    anchors.margins: palette.border.width
                    rayon: root.rayon - palette.border.width
                    alphaOpaque: @@opacite_spotlight@@
                    ecran: Plasmoid.containment.screen
                    positionEcran: Qt.point(palette.x + x, palette.y + y)
                    tailleEcran: Qt.size(scene.width, scene.height)
                }
                MouseArea {
                    anchors.fill: parent
                }

                ColumnLayout {
                    id: colonne
                    x: root.marge
                    y: root.marge
                    width: parent.width - 2 * root.marge
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Kirigami.Icon {
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                            source: "edit-paste-symbolic"
                            isMask: true
                            color: root.texteDoux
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
                                    liste.currentIndex = 0;
                                    liste.positionViewAtBeginning();
                                }
                            }
                            Texte {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: champ.text === ""
                                text: "Rechercher dans le presse-papiers"
                                color: root.texteDoux
                                font.pixelSize: @@police_champ_spotlight@@
                            }
                        }
                        // Tout / Favoris (Tab).
                        Rectangle {
                            Layout.preferredHeight: 26
                            Layout.preferredWidth: nomOnglet.implicitWidth + 22
                            radius: height / 2
                            color: Qt.rgba(1, 1, 1, zoneOnglet.containsMouse ? @@tuile_survol_alpha@@ : @@tuile_alpha@@)
                            border.width: 1
                            border.color: root.contour
                            Texte {
                                id: nomOnglet
                                anchors.centerIn: parent
                                text: root.favoris ? "★ Favoris" : "Tout"
                                color: root.texte
                                font.pixelSize: 13
                            }
                            MouseArea {
                                id: zoneOnglet
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.favoris = !root.favoris
                            }
                        }
                    }

                    ListView {
                        id: liste
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(contentHeight, scene.height * @@hauteur_resultats@@)
                        visible: count > 0
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        highlightMoveDuration: 0
                        reuseItems: true
                        // Rien en mémoire fenêtre fermée.
                        model: fenetre.visible ? filtre : null
                        onCountChanged: if (currentIndex < 0 && count > 0) currentIndex = 0
                        KItemModels.KSortFilterProxyModel {
                            id: filtre
                            sourceModel: historique
                            filterRoleName: "display"
                            // Texte cherché tel quel : caractères spéciaux neutralisés.
                            filterRegularExpression: RegExp(champ.text.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"), "i")
                        }

                        delegate: Item {
                            id: ligne
                            required property int index
                            required property var model
                            readonly property bool image: Number(model.type) === root.typeImage
                            readonly property bool courante: ListView.isCurrentItem
                            width: ListView.view.width
                            height: image ? 84 : 40

                            Rectangle {
                                anchors.fill: parent
                                radius: 8
                                color: ligne.courante ? Qt.rgba(1, 1, 1, @@selection_spotlight@@) : "transparent"
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onPositionChanged: liste.currentIndex = ligne.index
                                onClicked: root.choisir(ligne)
                            }
                            Texte {
                                visible: !ligne.image
                                x: 10
                                anchors.verticalCenter: parent.verticalCenter
                                width: actions.x - x - 10
                                // Début du texte sur une ligne ; un long contenu n'est jamais mis en page en entier.
                                text: ligne.image ? "" : String(ligne.model.display || "").slice(0, 300).replace(/\s+/g, " ").trim()
                                textFormat: Text.PlainText
                                color: root.texte
                                font.pixelSize: 14
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                            Image {
                                visible: ligne.image
                                x: 10
                                anchors.verticalCenter: parent.verticalCenter
                                width: actions.x - x - 10
                                height: 68
                                horizontalAlignment: Image.AlignLeft
                                fillMode: Image.PreserveAspectFit
                                source: ligne.image ? ligne.model.decoration : ""
                                sourceSize.height: 136
                                cache: false
                                asynchronous: true
                            }
                            Row {
                                id: actions
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4
                                Repeater {
                                    model: [
                                        { icone: ligne.model.starred ? "starred-symbolic" : "non-starred-symbolic", montre: ligne.courante || ligne.model.starred === true, agir: () => root.epingler(ligne) },
                                        { icone: "edit-delete-symbolic", montre: ligne.courante, agir: () => root.supprimer(ligne) }
                                    ]
                                    Item {
                                        required property var modelData
                                        width: 26
                                        height: 26
                                        opacity: modelData.montre ? 1 : 0
                                        Kirigami.Icon {
                                            anchors.centerIn: parent
                                            width: 16
                                            height: 16
                                            source: parent.modelData.icone
                                            isMask: true
                                            color: zone.containsMouse ? root.texte : root.texteDoux
                                        }
                                        MouseArea {
                                            id: zone
                                            anchors.fill: parent
                                            enabled: parent.modelData.montre
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: parent.modelData.agir()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Texte {
                        Layout.fillWidth: true
                        Layout.margins: 8
                        visible: liste.count === 0
                        horizontalAlignment: Text.AlignHCenter
                        text: champ.text !== "" ? "Aucun résultat" : root.favoris ? "Aucun favori" : "Presse-papiers vide"
                        color: root.texteDoux
                        font.pixelSize: 14
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: Qt.rgba(1, 1, 1, @@trait_spotlight@@)
                    }
                    Texte {
                        Layout.fillWidth: true
                        text: "Entrée copier   ·   Suppr retirer   ·   Ctrl+D favori   ·   Tab favoris"
                        color: root.texteDoux
                        font.pixelSize: 12
                    }
                }
            }
        }
    }
}
