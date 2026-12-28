// Page « minuteur » : décompte dans un anneau, pause, +1 min, arrêt ; sans minuteur, durées toutes prêtes.
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: page
    required property var minuteur
    spacing: 20
    height: 96

    Anneau {
        Layout.preferredWidth: 96
        Layout.preferredHeight: 96
        epaisseur: 5
        valeur: page.minuteur.progres
        couleur: page.minuteur.pause ? Style.texteDoux : Style.orange
        Texte {
            anchors.centerIn: parent
            text: page.minuteur.actif ? page.minuteur.texte : "0:00"
            color: page.minuteur.actif ? Style.texte : Style.texteDoux
            font.pixelSize: page.minuteur.texte.length > 5 ? Style.titre : Style.titre + 6
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
        }
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: Style.espaceGroupe
        Item {
            Layout.fillWidth: true      // colonne calée à gauche, quelle que soit sa largeur
        }
        Texte {
            text: !page.minuteur.actif ? "Minuteur" : page.minuteur.pause ? "En pause"
                : "Fin à " + Qt.formatTime(new Date(page.minuteur.fin), "HH:mm")
            color: Style.texte
            font.pixelSize: Style.titre
            font.weight: Font.DemiBold
        }
        Row {
            visible: page.minuteur.actif
            spacing: 10
            Rond {
                width: Style.rondMoyen
                height: Style.rondMoyen
                icone: page.minuteur.pause ? "media-playback-start-symbolic" : "media-playback-pause-symbolic"
                actif: true
                teinte: Style.orange
                onActive: page.minuteur.basculerPause()
            }
            BoutonTexte {
                texte: "+1 min"
                onActive: page.minuteur.ajouter(60000)
            }
            Rond {
                width: Style.rondMoyen
                height: Style.rondMoyen
                icone: "media-playback-stop-symbolic"
                onActive: page.minuteur.arreter()
            }
        }
        Row {
            visible: !page.minuteur.actif
            spacing: 8
            Repeater {
                model: [1, 5, 10, 25]
                BoutonTexte {
                    required property int modelData
                    texte: modelData + " min"
                    onActive: page.minuteur.demarrer(modelData * 60000)
                }
            }
        }
        Item {
            Layout.fillWidth: true
        }
    }
}
