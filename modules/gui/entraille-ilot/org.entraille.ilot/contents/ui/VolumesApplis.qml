// Volume de chaque application qui joue du son (page « Sortie audio »). Créé page ouverte seulement (Loader).
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.volume as Volume

Column {
    id: liste
    property int lignesMax: 4
    property real hauteurLigne: 44
    property bool appuye: false         // un curseur est en cours de glissé : l'îlot reste ouvert
    readonly property int nombre: vue.count
    spacing: Style.espaceGroupe

    Texte {
        visible: vue.count > 0
        text: "Applications"
        color: Style.texteDoux
        font.pixelSize: Style.legende
    }
    ListView {
        id: vue
        width: parent.width
        height: Math.min(contentHeight, liste.lignesMax * liste.hauteurLigne)
        clip: true
        interactive: contentHeight > height
        model: Volume.PulseObjectFilterModel {
            filters: [
                { role: "VirtualStream", value: false },
                // Synthèse vocale : flux toujours ouvert, même silencieux.
                { role: "Client", value: c => !c || !/^speech-dispatcher/.test(c.name) }
            ]
            sourceModel: Volume.SinkInputModel {}
        }
        delegate: RowLayout {
            id: ligne
            required property var model
            readonly property var flux: model.PulseObject
            readonly property real volume: flux ? flux.volume / Volume.PulseAudio.NormalVolume : 0
            readonly property bool muet: flux ? flux.muted : false
            width: vue.width
            height: liste.hauteurLigne
            spacing: 10
            Kirigami.Icon {
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                source: ligne.model.IconName || "audio-x-generic"
                opacity: ligne.muet ? 0.4 : 1
                TapHandler {
                    onTapped: ligne.flux.muted = !ligne.flux.muted
                }
            }
            Texte {
                Layout.preferredWidth: 110
                text: (ligne.model.Client ? ligne.model.Client.name : "") || ligne.model.Name || ""
                color: Style.texte
                font.pixelSize: Style.corps
                elide: Text.ElideRight
            }
            Curseur {
                Layout.fillWidth: true
                valeur: ligne.muet ? 0 : ligne.volume
                plein: Style.texte
                onAppuyeChanged: liste.appuye = appuye
                onDeplace: v => {
                    ligne.flux.volume = Math.round(v * Volume.PulseAudio.NormalVolume);
                    if (v > 0 && ligne.flux.muted) {
                        ligne.flux.muted = false;
                    }
                }
            }
            Texte {
                Layout.preferredWidth: 38
                horizontalAlignment: Text.AlignRight
                text: ligne.muet ? "muet" : Math.round(ligne.volume * 100) + " %"
                color: Style.texteDoux
                font.pixelSize: Style.corps
            }
        }
    }
}
