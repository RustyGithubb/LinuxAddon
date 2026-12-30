// Interrupteur (org.kde.desktop.private), remplace celui de KDE dans la Configuration du système : piste pleine, bleue si
// activé, bouton blanc.
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

Item {
    id: indicator

    // Propriétés de l'original, lues par KDE.
    property T.AbstractButton control
    property alias handle: handle

    implicitHeight: 20
    implicitWidth: 36
    opacity: control.enabled ? 1 : 0.45

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: indicator.control.checked ? "@@bleu_ilot@@"
            : Qt.rgba(1, 1, 1, indicator.control.hovered ? @@tuile_survol_alpha@@ + 0.06 : @@tuile_survol_alpha@@)
        border.width: indicator.control.visualFocus ? 1 : 0
        border.color: Qt.rgba(1, 1, 1, @@contour_champ_actif_qt@@)
        Behavior on color { ColorAnimation { duration: @@duree_rapide@@ } }
    }
    Rectangle {
        id: handle
        readonly property real marge: 2
        width: height
        height: parent.height - 2 * marge
        y: marge
        x: marge + indicator.control.visualPosition * (parent.width - width - 2 * marge)
        radius: height / 2
        color: "white"
        Behavior on x {
            enabled: !indicator.control.pressed
            NumberAnimation { duration: @@duree_rapide@@; easing.type: Easing.OutCubic }
        }
    }
}
