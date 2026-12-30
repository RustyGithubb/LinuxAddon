#!/usr/bin/env python3
"""Ajoute aux composants d'entraille-configuration ce qui est propre à Discover. Usage : adapter.py <dossier org/kde>
Chaque passage remplacé doit exister une seule fois : sinon KDE a changé le fichier, et tout s'arrête."""
import sys
from pathlib import Path

CHANGEMENTS = {
    # Trois boutons de fenêtre à droite de l'en-tête (ajouts/BoutonsFenetre.qml).
    "kirigami/controls/ApplicationWindow.qml": [
        ("        pageStack.currentItem?.forceActiveFocus()\n",
         "        pageStack.currentItem?.forceActiveFocus()\n"
         "        const boutons = Qt.createComponent(Qt.resolvedUrl(\"private/BoutonsFenetre.qml\"));\n"
         "        if (boutons.status === Component.Ready) {\n"
         "            boutons.createObject(root.contentItem, { fenetre: root });\n"
         "        } else {\n            console.warn(boutons.errorString());\n        }\n"),
    ],
    # En-tête des pages à la couleur de la page (colonne : couleur des listes) ; son vide déplace la fenêtre, double-clic l'agrandit.
    "kirigami/controls/private/globaltoolbar/ToolBarPageHeader.qml": [
        ("    rightPadding: Platform.Units.mediumSpacing", "    property bool dePage: true\n    rightPadding: Platform.Units.mediumSpacing"),
    ],
    "kirigami/styles/org.kde.desktop/AbstractApplicationHeader.qml": [
        ("        color: typeof kcm === \"undefined\" ?",
         "        TapHandler {\n"
         "            gesturePolicy: TapHandler.DragThreshold\n"
         "            onDoubleTapped: root.Window.window.visibility === Window.Maximized ? root.Window.window.showNormal() : root.Window.window.showMaximized()\n"
         "        }\n"
         "        DragHandler {\n"
         "            target: null\n"
         "            grabPermissions: PointerHandler.TakeOverForbidden\n"
         "            onActiveChanged: if (active) root.Window.window.startSystemMove()\n"
         "        }\n"
         "        color: typeof kcm === \"undefined\" && root.dePage !== true ?"),
    ],
    # Colonne : pas de flèche de sous-catégorie, un espace à la place du trait.
    "kirigami/controls/private/GlobalDrawerActionItem.qml": [
        ("            opacity: 0.75\n            selected: listItem.checked || listItem.down\n",
         "            opacity: 0\n            selected: listItem.checked || listItem.down\n"),
    ],
    "kirigami/controls/GlobalDrawer.qml": [
        ("    onIsMenuChanged: drawerOpen = false\n",
         "    onIsMenuChanged: drawerOpen = false\n"
         "    onOpened: {\n        for (const c of topContent.children) {\n            if (c instanceof Primitives.Separator) {\n"
         "                c.opacity = 0;\n            }\n        }\n    }\n"),
    ],
    # Fond uni : pages et listes à la couleur de la fenêtre.
    "kirigami/controls/Page.qml": [
        ("        color: Platform.Theme.backgroundColor\n", "        color: \"@@fond_fenetre@@\"\n"),
    ],
    # Pied de page (Mises à jour) : sans trait.
    "desktop/ToolBar.qml": [
        ("    background: Private.DefaultToolBarBackground {\n        control: controlRoot\n    }\n",
         "    background: Rectangle {\n        color: \"@@fond_fenetre@@\"\n    }\n"),
    ],
    # Titres de groupe des listes : gardés (dans la Configuration du système, ce type sert aussi à la colonne, qui n'en montre pas).
    "kirigami/controls/ListSectionHeader.qml": [
        ("    readonly property bool colonne: typeof kcm === \"undefined\"\n", "    readonly property bool colonne: false\n"),
    ],
    # Cartes des applis : tuiles arrondies sans contour ni ombre, plus claires au survol.
    "kirigami/controls/private/DefaultCardBackground.qml": [
        ("    property color defaultColor: Platform.Theme.backgroundColor\n",
         "    property color defaultColor: Qt.tint(\"@@fond_fenetre@@\", Qt.rgba(1, 1, 1, 0.045))\n"),
        ("    property int borderWidth: 1\n", "    property int borderWidth: 0\n"),
        ("                                   Platform.Theme.highlightColor, 0.1)\n",
         "                                   \"white\", @@tuile_alpha@@ / 2)\n"),
        ("                                     Platform.Theme.highlightColor, 0.3)\n",
         "                                     \"white\", @@tuile_survol_alpha@@ / 2)\n"),
        ("    radius: Platform.Units.cornerRadius\n", "    radius: @@rayon_ligne@@\n"),
        ("        size: Platform.Units.gridUnit\n", "        size: 0\n"),
        ("        visible: !root.clickFeedback ||", "        opacity: 0\n        visible: !root.clickFeedback ||"),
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
