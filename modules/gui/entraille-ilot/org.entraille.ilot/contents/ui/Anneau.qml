// Anneau de progression (0 à 1) : piste grise et arc clair partant du haut. Redessiné seulement quand « valeur » change.
import QtQuick
import QtQuick.Shapes

Shape {
    id: anneau
    property real valeur: 0
    property real epaisseur: 3
    property color couleur: Style.texte
    property color piste: Style.controle
    width: 16
    height: 16
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeColor: anneau.piste
        strokeWidth: anneau.epaisseur
        fillColor: "transparent"
        PathAngleArc {
            centerX: anneau.width / 2
            centerY: anneau.height / 2
            radiusX: (anneau.width - anneau.epaisseur) / 2
            radiusY: radiusX
            startAngle: 0
            sweepAngle: 360
        }
    }
    ShapePath {
        strokeColor: anneau.valeur > 0 ? anneau.couleur : "transparent"
        strokeWidth: anneau.epaisseur
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        PathAngleArc {
            centerX: anneau.width / 2
            centerY: anneau.height / 2
            radiusX: (anneau.width - anneau.epaisseur) / 2
            radiusY: radiusX
            startAngle: -90
            sweepAngle: 360 * Math.max(0, Math.min(1, anneau.valeur))
        }
    }
}
