#!/usr/bin/env python3
"""Ajoute aux composants d'entraille-discover ce qui est propre au Moniteur du système. Usage : adapter.py <dossier org/kde>
Chaque passage remplacé doit exister une seule fois : sinon KDE a changé le fichier, et tout s'arrête."""
import sys
from pathlib import Path

CHANGEMENTS = {
    # Couleurs des courbes (ajouts/Teintes.qml), dans la page et pendant sa modification.
    "ksysguard/page/FaceControl.qml": [
        ("    FaceLoader {\n        id: loader\n    }\n",
         "    FaceLoader {\n        id: loader\n    }\n    Teintes {\n        id: teintes\n        controller: loader.controller\n    }\n"),
        ("    function updateContentItem() {\n", "    function updateContentItem() {\n        teintes.poser();\n"),
    ],
    "ksysguard/table/LineChartCellDelegate.qml": [
        ("delegate.selected ? Kirigami.Theme.highlightedTextColor :  Kirigami.Theme.highlightColor", "delegate.selected ? \"white\" : \"@@bleu_ilot@@\""),
    ],
    # Tableaux : fond de la page, une ligne sur deux à peine plus claire, sélection bleue.
    "ksysguard/table/BaseTableView.qml": [
        ("color: Kirigami.Theme.backgroundColor; Kirigami.Theme.colorSet: Kirigami.Theme.View", "color: \"@@fond_fenetre@@\""),
    ],
    "ksysguard/table/BaseCellDelegate.qml": [
        ("(root.row % 2 == 0 || root.selected) ? Kirigami.Theme.backgroundColor : Kirigami.Theme.alternateBackgroundColor",
         "root.selected ? \"@@bleu_ilot@@\" : root.row % 2 == 0 ? \"@@fond_fenetre@@\" : Qt.tint(\"@@fond_fenetre@@\", Qt.rgba(1, 1, 1, 0.025))"),
        ("            color: Kirigami.Theme.backgroundColor\n            opacity: 0.3\n            visible: root.rowHovered\n",
         "            color: \"white\"\n            opacity: @@tuile_alpha@@ / 2\n            visible: root.rowHovered && !root.selected\n"),
    ],
    # Cartes : un espace à la place du trait entre deux mesures.
    "ksysguard/page/PageContents.qml": [
        ("sourceTrue: Kirigami.Separator { Layout.preferredWidth: 1 }", "sourceTrue: Item { Layout.preferredWidth: 1 }"),
        ("            FaceLoader {\n                id: loader\n",
         "            Teintes {\n                id: teintes\n                controller: loader.controller\n            }\n"
         "            FaceLoader {\n                id: loader\n"),
        ("                loader.controller.fullRepresentation.formFactor", "                teintes.poser();\n                loader.controller.fullRepresentation.formFactor"),
    ],
    # Barre « Outils » de la colonne : au fond de la colonne.
    "desktop/ToolBar.qml": [
        ("    background: Rectangle {\n", "    background: Rectangle {\n        opacity: 0\n"),
    ],
}

if __name__ == "__main__":
    if sys.argv[1] == "--liste":
        print("\n".join(CHANGEMENTS))
        raise SystemExit
    for nom, remplacements in CHANGEMENTS.items():
        chemin = Path(sys.argv[1]) / nom
        texte = chemin.read_text()
        for avant, apres in remplacements:
            if texte.count(avant) != 1:
                raise SystemExit(f"{nom} a changé (mise à jour de KDE ?) : passage introuvable\n{avant}")
            texte = texte.replace(avant, apres)
        chemin.write_text(texte)
