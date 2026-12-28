// Onde sonore : quatre barres au rythme du niveau de la sortie audio (moniteur de Plasma, pas un spectre).
// Le moniteur n'est branché que pendant une lecture ; barres au repos et aucun réveil sinon.
import QtQuick
import org.kde.plasma.private.volume as Volume

Row {
    id: onde
    property var sortie: null
    property bool active: false
    property color couleur: Style.texte
    property real niveau: 0
    property real crete: 1              // plus fort niveau récent : l'onde garde son amplitude à bas volume
    spacing: 2
    height: 14
    onActiveChanged: if (!active) niveau = 0

    Volume.VolumeMonitor {
        target: onde.active ? onde.sortie : null
        onVolumeChanged: {
            if (onde.active) {
                onde.crete = Math.max(volume, onde.crete * 0.995, 0.0001);
                onde.niveau = volume / onde.crete;
            }
        }
    }
    Repeater {
        model: [0.55, 1, 0.8, 0.45]
        Rectangle {
            required property real modelData
            anchors.verticalCenter: parent.verticalCenter
            width: 2.5
            radius: width / 2
            color: onde.couleur
            height: 3 + (onde.height - 3) * onde.niveau * modelData * (onde.active ? 0.7 + 0.3 * Math.random() : 1)
        }
    }
}
