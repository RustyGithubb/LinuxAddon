// Bouton de l'écran de déconnexion : disque et symbole tracé dans la DA des boutons de fenêtre (comme
// l'écran de verrouillage et Spotlight). Nom non affiché : lu par les lecteurs d'écran. Anneau clair : bouton choisi au clavier.
import QtQuick
import QtQuick.Shapes
import QtQuick.Templates as T

import "timer.js" as AutoTriggerTimer

T.AbstractButton {
    id: b

    // Couleur du disque ; sans couleur (« neutre »), voile clair des contrôles de l'îlot.
    property bool neutre: true
    property color couleur: "@@texte_ilot@@"
    property string trace: ""   // tracé SVG dans une case de 14 × 14
    signal voisin(int sens)

    readonly property int disque: @@rond_grand@@
    readonly property color encre: neutre ? "@@texte_ilot@@" : (hovered || activeFocus ? "@@glyphe@@" : Qt.darker(couleur, 1.7))

    implicitWidth: disque + 10
    implicitHeight: disque + 10
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: text.replace(/\s*\(&.\)/, "").replace(/&(.)/, "$1")

    // Toute touche arrête le compte à rebours (sur tous les écrans).
    Keys.onPressed: event => {
        AutoTriggerTimer.cancelAutoTrigger();
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            event.accepted = true;
            b.clicked();
        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
            event.accepted = true;
            b.voisin(event.key === Qt.Key_Left ? -1 : 1);
        }
    }

    contentItem: Item {
        Rectangle { // anneau du bouton choisi
            anchors.centerIn: rond
            width: b.disque + 10
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 2
            border.color: "@@texte_ilot@@"
            opacity: b.activeFocus ? 0.85 : 0
            Behavior on opacity { NumberAnimation { duration: @@duree_rapide@@ } }
        }
        Rectangle {
            id: rond
            anchors.horizontalCenter: parent.horizontalCenter
            y: 5
            width: b.disque
            height: b.disque
            radius: width / 2
            color: b.neutre ? Qt.rgba(1, 1, 1, b.hovered ? @@controle_survol_alpha@@ : @@controle_alpha@@)
                            : (b.pressed ? Qt.darker(b.couleur, 1.25) : b.couleur)
            border.width: b.neutre ? 0 : 1
            border.color: Qt.rgba(0, 0, 0, @@bord_bouton_alpha@@)
            opacity: b.neutre && b.pressed ? 0.7 : 1
            Behavior on color { ColorAnimation { duration: @@duree_rapide@@ } }
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                transform: Scale { xScale: rond.width / 14; yScale: rond.height / 14 }
                ShapePath {
                    strokeColor: b.encre
                    strokeWidth: 0.8
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathSvg { path: b.trace }
                }
            }
        }
    }
}
