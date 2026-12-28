// Ressort commun du thème Entraille : une valeur qui rejoint sa cible comme un ressort et garde sa vitesse
// quand la cible change en cours de route (pas d'à-coup, contrairement à une NumberAnimation de durée fixe).
// Copié dans le module qui l'utilise par son install.sh, comme Matiere.qml.
//
// - Solution exacte du ressort entre deux images : même trajectoire à 60 ou 240 Hz, même avec des images en retard.
// - Ne tourne que pendant le mouvement : arrêté (aucun réveil) dès que la cible est atteinte.
// - Animations coupées dans KDE : la valeur saute directement à la cible.
//
// Usage : Ressort { id: hauteur; cible: ouvert ? 300 : 28 }   puis   height: hauteur.valeur
//
// Formule du ressort reprise de la bibliothèque « motion » de Smooth (github.com/fursonek/smooth), MIT / Apache 2.0.
import QtQuick
import org.kde.kirigami as Kirigami

FrameAnimation {
    id: r

    property real cible: 0
    property real valeur: 0             // à lire ; ne pas écrire (voir placer())
    property real vitesse: 0            // unités par seconde
    property real reponse: 340          // ms : durée d'une oscillation (plus petit = plus vif)
    property real amortissement: 0.72   // 1 = aucun rebond ; 0,72 = dépasse d'environ 4 %
    property real seuil: 0.1            // écart jugé invisible : 0,1 px ; environ 0,001 pour une valeur de 0 à 1
    property bool immediat: Kirigami.Units.longDuration <= 1
    property bool pret: false

    // Saute à une valeur, sans mouvement.
    function placer(v) {
        running = false;
        vitesse = 0;
        valeur = v;
        if (cible !== v) {
            lancer();
        }
    }

    // Écart à la cible et vitesse après dt secondes.
    function avancer(ecart, v, dt, amorti = amortissement) {
        const w = 2000 * Math.PI / Math.max(1, reponse);
        const z = Math.max(0.05, Math.min(1, amorti));
        const e = Math.exp(-z * w * dt);
        if (z > 0.999) {
            const c = v + w * ecart;
            return [(ecart + c * dt) * e, (c - w * (ecart + c * dt)) * e];
        }
        const wd = w * Math.sqrt(1 - z * z);
        const b = (v + z * w * ecart) / wd;
        const s = Math.sin(wd * dt), c = Math.cos(wd * dt);
        const x = e * (ecart * c + b * s);
        return [x, -z * w * x + e * wd * (b * c - ecart * s)];
    }

    // Plus grande valeur atteinte d'ici la fin du mouvement (pour dimensionner une fenêtre à l'avance).
    function maximum(amorti = amortissement) {
        let haut = Math.max(valeur, cible);
        for (let i = 1; i <= 60 && !immediat; ++i) {
            haut = Math.max(haut, cible + avancer(valeur - cible, vitesse, i * reponse / 60000, amorti)[0]);
        }
        return haut;
    }

    function lancer() {
        if (immediat) {
            running = false;
            vitesse = 0;
            valeur = cible;
        } else {
            running = true;
        }
    }

    onCibleChanged: if (pret) lancer()
    onImmediatChanged: if (pret && running) lancer()
    Component.onCompleted: {
        valeur = cible;
        pret = true;
    }

    running: false
    onTriggered: {
        // Long blocage : au plus 50 ms rattrapées d'un coup, pour ne pas voir la forme sauter.
        const [x, v] = avancer(valeur - cible, vitesse, Math.min(0.05, frameTime));
        if (Math.abs(x) < seuil && Math.abs(v) < seuil * 20) {
            running = false;
            vitesse = 0;
            valeur = cible;
        } else {
            vitesse = v;
            valeur = cible + x;
        }
    }
}
