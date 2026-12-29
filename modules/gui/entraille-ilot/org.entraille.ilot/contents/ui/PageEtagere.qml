// Page « étagère » : fichiers déposés sur la pilule, à glisser ensuite dans une application.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: page
    property var fichiers: []
    property bool glisse: false          // un fichier est en train d'être glissé : l'îlot reste ouvert
    signal retirer(string fichier)
    signal vider()
    signal ouvrir(string fichier)
    readonly property int colonnes: 4
    readonly property real cote: (width - (colonnes - 1) * grille.spacing) / colonnes
    spacing: Style.espaceGroupe

    function nom(url) {
        return decodeURIComponent(String(url).split("/").filter(x => x !== "").pop() || "");
    }

    RowLayout {
        Layout.fillWidth: true
        Texte {
            Layout.fillWidth: true
            text: "Étagère"
            color: Style.texte
            font.pixelSize: Style.titre
            font.weight: Font.DemiBold
        }
        BoutonTexte {
            visible: page.fichiers.length > 0
            Layout.preferredHeight: Style.rondPetit
            texte: "Vider"
            onActive: page.vider()
        }
    }
    Texte {
        Layout.fillWidth: true
        visible: page.fichiers.length === 0
        text: "Dépose des fichiers sur la pilule pour les garder sous la main."
        color: Style.texteDoux
        font.pixelSize: Style.corps
        wrapMode: Text.WordWrap
    }
    Grid {
        id: grille
        Layout.fillWidth: true
        columns: page.colonnes
        spacing: 10
        rowSpacing: Style.espaceGroupe
        Repeater {
            model: page.fichiers
            Vignette {
                required property string modelData
                width: page.cote
                height: page.cote + 20
                fichier: modelData
                nom: page.nom(modelData)
                onGlisseChanged: page.glisse = glisse
                onRetirer: page.retirer(modelData)
                onOuvrir: page.ouvrir(modelData)
            }
        }
    }
}
