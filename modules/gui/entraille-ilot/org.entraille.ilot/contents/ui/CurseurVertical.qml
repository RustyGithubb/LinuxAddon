// Grand curseur vertical du hub (luminosité, volume) : remplissage clair depuis le bas, icône en bas,
// sombre quand elle est recouverte. Clic, glisser ou molette. « valeur » de 0 à 1.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Item {
    id: curseur
    property real valeur: 0
    property string icone: ""
    property real cote: 68
    property real ecart: 12
    readonly property alias appuye: zone.pressed
    signal deplace(real v)
    Layout.rowSpan: 2
    Layout.preferredWidth: cote
    Layout.preferredHeight: 2 * cote + ecart

    function borner(v) {
        return Math.max(0, Math.min(1, v));
    }

    Rectangle {
        id: fond
        anchors.fill: parent
        radius: Style.rayonTuile
        color: Style.tuile
        clip: true
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: parent.height * curseur.borner(curseur.valeur)
            color: Style.remplissage
            Behavior on height {
                enabled: !zone.pressed
                NumberAnimation {
                    duration: Style.rapide
                    easing.type: Easing.OutQuad
                }
            }
        }
    }
    Kirigami.Icon {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16
        width: 24
        height: 24
        source: curseur.icone
        isMask: true
        color: curseur.valeur > 0.2 ? Style.encre : Style.blanc
    }
    MouseArea {
        id: zone
        anchors.fill: parent
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: m => curseur.deplace(curseur.borner(1 - m.y / height))
        onPositionChanged: m => {
            if (pressed) {
                curseur.deplace(curseur.borner(1 - m.y / height));
            }
        }
        onWheel: w => curseur.deplace(curseur.borner(curseur.valeur + (w.angleDelta.y > 0 ? 0.05 : -0.05)))
    }
}
