// Banc d'essai du ressort commun : à gauche le mouvement actuel de l'îlot, à droite Ressort.qml.
//   qml-qt6 banc/ressort.qml            clic ou Espace : ouvrir / fermer (recliquer vite pour interrompre)
//   qml-qt6 banc/ressort.qml -- auto    interruptions programmées, mesures affichées, puis fermeture
import QtQuick
import QtQuick.Window
import "../qml"

Window {
    id: f
    width: 1000
    height: 420
    visible: true
    color: "#202020"
    title: "Banc du ressort Entraille"

    readonly property bool auto: Qt.application.arguments.indexOf("auto") >= 0
    property bool ouvert: false
    property var releves: []            // [temps, hauteur actuelle, hauteur ressort] par image
    property var bascules: []
    property real t: 0

    function basculer() {
        bascules.push(t);
        ouvert = !ouvert;
    }

    // Mouvement actuel (main.qml de l'îlot : 420 ms, OutBack à l'ouverture, OutQuint au repli).
    component Forme: Rectangle {
        property string nom
        y: 20
        color: "black"
        border.color: Qt.rgba(1, 1, 1, 0.15)
        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 5; text: parent.nom; color: "white" }
    }
    Forme {
        id: ancien
        nom: "Actuel"
        x: 30
        width: 440
        height: f.ouvert ? 320 : 28
        radius: f.ouvert ? 28 : 14
        Behavior on height {
            NumberAnimation { duration: 420; easing.type: f.ouvert ? Easing.OutBack : Easing.OutQuint; easing.overshoot: 1.0 }
        }
        Behavior on radius { NumberAnimation { duration: 420; easing.type: Easing.OutQuint } }
    }
    Ressort { id: hauteur; cible: f.ouvert ? 320 : 28 }
    Ressort { id: rayon; cible: f.ouvert ? 28 : 14; amortissement: 1 }
    Forme {
        nom: "Ressort"
        x: 530
        width: 440
        height: hauteur.valeur
        radius: rayon.valeur
    }

    MouseArea { anchors.fill: parent; onPressed: f.basculer() }
    Item { focus: true; Keys.onSpacePressed: f.basculer() }

    // --- Mesures ---
    FrameAnimation {
        running: f.auto
        onTriggered: f.t += frameTime
    }
    // Relevé une fois toutes les animations de l'image avancées (sinon une image irrégulière fausse la vitesse).
    onAfterAnimating: {
        if (auto && (releves.length === 0 || releves[releves.length - 1][0] !== t)) {
            releves.push([t, ancien.height, hauteur.valeur]);
        }
    }
    // Ouverture, puis interruptions à 120, 100 et 140 ms, puis repos.
    SequentialAnimation {
        running: f.auto
        PauseAnimation { duration: 800 }
        ScriptAction { script: { f.t = 0; f.releves = []; f.bascules = []; f.basculer(); } }
        PauseAnimation { duration: 120 }
        ScriptAction { script: f.basculer() }
        PauseAnimation { duration: 100 }
        ScriptAction { script: f.basculer() }
        PauseAnimation { duration: 140 }
        ScriptAction { script: f.basculer() }
        PauseAnimation { duration: 1500 }
        ScriptAction { script: f.bilan() }
    }
    function bilan() {
        const r = releves;
        console.info("images : " + r.length + " en " + t.toFixed(2) + " s ; animations KDE coupées : " + hauteur.immediat);
        for (const [nom, k] of [["actuel ", 1], ["ressort", 2]]) {
            const v = [];
            for (let i = 1; i < r.length; ++i) {
                const dt = r[i][0] - r[i - 1][0];
                if (dt > 0.0005) v.push([r[i][0], (r[i][k] - r[i - 1][k]) / dt]);
            }
            // Saut de vitesse le plus fort entre deux images, dans les 25 ms autour de chaque interruption.
            const sauts = bascules.slice(1).map(b => {
                let m = 0;
                for (let i = 1; i < v.length; ++i)
                    if (v[i][0] > b - 0.004 && v[i][0] < b + 0.025) m = Math.max(m, Math.abs(v[i][1] - v[i - 1][1]));
                return Math.round(m);
            });
            console.info(nom + " : saut de vitesse aux interruptions (px/s) " + sauts.join(" / ") + " ; fin " + r[r.length - 1][k]);
        }
        // Même trajectoire quelle que soit la cadence : 300 ms depuis 292 px d'écart.
        const essai = pas => { let e = [-292, 0]; for (const p of pas) e = hauteur.avancer(e[0], e[1], p); return e[0]; };
        const a = essai([0.3]), b = essai(Array(72).fill(1 / 240)), c = essai(Array(18).fill(1 / 60)), d = essai([0.004, 0.03, 0.016, 0.05, 0.2]);
        console.info("écart entre cadences (px) : " + Math.max(Math.abs(a - b), Math.abs(a - c), Math.abs(a - d)).toExponential(1));
        console.info("dépassement : " + (100 * Math.exp(-Math.PI * 0.72 / Math.sqrt(1 - 0.72 * 0.72))).toFixed(1) + " % ; arrêté au repos : " + (!hauteur.running && !rayon.running));
        Qt.quit();
    }
}
