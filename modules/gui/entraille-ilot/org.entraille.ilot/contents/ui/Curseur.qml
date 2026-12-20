// Curseur façon macOS : piste arrondie, remplissage clair, sans bouton. Clic, glisser ou molette.
// « valeur » va de 0 à 1 ; « deplace(v) » est émis quand l'utilisateur le change.
import QtQuick

Item {
    id: curseur
    property real valeur: 0
    property color piste: Style.controle
    property color plein: Style.texte
    readonly property alias appuye: zone.pressed
    signal deplace(real v)
    implicitHeight: 22

    function borner(v) {
        return Math.max(0, Math.min(1, v));
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: curseur.piste
        Rectangle {
            width: Math.max(parent.height, parent.width * curseur.borner(curseur.valeur))
            height: parent.height
            radius: 3
            color: curseur.plein
        }
    }
    MouseArea {
        id: zone
        anchors.fill: parent
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: m => curseur.deplace(curseur.borner(m.x / width))
        onPositionChanged: m => {
            if (pressed) {
                curseur.deplace(curseur.borner(m.x / width));
            }
        }
        onWheel: w => curseur.deplace(curseur.borner(curseur.valeur + (w.angleDelta.y > 0 ? 0.05 : -0.05)))
    }
}
