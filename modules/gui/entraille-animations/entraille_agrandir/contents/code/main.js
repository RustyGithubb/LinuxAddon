/*
    Entraille : copie de l'effet « maximize » (Étirer) de KWin, durée et courbe dans kwinrc, sans fondu enchaîné ni flou forcé.
    This file is part of the KDE project.

    SPDX-FileCopyrightText: 2012 Martin Gräßlin <mgraesslin@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

"use strict";

// Valeur de la courbe à t (0 à 1) : courbes Qt usuelles, sinon linéaire.
function appliquerCourbe(c, t) {
    switch (c) {
    case QEasingCurve.InOutSine: return -(Math.cos(Math.PI * t) - 1) / 2;
    case QEasingCurve.InOutQuad: return t < 0.5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2;
    case QEasingCurve.InOutCubic: return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2;
    case QEasingCurve.InOutQuart: return t < 0.5 ? 8 * Math.pow(t, 4) : 1 - Math.pow(-2 * t + 2, 4) / 2;
    case QEasingCurve.OutQuad: return 1 - Math.pow(1 - t, 2);
    case QEasingCurve.OutCubic: return 1 - Math.pow(1 - t, 3);
    case QEasingCurve.OutQuart: return 1 - Math.pow(1 - t, 4);
    case QEasingCurve.OutBack: return 1 + 2.70158 * Math.pow(t - 1, 3) + 1.70158 * Math.pow(t - 1, 2);
    default: return t;
    }
}

class MaximizeEffect {
    constructor() {
        // État par fenêtre. Pas rangé sur la fenêtre elle-même : KWin jette l'objet JavaScript d'une fenêtre que
        // rien ne retient, avec ses propriétés, entre deux événements (la reprise échouait alors sans erreur).
        this.etats = new Map();
        effects.windowDeleted.connect(window => { this.etats.delete(window); });
        effect.configChanged.connect(this.loadConfig.bind(this));

        effects.windowAdded.connect(this.manage.bind(this));
        for (const window of effects.stackingOrder) {
            this.manage(window);
        }

        this.loadConfig();
    }

    // Durée et courbe : ~/.config/kwinrc [Effect-entraille_agrandir] Duree (ms) / Courbe (nom QEasingCurve, ex. InOutCubic).
    loadConfig() {
        this.duration = animationTime(effect.readConfig("Duree", @@duree_agrandir@@));
        const courbe = QEasingCurve[effect.readConfig("Courbe", "@@courbe_agrandir@@")];
        this.courbe = (typeof courbe === "number") ? courbe : QEasingCurve.InOutCubic;
    }

    etat(window) {
        let e = this.etats.get(window);
        if (!e) {
            e = {};
            this.etats.set(window, e);
        }
        return e;
    }

    manage(window) {
        window.windowFrameGeometryChanged.connect(this.onWindowFrameGeometryChanged.bind(this));
        window.windowMaximizedStateChanged.connect(this.onWindowMaximizedStateChanged.bind(this));
        window.windowMaximizedStateAboutToChange.connect(this.onWindowMaximizedStateAboutToChange.bind(this));
    }

    onWindowMaximizedStateAboutToChange(window) {
        if (!window.visible) {
            return;
        }

        const etat = this.etat(window);
        etat.ancienne = Object.assign({}, window.geometry);
        // Interrompu en plein étirement : le suivant part de la géométrie affichée, pas de la géométrie finale.
        etat.depart = etat.ancienne;
        const m = etat.mouvement;
        if (etat.animation && m) {
            const t = (Date.now() - m.debut) / Math.max(1, this.duration);
            if (t < 1) {
                const e = appliquerCourbe(this.courbe, t);
                const entre = (a, b) => a + (b - a) * e;
                etat.depart = {
                    x: entre(m.de.x, m.vers.x),
                    y: entre(m.de.y, m.vers.y),
                    width: entre(m.de.width, m.vers.width),
                    height: entre(m.de.height, m.vers.height)
                };
            }
        }

        if (etat.animation) {
            cancel(etat.animation);
            delete etat.animation;
        }
        // Entraille : pas de fondu enchaîné entre l'ancienne et la nouvelle image (CrossFadePrevious) ni de
        // flou forcé : ils chargeaient le compositeur et faisaient perdre des images à Plasma pendant
        // l'étirement (mesuré : retards de 8 à 34 ms). Seul l'étirement (taille + position) reste.
    }

    onWindowMaximizedStateChanged(window) {
        const etat = this.etat(window);
        if (!window.visible || !etat.ancienne) {
            return;
        }
        const oldGeometry = etat.depart || etat.ancienne;
        const newGeometry = window.geometry;
        etat.mouvement = {
            debut: Date.now(),
            de: Object.assign({}, oldGeometry),
            vers: { x: newGeometry.x, y: newGeometry.y, width: newGeometry.width, height: newGeometry.height }
        };
        etat.animation = animate({
            window: window,
            duration: this.duration,
            animations: [{
                type: Effect.Size,
                to: {
                    value1: newGeometry.width,
                    value2: newGeometry.height
                },
                from: {
                    value1: oldGeometry.width,
                    value2: oldGeometry.height
                },
                curve: this.courbe
            }, {
                type: Effect.Translation,
                to: {
                    value1: 0,
                    value2: 0
                },
                from: {
                    value1: oldGeometry.x - newGeometry.x - (newGeometry.width / 2 - oldGeometry.width / 2),
                    value2: oldGeometry.y - newGeometry.y - (newGeometry.height / 2 - oldGeometry.height / 2)
                },
                curve: this.courbe
            }]
        });
    }

    onWindowFrameGeometryChanged(window, oldGeometry) {
        const etat = this.etats.get(window);
        if (!etat || !etat.animation ||
            // Check only dimension changes.
            (window.geometry.width == oldGeometry.width && window.geometry.height == oldGeometry.height) ||
            // Check only if last dimension isn't equal to dimension from which effect was started (etat.ancienne).
            (etat.ancienne.width == oldGeometry.width && etat.ancienne.height == oldGeometry.height)
        ) {
            return;
        }

        // Cancel animation if window got resized halfway through it.
        cancel(etat.animation);
        delete etat.animation;
    }
}

new MaximizeEffect();
