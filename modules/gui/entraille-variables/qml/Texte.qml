// Texte posé sur la matière commune. En verre dégradé, le bas des surfaces n'a presque plus de teinte : un fin
// contour sombre garde les textes clairs lisibles au-dessus d'une fenêtre claire (style natif de Text, sans calque).
import QtQuick

Text {
    style: "@@matiere@@" === "verre_degrade" && color.hslLightness > 0.5 ? Text.Outline : Text.Normal
    styleColor: Qt.rgba(0, 0, 0, 0.22)
}
