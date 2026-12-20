// Tuile du hub de réglages, façon centre de contrôle : fond gris translucide aux coins très arrondis.
// « largeurCases » × « hauteurCases » cases de la grille (taille « cote », écart « ecart »).
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: tuile
    property int largeurCases: 1
    property int hauteurCases: 1
    property real cote: 68
    property real ecart: 12
    readonly property alias survolee: zone.containsMouse
    signal active()
    Layout.columnSpan: largeurCases
    Layout.rowSpan: hauteurCases
    Layout.preferredWidth: largeurCases * cote + (largeurCases - 1) * ecart
    Layout.preferredHeight: hauteurCases * cote + (hauteurCases - 1) * ecart
    radius: Style.rayonTuile
    color: zone.containsMouse ? Style.tuileSurvol : Style.tuile
    Behavior on color {
        ColorAnimation {
            duration: Style.rapide
        }
    }
    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tuile.active()
    }
}
