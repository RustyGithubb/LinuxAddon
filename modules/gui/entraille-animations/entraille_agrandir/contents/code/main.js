/*
    Entraille : copie de l'effet « maximize » (Étirer) de KWin, durée et courbe partagées avec entraille-ilot (kwinrc), sans fondu enchaîné ni flou forcé.
    This file is part of the KDE project.

    SPDX-FileCopyrightText: 2012 Martin Gräßlin <mgraesslin@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

"use strict";

class MaximizeEffect {
    constructor() {
        effect.configChanged.connect(this.loadConfig.bind(this));

        effects.windowAdded.connect(this.manage.bind(this));
        for (const window of effects.stackingOrder) {
            this.manage(window);
        }

        this.loadConfig();
    }

    // Durée et courbe PARTAGÉES avec l'extension de la barre de entraille-ilot : une seule source,
    // ~/.config/kwinrc [Effect-entraille_agrandir] Duree (ms) / Courbe (nom QEasingCurve, ex. InOutCubic).
    loadConfig() {
        this.duration = animationTime(effect.readConfig("Duree", @@duree_agrandir@@));
        const courbe = QEasingCurve[effect.readConfig("Courbe", "@@courbe_agrandir@@")];
        this.courbe = (typeof courbe === "number") ? courbe : QEasingCurve.InOutCubic;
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

        window.oldGeometry = Object.assign({}, window.geometry);

        if (window.maximizeAnimation1) {
            cancel(window.maximizeAnimation1);
            delete window.maximizeAnimation1;
        }
        // Entraille : pas de fondu enchaîné entre l'ancienne et la nouvelle image (CrossFadePrevious) ni de
        // flou forcé : ils chargeaient le compositeur et faisaient perdre des images à Plasma pendant
        // l'étirement (mesuré : retards de 8 à 34 ms). Seul l'étirement (taille + position) reste.
    }

    onWindowMaximizedStateChanged(window) {
        if (!window.visible || !window.oldGeometry) {
            return;
        }
        const oldGeometry = window.oldGeometry;
        const newGeometry = window.geometry;
        window.maximizeAnimation1 = animate({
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
        if (!window.maximizeAnimation1 ||
            // Check only dimension changes.
            (window.geometry.width == oldGeometry.width && window.geometry.height == oldGeometry.height) ||
            // Check only if last dimension isn't equal to dimension from which effect was started (window.oldGeometry).
            (window.oldGeometry.width == oldGeometry.width && window.oldGeometry.height == oldGeometry.height)
        ) {
            return;
        }

        // Cancel animation if window got resized halfway through it.
        cancel(window.maximizeAnimation1);
        delete window.maximizeAnimation1;
    }
}

new MaximizeEffect();
