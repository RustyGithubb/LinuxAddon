/*
 * Entraille — apparition et rangement du dock (panneau du bas en masquage automatique).
 * Règle d'animation du thème (entraille-variables) : ressort avec léger rebond à l'apparition, sans rebond au
 * rangement ; un demi-tour en route garde la position et la vitesse. Remplace, pour ce panneau seulement, le
 * glissement de KWin (« slidingpopups » : 200 ms, courbe fixe). Les autres popups gardent le leur.
 */
"use strict";

// Apparition : rebond bien plus marqué que dans Ressort.qml (0,72), sinon invisible sur une course aussi courte
// (3 px) : dépasse d'environ 23 % (18 px), redescend un peu trop bas, puis se pose.
const REPONSE_APPARITION = 420; // ms : durée d'une oscillation
const REBOND = 0.42;            // plus petit = plus de rebond
const REPONSE_RANGEMENT = 340;  // rangement : sans rebond (amortissement 1)
const PAS = 16;                 // ms entre deux points de la trajectoire

// Course : hauteur visible du dock au repos (fond, marge, début de l'ombre), pas toute celle du panneau, dont le
// haut transparent est réservé au zoom : le dock paraît ainsi dès les premières images. Même calcul que « base »
// dans le widget. Valeurs entre doubles arobases : variables du thème, écrites par install.sh.
function courseVisible(hauteur) {
    const pad = Math.round(@@pad_dock@@ * @@taille_dock@@ / 100);
    const icone = Math.max(16, (hauteur - @@marge_dock@@ - pad - @@etiquette_dock@@) / @@zoom_dock@@);
    return Math.min(hauteur, Math.ceil(icone + 2 * pad + @@marge_dock@@ + @@ombre_taille@@ * 0.25));
}

