#!/usr/bin/env python3
"""Adapte les composants de KDE copiés par construire.sh. Usage : adapter.py <dossier org/kde>
Chaque passage remplacé doit exister une seule fois : sinon KDE a changé le fichier, et tout s'arrête."""
import sys
from pathlib import Path

# « kcm » n'existe que dans les pages : son absence désigne la colonne de gauche.
COLONNE = 'typeof kcm === "undefined"'

# Place des boutons flottants sous le contenu ; simple marge si la page n'en a aucun (Infos sur le système).
PLACE = "(typeof kcm !== \"undefined\" && kcm.buttons === 0 ? 16 : 64)"

CHANGEMENTS = {
    # Lignes de la colonne rapprochées, sans flèche de sous-menu ni interrupteur (Bluetooth) : dessinés par l'appli elle-même
    # (CategoryItem.qml), ils sont masqués une fois la ligne créée. Le réglage reste dans la page.
    "desktop/ItemDelegate.qml": [
        ("    background: Private.DefaultListItemBackground {\n",
         "    Component.onCompleted: {\n"
         f"        if ({COLONNE} && typeof index !== \"undefined\" && index === 0) {{\n"
         "            Qt.createComponent(Qt.resolvedUrl(\"private/BoutonsFlottants.qml\"));\n        }\n"
         f"        if (!({COLONNE}) || !(\"showArrow\" in controlRoot)) {{\n            return;\n        }}\n"
         "        for (const c of contentItem.children) {\n"
         "            if (c instanceof Kirigami.Icon && String(c.source).startsWith(\"go-next\")) {\n"
         "                c.visible = false;\n"
         "            } else if (c instanceof Loader) {\n"
         "                c.visible = Qt.binding(() => c.status === Loader.Ready && !controlRoot.auxiliaryAction?.checkable);\n"
         "            }\n        }\n    }\n"
         "    background: Private.DefaultListItemBackground {\n"),
        ("    padding: Kirigami.Units.mediumSpacing + Kirigami.Units.smallSpacing\n",
         "    padding: Kirigami.Units.mediumSpacing + Kirigami.Units.smallSpacing\n"
         f"    horizontalPadding: {COLONNE} ? 14 : padding\n"
         f"    topPadding: {COLONNE} && !(typeof index !== \"undefined\" && index === 0) ? Kirigami.Units.mediumSpacing : padding\n"),
    ],
    # Champs numériques : le texte touchait le bord.
    "desktop/SpinBox.qml": [
        ("            + leftPadding + rightPadding\n", "            + leftPadding + rightPadding\n        leftPadding: 8\n"),
    ],
    # Listes déroulantes : flèche, que le style ne dessine pas ici.
    "desktop/ComboBox.qml": [
        ("        id: styleitem\n",
         "        id: styleitem\n"
         "        Kirigami.Icon {\n"
         "            source: \"arrow-down-symbolic\"\n"
         "            width: 12\n            height: 12\n            opacity: controlRoot.enabled ? 0.7 : 0.3\n"
         "            anchors.verticalCenter: parent.verticalCenter\n"
         "            x: controlRoot.mirrored ? 10 : parent.width - width - 10\n"
         "        }\n"),
    ],
    # Titre de page.
    "kirigami/controls/private/DefaultPageTitleDelegate.qml": [
        ("        maximumLineCount: 1\n", "        maximumLineCount: 1\n        font.weight: Font.DemiBold\n"),
    ],
    # Messages : carte arrondie, y compris ceux collés à l'en-tête ; information en bleu.
    "kirigami/controls/InlineMessage.qml": [
        ("            default: return Platform.Theme.activeTextColor;\n", "            default: return \"@@bleu_ilot@@\";\n"),
        ("        radius: root.position === KT.InlineMessage.Position.Inline ? Platform.Units.cornerRadius : 0\n",
         "        radius: @@rayon_fenetre@@\n"),
        ("leftMargin: root.position === KT.InlineMessage.Position.Inline ? 1 : 0", "leftMargin: 1"),
        ("topMargin: root.position === KT.InlineMessage.Position.Header ? 0 : 1", "topMargin: 1"),
        ("rightMargin: root.position === KT.InlineMessage.Position.Inline ? 1 : 0", "rightMargin: 1"),
        ("bottomMargin: root.position === KT.InlineMessage.Position.Footer ? 0 : 1", "bottomMargin: 1"),
        ("            radius: bgBorderRect.radius * 0.60\n", "            radius: bgBorderRect.radius - 1\n"),
        ("    background: Rectangle {\n        id: bgBorderRect\n",
         "    readonly property int retrait: position === KT.InlineMessage.Position.Inline ? 0 : 6\n"
         "    leftInset: retrait\n    rightInset: retrait\n    topInset: retrait / 2\n    bottomInset: retrait / 2\n\n"
         "    background: Rectangle {\n        id: bgBorderRect\n"),
    ],
    # En-tête des pages : place des boutons de fenêtre (greffon/), à droite de la dernière colonne affichée.
    "kirigami/controls/private/globaltoolbar/ToolBarPageHeader.qml": [
        ("    rightPadding: Platform.Units.mediumSpacing\n",
         "    rightPadding: Platform.Units.mediumSpacing"
         " + (!page?.KL.ColumnView.view || page.KL.ColumnView.view.trailingVisibleItem === page ? 90 : 0)\n"),
    ],
    # Colonne : barre de défilement par-dessus les lignes, qui gardent ainsi la même marge à droite et à gauche.
    "desktop/ScrollView.qml": [
        ("(!mirrored ? internal.verticalScrollBarWidth : 0)",
         f"(!mirrored && !({COLONNE}) ? internal.verticalScrollBarWidth : 0)"),
    ],
    # Pages : réglages alignés à gauche sous le titre, sur toute la largeur, sans trait entre les groupes (le composant a déjà 18 px
    # de marge intérieure).
    "kirigami/forms/private/templates/Form.qml": [
        ("            horizontalCenter: parent.horizontalCenter\n",
         "            left: parent.left\n            leftMargin: -5\n"),
        ("        width: root.__collapsed\n"
         "                ? Math.min(implicitWidth, parent.width, Platform.Units.gridUnit * 30)\n"
         "                : Math.min(Math.max(implicitWidth, twinImplicitWidth), parent.width)\n",
         "        width: Math.min(parent.width + 10, Platform.Units.gridUnit * 50)\n"),
    ],
    "kirigami/forms/private/flat/FormGroup.qml": [
        ("        Primitives.Separator {\n", "        Primitives.Separator {\n            opacity: 0\n"),
        ("            horizontalAlignment: Text.AlignHCenter\n", "            leftPadding: 18\n"),
    ],
    # Fond uni : en-tête, page et listes à la couleur de la fenêtre, sans trait ; colonne entière à celle des listes.
    "kirigami/styles/org.kde.desktop/AbstractApplicationHeader.qml": [
        ("    Kirigami.Theme.colorSet: Kirigami.Theme.Header\n",
         "    Kirigami.Theme.colorSet: Kirigami.Theme.Header\n"
         f"    leftPadding: {COLONNE} ? 10 : 6\n    rightPadding: {COLONNE} ? 10 : 6\n"),
        ("        color: Kirigami.Theme.backgroundColor\n",
         f"        color: {COLONNE} ? \"@@fond_vue@@\" : \"@@fond_fenetre@@\"\n"),
        ("        Kirigami.Separator {\n", "        Kirigami.Separator {\n            opacity: 0\n"),
    ],
    "kcmutils/ScrollView.qml": [
        ("    Kirigami.Theme.inherit: false\n", "    Kirigami.Theme.inherit: false\n    Kirigami.Theme.backgroundColor: \"@@fond_fenetre@@\"\n"),
    ],
    "kcmutils/GridView.qml": [
        ("    Kirigami.Theme.inherit: false\n", "    Kirigami.Theme.inherit: false\n    Kirigami.Theme.backgroundColor: \"@@fond_fenetre@@\"\n"),
    ],
    # Place gardée en bas pour les boutons flottants : après le dernier réglage, ou sous le pied de page s'il y en a un.
    "kcmutils/AbstractKCM.qml": [
        ("        color: Kirigami.Theme.backgroundColor\n", "        color: \"@@fond_fenetre@@\"\n"),
        ("            visible: root.__headerSeparatorVisible()\n", "            opacity: 0\n            visible: root.__headerSeparatorVisible()\n"),
        ("            visible: root.__footerSeparatorVisible()\n", "            opacity: 0\n            visible: root.__footerSeparatorVisible()\n"),
        ("    bottomPadding: framedView && !__footerContentVisible() ? margins : 0\n",
         f"    property bool placeGeree: false   // vrai : la liste garde la place elle-même (ScrollViewKCM, GridViewKCM)\n"
         f"    bottomPadding: __footerContentVisible() || placeGeree ? 0 : {PLACE}\n"),
        ("            padding: root.footerPaddingEnabled ? root.margins : 0\n",
         f"            padding: root.footerPaddingEnabled ? root.margins : 0\n            bottomPadding: {PLACE}\n"),
    ],
    "kcmutils/ScrollViewKCM.qml": [
        ("    framedView: false\n", "    framedView: false\n    placeGeree: true\n"),
        ("        if (view) {\n",
         f"        if (view) {{\n            view.bottomMargin = Qt.binding(() => __footerContentVisible() ? 0 : {PLACE});\n"),
    ],
    "kcmutils/GridViewKCM.qml": [
        ("    framedView: false\n",
         f"    framedView: false\n    placeGeree: true\n    Binding {{\n        target: root.view\n        property: \"bottomMargin\"\n"
         f"        value: root.__footerContentVisible() ? 0 : {PLACE}\n    }}\n"),
    ],
    "kcmutils/SimpleKCM.qml": [
        ("            visible: root.__headerContentVisible()\n", "            opacity: 0\n            visible: root.__headerContentVisible()\n"),
        ("    property bool sidebarMode: false\n",
         "    property bool sidebarMode: false\n    background: Rectangle {\n        color: \"@@fond_fenetre@@\"\n    }\n"
         f"    Component {{\n        id: piedAvecPlace\n        Kirigami.Padding {{\n            bottomPadding: {PLACE}\n        }}\n    }}\n"),
        ("    bottomPadding: margins\n", f"    bottomPadding: footer?.visible ? margins : {PLACE}\n"),
        ("        __swapContentIntoContainer(\"header\", headerParent);\n",
         "        __swapContentIntoContainer(\"header\", headerParent);\n"
         "        if (footer) {\n            const pied = footer;\n            footer = piedAvecPlace.createObject(root);\n"
         "            pied.anchors.top = undefined;\n            footer.contentItem = pied;\n        }\n"),
    ],
    # Même alignement pour les pages à l'ancien formulaire.
    "kirigami/layouts/FormLayout.qml": [
        ("        anchors.horizontalCenter: root.horizontalCenter\n",
         "        anchors.left: root.left\n        anchors.leftMargin: 13\n"),
    ],
    # Groupes : simple espace dans la colonne ; petit titre gris sans trait dans les pages (trait gardé invisible : il pousse
    # les boutons éventuels à droite).
    "kirigami/controls/ListSectionHeader.qml": [
        ("            opacity: 0.75\n            level: 5\n",
         "            color: \"@@texte_doux_ilot@@\"\n            level: 5\n            font.pixelSize: @@police_legende@@\n"),
        ("        Primitives.Separator {\n", "        Primitives.Separator {\n            opacity: 0\n"),
        ("    contentItem: RowLayout {\n        id: rowLayout\n",
         f"    readonly property bool colonne: {COLONNE}\n"
         "    Binding {\n        target: listSection\n        when: listSection.colonne\n        property: \"implicitHeight\"\n"
         "        value: listSection.y <= 0 ? 0 : 16   // rien au-dessus du premier groupe\n    }\n"
         "    contentItem: RowLayout {\n        id: rowLayout\n        visible: !listSection.colonne\n"),
    ],
    # Recherche : mêmes coins que les lignes.
    "kirigami/controls/SearchField.qml": [
        ("    placeholderText: qsTr(\"Search…\")\n",
         "    background: Rectangle {\n"
         "        implicitHeight: 30\n"
         "        radius: @@rayon_bouton@@\n"
         "        color: Qt.rgba(1, 1, 1, root.hovered || root.activeFocus ? @@tuile_survol_alpha@@ : @@tuile_alpha@@)\n"
         "        border.width: 1\n"
         "        border.color: Qt.rgba(1, 1, 1, root.activeFocus ? @@contour_champ_actif_qt@@ : @@contour_alpha@@)\n"
         "        Behavior on color { ColorAnimation { duration: @@duree_rapide@@ } }\n"
         "    }\n"
         "    placeholderText: qsTr(\"Search…\")\n"),
    ],
}

