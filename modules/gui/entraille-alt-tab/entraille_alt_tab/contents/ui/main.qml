// Entraille — sélecteur de fenêtres (Alt+Tab) : miniatures, chiffre = choix direct, lettres = filtre,
// Suppr = fermer la fenêtre choisie. KWin n'affiche ce sélecteur qu'après 90 ms : un appui bref change de
// fenêtre sans rien dessiner. Tout est créé à l'ouverture et détruit à la fermeture (Instantiator).
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWin

KWin.TabBoxSwitcher {
    id: tabBox

    // Valeurs entre doubles arobases : variables du thème (module entraille-variables), écrites par install.sh.
    readonly property color texte: "@@texte_ilot@@"
    readonly property color texteDoux: "@@texte_doux_ilot@@"
    readonly property int largeurMini: @@largeur_alt_tab@@
    readonly property int rayon: @@rayon_spotlight@@
    readonly property int marge: @@marge_spotlight@@
    readonly property int colonnesMax: 6
    readonly property int rangeesMax: 3

    Instantiator {
        active: tabBox.visible
        delegate: Window {
            id: fenetre
            readonly property rect ecran: tabBox.screenGeometry
            visible: true
            color: "transparent"
            flags: Qt.Popup | Qt.FramelessWindowHint | Qt.X11BypassWindowManagerHint
            width: fond.width
            height: fond.height
            x: ecran.x + Math.round((ecran.width - width) / 2)
            y: ecran.y + Math.round((ecran.height - height) / 2)

            Rectangle {
                id: fond
                readonly property int nombre: grille.count
                // Colonnes : une rangée jusqu'à 5 fenêtres, puis grille ; jamais plus large que 90 % de l'écran.
                readonly property int place: Math.max(1, Math.floor((fenetre.ecran.width * 0.9 - 2 * tabBox.marge) / grille.cellWidth))
                readonly property int colonnes: Math.max(1, Math.min(place, tabBox.colonnesMax, nombre <= 5 ? nombre : Math.ceil(nombre / Math.ceil(nombre / tabBox.colonnesMax))))
                readonly property int rangees: Math.max(1, Math.ceil(nombre / colonnes))
                width: colonnes * grille.cellWidth + 2 * tabBox.marge
                height: Math.min(rangees, tabBox.rangeesMax) * grille.cellHeight + 2 * tabBox.marge + (saisie.visible ? saisie.height : 0)
                radius: tabBox.rayon
                color: Qt.alpha("@@fond_ilot@@", @@opacite_spotlight@@)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, @@contour_alpha@@)
                focus: true

                property string filtre: ""

                function normaliser(m) {
                    return m.toLowerCase().replace(/[éèêë]/g, "e").replace(/[àâä]/g, "a").replace(/[îï]/g, "i")
                        .replace(/[ôö]/g, "o").replace(/[ùûü]/g, "u").replace(/ç/g, "c");
                }
                function convient(titre) {
                    return filtre === "" || normaliser(titre).indexOf(filtre) >= 0;
                }
                // Le modèle de KWin ne se filtre pas : fenêtres écartées estompées, choix porté sur la première qui convient.
                function filtrer(f) {
                    filtre = f;
                    for (let i = 0; f !== "" && i < grille.count; i++) {
                        const c = grille.itemAtIndex(i);
                        if (c && convient(c.titre)) {
                            grille.currentIndex = i;
                            return;
                        }
                    }
                }
                // Rang d'un chiffre, sur le clavier numérique, en QWERTY ou en AZERTY sans Maj (& é " ' ( - è _ ç).
                function rang(touche) {
                    if (touche >= Qt.Key_1 && touche <= Qt.Key_9) {
                        return touche - Qt.Key_1;
                    }
                    const azerty = [0x26, 0xc9, 0x22, 0x27, 0x28, 0x2d, 0xc8, 0x5f, 0xc7];
                    return azerty.indexOf(touche >= 0xe0 && touche <= 0xfe ? touche - 0x20 : touche);
                }
                // KWin transmet les touches sans modificateur ni texte : seul « key » est lisible.
                Keys.onPressed: e => touche(e)
                function touche(e) {
                    const r = rang(e.key);
                    if (r >= 0) {
                        if (r < grille.count) {
                            tabBox.model.activate(r);
                        }
                    } else if (e.key === Qt.Key_Delete) {
                        if (grille.currentItem && grille.currentItem.fermable) {
                            tabBox.model.close(grille.currentIndex);
                        }
                    } else if (e.key === Qt.Key_Backspace) {
                        filtrer(filtre.slice(0, -1));
                    } else if (e.key >= Qt.Key_A && e.key <= Qt.Key_Z) {
                        filtrer(filtre + String.fromCharCode(e.key).toLowerCase());
                    } else if (e.key === Qt.Key_Left) {
                        grille.moveCurrentIndexLeft();
                    } else if (e.key === Qt.Key_Right) {
                        grille.moveCurrentIndexRight();
                    } else if (e.key === Qt.Key_Up) {
                        grille.moveCurrentIndexUp();
                    } else if (e.key === Qt.Key_Down) {
                        grille.moveCurrentIndexDown();
                    } else {
                        return;
                    }
                    e.accepted = true;
                }

                GridView {
                    id: grille
                    x: tabBox.marge
                    y: tabBox.marge
                    width: parent.width - 2 * tabBox.marge
                    height: Math.min(fond.rangees, tabBox.rangeesMax) * cellHeight
                    clip: true
                    interactive: fond.rangees > tabBox.rangeesMax
                    cellWidth: tabBox.largeurMini + 16
                    cellHeight: Math.round(tabBox.largeurMini * 0.625) + 16 + 30
                    keyNavigationWraps: true
                    highlightMoveDuration: 0
                    model: tabBox.model
                    // Lié dans les deux sens, comme les sélecteurs de KDE : une affectation romprait une simple liaison.
                    currentIndex: tabBox.currentIndex
                    onCurrentIndexChanged: tabBox.currentIndex = currentIndex
                    Connections {
                        target: tabBox
                        function onCurrentIndexChanged() {
                            grille.currentIndex = tabBox.currentIndex;
                        }
                    }

                    delegate: Item {
                        id: carte
                        required property int index
                        required property var model
                        readonly property string titre: model.caption || ""
                        readonly property bool fermable: model.closeable === true
                        readonly property bool courante: GridView.isCurrentItem
                        width: grille.cellWidth
                        height: grille.cellHeight
                        opacity: fond.convient(titre) ? 1 : 0.25

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: 10
                            color: Qt.rgba(1, 1, 1, carte.courante ? @@tuile_survol_alpha@@ : survol.hovered ? @@selection_spotlight@@ : 0)
                        }
                        KWin.WindowThumbnail {
                            x: 8
                            y: 8
                            width: tabBox.largeurMini
                            height: Math.round(tabBox.largeurMini * 0.625)
                            wId: carte.model.windowId
                        }
                        // Chiffre : 1 à 9.
                        Rectangle {
                            visible: carte.index < 9
                            x: 12
                            y: 12
                            width: 20
                            height: 20
                            radius: 10
                            color: "@@encre_ilot@@"
                            Text {
                                anchors.centerIn: parent
                                text: carte.index + 1
                                color: tabBox.texte
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }
                        }
                        Rectangle {
                            visible: carte.fermable && survol.hovered
                            x: parent.width - 12 - width
                            y: 12
                            width: 20
                            height: 20
                            radius: 10
                            color: "@@rouge@@"
                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: 12
                                height: 12
                                source: "window-close-symbolic"
                                isMask: true
                                color: "@@encre_ilot@@"
                            }
                            TapHandler {
                                gesturePolicy: TapHandler.ReleaseWithinBounds
                                onTapped: tabBox.model.close(carte.index)
                            }
                        }
                        Row {
                            x: 10
                            y: parent.height - 32
                            width: parent.width - 20
                            height: 24
                            spacing: 6
                            Kirigami.Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 18
                                height: 18
                                source: carte.model.icon
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 24
                                text: carte.titre
                                textFormat: Text.PlainText
                                color: carte.courante ? tabBox.texte : tabBox.texteDoux
                                font.pixelSize: 13
                                elide: Text.ElideRight
                            }
                        }
                        HoverHandler {
                            id: survol
                        }
                        TapHandler {
                            gesturePolicy: TapHandler.DragThreshold
                            onTapped: tabBox.model.activate(carte.index)
                        }
                    }
                }
                Text {
                    id: saisie
                    visible: fond.filtre !== ""
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 6
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 24
                    verticalAlignment: Text.AlignVCenter
                    text: fond.filtre
                    color: tabBox.texte
                    font.pixelSize: 15
                }
                Text {
                    anchors.centerIn: parent
                    visible: grille.count === 0
                    text: "Aucune fenêtre"
                    color: tabBox.texteDoux
                    font.pixelSize: 13
                }
            }
        }
    }
}
