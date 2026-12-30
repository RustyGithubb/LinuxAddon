// Couleurs des courbes. KDE les tire de la couleur de sélection : grise dans le thème, elle donnait du gris puis du noir.
// Posées avant le graphique, qui ne colorie que les mesures sans couleur ; celles choisies à la main sont gardées.
import QtQml
import QtQuick

QtObject {
    id: racine

    required property QtObject controller
    property var posees: ({})
    readonly property list<string> theme: ["@@bleu_ilot@@", "@@vert@@", "@@orange_ilot@@", "@@violet_ilot@@", "@@rouge@@", "@@jaune_ilot@@"]

    // Au-delà de six mesures (cœurs du processeur) : teintes réparties à partir du bleu.
    function teinte(i, n) {
        return n <= theme.length ? theme[i] : String(Qt.hsla((0.58 + i / n) % 1, 0.75, 0.6, 1));
    }

    function poser() {
        const ids = controller?.highPrioritySensorIds ?? [];
        const couleurs = controller?.sensorColors ?? {};
        for (let i = 0; i < ids.length; ++i) {
            if (!couleurs.hasOwnProperty(ids[i]) || ids[i] in posees) {
                couleurs[ids[i]] = teinte(i, ids.length);
                posees[ids[i]] = true;
            }
        }
        if (ids.length > 0) {
            controller.sensorColors = couleurs;
        }
    }

    property Connections suivi: Connections {
        target: racine.controller
        function onHighPrioritySensorIdsChanged() {
            racine.poser();
        }
    }
}