// Écart à la cible et vitesse après dt secondes : mêmes formules que Ressort.qml (avancer).
function avancer(ecart, v, dt, reponse, z) {
    const w = 2000 * Math.PI / reponse;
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

// KWin n'offre aux scripts que des courbes toutes faites. La trajectoire du ressort est donc une somme de
// courbes OutQuad parties ensemble et finies à 16, 32, 48 ms… : chacune vaut c × (1 − t / fin)², et leur somme
// passe par les vitesses exactes du ressort à chaque point, sans à-coup entre deux points.
// Renvoie [[fin en ms, c en px], …].
function decomposer(ecart, v, reponse, z) {
    const vitesses = [v];
    for (let t = PAS; ; t += PAS) {
        const [x, vt] = avancer(ecart, v, t / 1000, reponse, z);
        if (t >= 6 * reponse || (Math.abs(x) < 0.3 && Math.abs(vt) < 8)) {
            vitesses.push(0);
            break;
        }
        vitesses.push(vt);
    }
    const n = vitesses.length - 1;
    const acceleration = k => k > n ? 0 : (vitesses[k] - vitesses[k - 1]) * 1000 / PAS;
    const termes = [];
    for (let k = 1; k <= n; ++k) {
        const fin = k * PAS;
        termes.push([fin, fin * fin / 2e6 * (acceleration(k) - acceleration(k + 1))]);
    }
    return termes;
}

class GlissementDock {
    constructor() {
        // Mouvement en cours par fenêtre. Pas rangé sur la fenêtre elle-même : KWin jette l'objet JavaScript
        // d'une fenêtre que rien ne retient, avec ses propriétés, entre deux événements.
        this.mouvements = new Map();
        this.bureauAffiche = false;
        this.lireReglages();
        effect.configChanged.connect(this.lireReglages.bind(this));
        effect.animationEnded.connect(this.fin.bind(this));
        effects.showingDesktopChanged.connect(affiche => { this.bureauAffiche = affiche; });
        effects.windowClosed.connect(fenetre => { this.mouvements.delete(fenetre); });
        effects.windowAdded.connect(this.suivre.bind(this));
        for (const fenetre of effects.stackingOrder) {
            this.suivre(fenetre);
        }
    }

    lireReglages() {
        this.reponseApparition = animationTime(REPONSE_APPARITION);
        this.reponseRangement = animationTime(REPONSE_RANGEMENT);      // réglage global de vitesse des animations de KDE
    }

    static estPanneau(fenetre) {
        return fenetre.dock && (fenetre.windowClass == "plasmashell plasmashell"
            || fenetre.windowClass == "plasmashell org.kde.plasmashell");
    }

    // Panneau posé sur le bas de son écran (la barre du haut et la pilule ne sont pas concernées).
    static enBas(fenetre) {
        const ecran = fenetre.screen.geometry;
        return fenetre.y > ecran.y + ecran.height / 2 && fenetre.width > fenetre.height;
    }

    // Notre traitement doit passer après celui de slidingpopups (pour l'annuler) : on ne se branche pour de bon
    // qu'au premier changement, qui garde le glissement de KWin.
    suivre(fenetre) {
        if (!GlissementDock.estPanneau(fenetre)) {
            return;
        }
        const premier = () => {
            fenetre.windowHiddenChanged.disconnect(premier);
            fenetre.windowHiddenChanged.connect(this.glisser.bind(this));
        };
        fenetre.windowHiddenChanged.connect(premier);
    }

    glisser(fenetre) {
        const precedent = this.mouvements.get(fenetre);
        if (precedent) {
            cancel(precedent.ids);
            this.mouvements.delete(fenetre);
            fenetre.setData(Effect.WindowForceBlurRole, null);
        }
        // Bureau affiché ou vue d'ensemble : glissement de KWin (prendre le plein écran les fermerait).
        if (this.reponseRangement <= 1 || this.bureauAffiche || effects.hasActiveFullScreenEffect
                || !fenetre.onCurrentDesktop || !GlissementDock.enBas(fenetre)) {
            return;
        }

        // slidingpopups abandonne ses animations quand un effet prend le plein écran : pris puis rendu aussitôt,
        // avant toute image.
        cancel(animate({ window: fenetre, type: Effect.Translation, duration: 1, fullScreen: true,
                         from: { value1: 0, value2: 0 }, to: { value1: 0, value2: 0 } }));

        const montre = fenetre.visible;
        const course = courseVisible(fenetre.height);
        const cible = montre ? 0 : course;          // décalage vers le bas, en px
        const reponse = montre ? this.reponseApparition : this.reponseRangement;
        const amorti = montre ? REBOND : 1;

        let position = montre ? course : 0;
        let vitesse = 0;
        if (precedent) {
            const [x, v] = avancer(precedent.ecart, precedent.vitesse, (Date.now() - precedent.debut) / 1000,
                                   precedent.reponse, precedent.amorti);
            if (Date.now() - precedent.debut < precedent.duree) {
                position = precedent.cible + x;
                vitesse = v;
            }
        }

        const termes = decomposer(position - cible, vitesse, reponse, amorti);
        const duree = termes[termes.length - 1][0];
        const animations = termes.map(([fin, c]) => ({
            type: Effect.Translation, duration: fin, curve: QEasingCurve.OutQuad,
            from: { value1: 0, value2: c }, to: { value1: 0, value2: 0 }
        }));
        const fixe = y => ({
            type: Effect.Translation, duration: duree, curve: QEasingCurve.Linear,
            from: { value1: 0, value2: y }, to: { value1: 0, value2: y }
        });
        // Position d'arrivée du rangement ; à l'apparition, deux décalages opposés (somme nulle) qui font
        // seulement redessiner toute la course.
        animations.push(...(montre ? [fixe(course), fixe(-course)] : [fixe(course)]));
        // Écran placé dessous : rien hors de la place du panneau, pour ne pas déborder dessus. Sinon pas de découpe :
        // elle couperait aussi le nom de l'appli survolée quand le rebond monte.
        const ecran = fenetre.screen.geometry;
        const bureau = effects.virtualScreenGeometry;
        if (ecran.y + ecran.height < bureau.y + bureau.height - 1) {
            animations.push({ type: Effect.Clip, duration: duree, curve: QEasingCurve.Linear,
                              from: { value1: 1, value2: 1 }, to: { value1: 1, value2: 1 } });
        }

        fenetre.setData(Effect.WindowForceBlurRole, true);      // matière « verre » : flou gardé pendant le mouvement
        this.mouvements.set(fenetre, {
            debut: Date.now(), duree: duree, cible: cible, ecart: position - cible, vitesse: vitesse,
            reponse: reponse, amorti: amorti,
            ids: animate({ window: fenetre, animations: animations })
        });
    }

    fin(fenetre) {
        const g = this.mouvements.get(fenetre);
        if (g && Date.now() - g.debut >= g.duree) {
            this.mouvements.delete(fenetre);
            fenetre.setData(Effect.WindowForceBlurRole, null);
        }
    }
}

new GlissementDock();
