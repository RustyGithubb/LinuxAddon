// Bouton gris translucide à texte, aux bouts ronds (même gris que Rond.qml).
import QtQuick

Rectangle {
    id: bouton
    property string texte: ""
    signal active()
    implicitWidth: libelle.implicitWidth + 24
    implicitHeight: Style.rondMoyen
    radius: height / 2
    color: survol.hovered ? Style.controleSurvol : Style.controle
    Texte {
        id: libelle
        anchors.centerIn: parent
        text: bouton.texte
        color: Style.texte
        font.pixelSize: Style.corps
    }
    HoverHandler {
        id: survol
        cursorShape: Qt.PointingHandCursor
    }
    // Prise exclusive : le clic n'atteint pas ce qui est dessous (notification, pilule).
    TapHandler {
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: bouton.active()
    }
}
