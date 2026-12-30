// En-tête de colonnes : texte gris sur le fond de la page, sans case ni trait ; flèche sur la colonne triée.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

T.HorizontalHeaderView {
    id: controlRoot

    implicitWidth: syncView ? syncView.width : 0
    implicitHeight: Math.max(1, contentHeight)   // au moins 1, sinon TableView ne crée aucune case

    delegate: Item {
        id: colonne

        required property var model
        readonly property int tri: model.sort === undefined ? -1 : model.sort

        implicitHeight: 34
        implicitWidth: texte.implicitWidth + 24

        Row {
            anchors.centerIn: parent
            spacing: 4

            Text {
                id: texte
                width: Math.min(implicitWidth, colonne.width - 8 - (fleche.visible ? 16 : 0))
                text: colonne.model[controlRoot.textRole] ?? ""
                color: colonne.tri >= 0 ? "@@texte_ilot@@" : "@@texte_doux_ilot@@"
                font.family: Kirigami.Theme.defaultFont.family
                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                font.weight: colonne.tri >= 0 ? Font.DemiBold : Font.Normal
                elide: Text.ElideRight
            }
            Kirigami.Icon {
                id: fleche
                anchors.verticalCenter: parent.verticalCenter
                visible: colonne.tri >= 0
                width: 12
                height: 12
                isMask: true
                color: "@@texte_ilot@@"
                source: colonne.tri === Qt.AscendingOrder ? "go-down-symbolic" : "go-up-symbolic"
            }
        }
    }
}
