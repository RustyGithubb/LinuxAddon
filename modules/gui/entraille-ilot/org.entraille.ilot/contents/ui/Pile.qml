// Petite pile dessinée : remplissage proportionnel, vert en charge, rouge à 20 % ou moins.
import QtQuick

Item {
    id: pile
    property int pourcentage: 0
    property bool enCharge: false
    property color trait: Style.texteDoux
    property color plein: Style.texte
    property color vert: Style.vert
    property color rouge: Style.rouge
    implicitWidth: 24
    implicitHeight: 11

    Rectangle {
        id: corps
        width: 21
        height: 11
        radius: 3
        color: "transparent"
        border.width: 1
        border.color: pile.trait
        Rectangle {
            x: 2
            y: 2
            height: parent.height - 4
            width: Math.max(1, (parent.width - 4) * pile.pourcentage / 100)
            radius: 1.5
            color: pile.enCharge ? pile.vert : (pile.pourcentage <= 20 ? pile.rouge : pile.plein)
        }
    }
    Rectangle {      // téton
        x: 22
        anchors.verticalCenter: corps.verticalCenter
        width: 2
        height: 4
        radius: 1
        color: pile.trait
    }
}
