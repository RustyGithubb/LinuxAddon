// Fond des lignes de liste (org.kde.desktop.private), remplace celui de KDE dans la Configuration du système :
// rectangle arrondi bleu (celui des onglets des popups Plasma) sur la ligne active, voile clair au survol.
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

Item {
    id: background

    // Propriétés de l'original, lues par KDE.
    property T.ItemDelegate control
    readonly property bool highlight: control.highlighted || control.down
    readonly property bool useAlternatingColors: (control.TableView.view?.alternatingRows && row % 2)
        || (control.Kirigami.StyleHints.useAlternateBackgroundColor && index % 2) ? true : false
    readonly property bool reallyFocus: control.visualFocus
        || (control.activeFocus && control.focusReason === Qt.OtherFocusReason)

    readonly property bool tableau: control.TableView.view !== null
    readonly property bool survol: control.enabled && (control.hovered || reallyFocus)

    // Aperçus de la page Couleurs : la sélection y est celle du modèle montré, pas la nôtre.
    SystemPalette { id: systeme }
    readonly property color selection: Qt.colorEqual(Kirigami.Theme.highlightColor, systeme.highlight)
        ? "@@bleu_ilot@@" : Kirigami.Theme.highlightColor

    Rectangle {
        anchors.fill: parent
        visible: background.useAlternatingColors
        color: Kirigami.Theme.alternateBackgroundColor
    }
    Rectangle {
        anchors.fill: parent
        radius: background.tableau ? 0 : @@rayon_bouton@@
        color: background.highlight ? background.selection : "white"
        opacity: !background.control.enabled ? 0 : background.highlight ? 1 : background.survol ? @@tuile_alpha@@ : 0
        Behavior on opacity { NumberAnimation { duration: @@duree_rapide@@ } }
    }
}
