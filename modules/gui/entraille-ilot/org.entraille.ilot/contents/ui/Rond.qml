// Bouton rond à icône (bascule) : coloré quand il est actif, gris translucide sinon.
// Clic = bascule ; clic droit ou appui long = détails (liste des réseaux, appareils…).
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: rond
    property string icone: ""
    property bool actif: false
    property color teinte: Style.bleu
    signal active()
    signal details()
    property bool avecDetails: false   // petit chevron : une liste s'ouvre au clic droit / appui long
    width: Style.rondGrand
    height: Style.rondGrand
    radius: width / 2
    color: actif ? teinte : (zone.containsMouse ? Style.controleSurvol : Style.controle)
    Behavior on color {
        ColorAnimation {
            duration: Style.rapide
        }
    }
    Kirigami.Icon {
        anchors.centerIn: parent
        width: Math.round(rond.width * 0.48)
        height: Math.round(rond.width * 0.48)
        source: rond.icone
        isMask: true
        color: Style.blanc
    }
    // Indice de sous-page : pastille à chevron en bas à droite.
    Rectangle {
        visible: rond.avecDetails
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: -3
        width: 16
        height: 16
        radius: 8
        color: Style.encre
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, 0.6)
        Kirigami.Icon {
            anchors.centerIn: parent
            width: 10
            height: 10
            source: "go-next-symbolic"
            isMask: true
            color: Style.blanc
        }
    }
    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => m.button === Qt.RightButton ? rond.details() : rond.active()
        onPressAndHold: rond.details()
    }
}