def bleuir(chemin):
    """Style Kvantum : cases et boutons radio cochés en bleu, signe blanc (sauf désactivés)."""
    import re
    texte, n = re.subn(
        r'<g id="(?:checkbox-checked|checkbox-tristate|radio-checked)-(?:normal|focused|pressed)">.*?</g>',
        lambda m: re.sub(r'rgb\((?:200|230),(?:200|230),(?:200|230)\)', "@@bleu_ilot@@", m.group()).replace("rgb(24,24,24)", "#ffffff"),
        chemin.read_text(), flags=re.S)
    if n != 9 or texte.count("@@bleu_ilot@@") != 9:
        raise SystemExit("Cases cochées introuvables dans le style d'entraille-kvantum.")
    chemin.write_text(texte)


if __name__ == "__main__":
    if sys.argv[1] == "--liste":
        print("\n".join(CHANGEMENTS))
        raise SystemExit
    if sys.argv[1] == "--cases":
        bleuir(Path(sys.argv[2]))
        raise SystemExit
    for nom, remplacements in CHANGEMENTS.items():
        chemin = Path(sys.argv[1]) / nom
        texte = chemin.read_text()
        for avant, apres in remplacements:
            if texte.count(avant) != 1:
                raise SystemExit(f"{nom} a changé (mise à jour de KDE ?) : passage introuvable\n{avant}")
            texte = texte.replace(avant, apres)
        chemin.write_text(texte)
