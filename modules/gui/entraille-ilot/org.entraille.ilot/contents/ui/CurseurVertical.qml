// Grand curseur vertical du hub (luminosité, volume) : remplissage clair depuis le bas, icône en bas,
// blanche sur le fond sombre et noire sur le remplissage (deux couches, la limite peut la couper). Clic, glisser ou molette. « valeur » de 0 à 1. Clic droit = détails
// (avecDetails : liste des sorties audio pour le volume), signalés par un petit chevron en haut.
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Item {
    id: curseur
    property real valeur: 0
    property string icone: ""
    property real cote: 68
    property real ecart: @@ecart_hub@@
    property int hauteurCases: 2
    property bool avecDetails: false
    readonly property alias appuye: zone.pressed
    signal deplace(real v)
    signal details()
    Layout.rowSpan: hauteurCases
    Layout.preferredWidth: cote
    Layout.preferredHeight: hauteurCases * cote + (hauteurCases - 1) * ecart

    function borner(v) {
        return Math.max(0, Math.min(1, v));
    }

    // Fond et remplissage découpés par un masque arrondi (le clip d'un Rectangle reste carré : le remplissage
    // gardait des coins droits sous l'arrondi de la tuile).
    Rectangle {
        id: masque
        anchors.fill: parent
        radius: Style.rayonTuile
        visible: false
        layer.enabled: true
    }
    Rectangle {
        id: fond
        anchors.fill: parent
        color: Style.tuile
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: masque
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }
        // Icône blanche, sous le remplissage : visible seulement sur la partie sombre.
        Kirigami.Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: curseur.margeIcone
            width: curseur.tailleIcone
            height: curseur.tailleIcone
            source: curseur.icone
            isMask: true
            color: Style.blanc
        }
        Rectangle {
            clip: true
            anchors.bottom: parent.bottom
            width: parent.width
            height: parent.height * curseur.borner(ressortNiveau.valeur)
            color: Style.remplissage
            // Sous le doigt, le remplissage suit sans retard.
            Ressort {
                id: ressortNiveau
                cible: curseur.borner(curseur.valeur)
                reponse: 1.6 * Style.rapide
                amortissement: 1
                seuil: 0.001
                immediat: zone.pressed || Kirigami.Units.longDuration <= 1
            }
            // Même icône en noir, découpée par le remplissage.
            Kirigami.Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: curseur.margeIcone
                width: curseur.tailleIcone
                height: curseur.tailleIcone
                source: curseur.icone
                isMask: true
                color: Style.fond
            }
        }
    }
    // Icône du bas, proportionnelle à la case du hub (cote).
    readonly property int tailleIcone: Math.round(cote * @@icone_curseur@@)
    readonly property int margeIcone: Math.round(cote * 0.18)
    // Hauteur du remplissage (px) : le chevron du haut passe en sombre quand il est recouvert.
    readonly property real remplie: height * borner(valeur)
    Kirigami.Icon {
        visible: curseur.avecDetails
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Math.round(curseur.cote * 0.12)
        width: Math.round(curseur.cote * 0.2)
        height: Math.round(curseur.cote * 0.2)
        rotation: 90
        source: "go-next-symbolic"
        isMask: true
        color: curseur.remplie > curseur.height - anchors.topMargin - height / 2 ? Style.fond : Style.blanc
    }
    MouseArea {
        id: zone
        anchors.fill: parent
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: curseur.avecDetails ? (Qt.LeftButton | Qt.RightButton) : Qt.LeftButton
        onPressed: m => {
            if (m.button === Qt.RightButton) {
                curseur.details();
                return;
            }
            curseur.deplace(curseur.borner(1 - m.y / height));
        }
        onPositionChanged: m => {
            if (pressed && (pressedButtons & Qt.LeftButton)) {
                curseur.deplace(curseur.borner(1 - m.y / height));
            }
        }
        onWheel: w => curseur.deplace(curseur.borner(curseur.valeur + (w.angleDelta.y > 0 ? 0.05 : -0.05)))
    }
}
