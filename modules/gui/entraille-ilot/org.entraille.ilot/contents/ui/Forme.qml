// Pilule flottante : rectangle aux coins arrondis (rayon), fond noir et fin contour clair
// pour la détacher des fonds d'écran sombres.
import QtQuick

Rectangle {
    id: forme
    property real rayon: height / 2
    property color couleur: Style.noir
    property color couleurBas: couleur      // différente : dégradé de haut en bas
    property color bord: Style.contour
    radius: Math.min(rayon, height / 2, width / 2)
    color: couleur
    gradient: Qt.colorEqual(couleur, couleurBas) ? null : degrade
    Gradient {
        id: degrade
        GradientStop { position: 0; color: forme.couleur }
        GradientStop { position: 1; color: forme.couleurBas }
    }
    border.width: 1
    border.color: bord
}
