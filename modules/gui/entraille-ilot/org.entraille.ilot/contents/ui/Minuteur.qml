// Minuteur de l'îlot : état et décompte, sans dessin.
// L'état tient dans une clé de configuration, « fin;duree;reste » en millisecondes (reste > 0 : en pause ; vide :
// aucun minuteur). Il survit donc à un redémarrage de Plasma, et le lanceur (« timer 10 ») l'écrit directement.
// Un réveil par seconde, seulement quand il tourne et que son décompte est affiché.
import QtQuick

QtObject {
    id: m
    property string etat: ""          // clé de configuration
    property bool affiche: true       // décompte visible quelque part
    property bool pret: false         // Plasma a fini de démarrer : la fin peut être annoncée
    signal ecrire(string etat)
    signal termine(real duree, real fin)

    readonly property var champs: etat.split(";").map(Number)
    readonly property bool actif: champs.length === 3 && champs[1] > 0
    readonly property real fin: actif ? champs[0] : 0
    readonly property real duree: actif ? champs[1] : 0
    readonly property bool pause: actif && champs[2] > 0
    property real reste: 0
    readonly property real progres: duree > 0 ? Math.min(1, reste / duree) : 0
    readonly property string texte: formater(reste)

    function formater(ms) {
        const s = Math.max(0, Math.ceil(ms / 1000));
        const h = Math.floor(s / 3600), min = Math.floor(s / 60) % 60;
        const deux = n => (n < 10 ? "0" : "") + n;
        return h > 0 ? h + ":" + deux(min) + ":" + deux(s % 60) : min + ":" + deux(s % 60);
    }
    function demarrer(ms) {
        ecrire([Date.now() + ms, ms, 0].join(";"));
    }
    function basculerPause() {
        if (actif) {
            ecrire(pause ? [Date.now() + champs[2], duree, 0].join(";") : [fin, duree, Math.max(1, fin - Date.now())].join(";"));
        }
    }
    function ajouter(ms) {
        if (actif) {
            ecrire([fin + ms, duree + ms, pause ? champs[2] + ms : 0].join(";"));
        }
    }
    function arreter() {
        ecrire("");
    }
    function maj() {
        seconde.stop();
        echeance.stop();
        reste = !actif ? 0 : pause ? champs[2] : Math.max(0, fin - Date.now());
        if (!actif || pause || !pret) {
            return;
        }
        if (reste <= 0) {
            const d = duree, f = fin;
            ecrire("");
            termine(d, f);
            return;
        }
        // Au plus un jour d'avance : la limite de Timer est de 24 jours.
        echeance.interval = Math.min(86400000, reste);
        echeance.start();
        if (affiche) {
            seconde.interval = Math.round(reste % 1000) || 1000;    // calé sur le changement de seconde
            seconde.start();
        }
    }
    onChampsChanged: Qt.callLater(maj)      // après la mise à jour de toutes les valeurs déduites
    onAfficheChanged: maj()
    onPretChanged: maj()
    Component.onCompleted: maj()

    readonly property Timer seconde: Timer {
        onTriggered: m.maj()
    }
    readonly property Timer echeance: Timer {
        onTriggered: m.maj()
    }
}
