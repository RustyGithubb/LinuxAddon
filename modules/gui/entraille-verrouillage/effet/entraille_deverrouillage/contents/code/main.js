/*
    Entraille : au déverrouillage, l'écran de verrouillage (réduit à son fond d'écran par
    entraille-verrouillage) ne disparaît pas d'un coup : sa dernière image reste affichée et s'efface
    en 400 ms, laissant place aux fenêtres du bureau.
*/

"use strict";

const DUREE = 400;      // ms

effects.windowClosed.connect(fenetre => {
    if (!fenetre.lockScreen) {
        return;
    }
    fenetre.setData(Effect.WindowClosedGrabRole, effect);
    // Les fenêtres empilées au-dessus de l'écran de verrouillage fermé (îlot, panneaux en couche haute)
    // apparaîtraient d'un coup par-dessus le fondu : elles apparaissent au même rythme.
    const pile = effects.stackingOrder;
    const rang = pile.indexOf(fenetre);
    for (let i = rang + 1; rang >= 0 && i < pile.length; i++) {
        const dessus = pile[i];
        if (dessus.deleted || dessus.lockScreen || !dessus.visible) {
            continue;
        }
        animate({
            window: dessus,
            duration: DUREE,
            curve: QEasingCurve.InOutQuad,
            animations: [{ type: Effect.Opacity, from: 0.0, to: 1.0 }]
        });
    }
    animate({
        window: fenetre,
        duration: DUREE,
        curve: QEasingCurve.InOutQuad,
        animations: [{
            type: Effect.Opacity,
            from: 1.0,
            to: 0.0
        }]
    });
});
