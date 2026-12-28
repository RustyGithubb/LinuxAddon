// Bouton gris translucide à texte, aux bouts ronds (même gris que Rond.qml).
import QtQuick

Rectangle {
    id: bouton
    property string texte: ""
    signal active()
    width: libelle.implicitWidth + 24
    height: Style.rondMoyen
    implicitWidth: width
    implicitHeight: height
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
