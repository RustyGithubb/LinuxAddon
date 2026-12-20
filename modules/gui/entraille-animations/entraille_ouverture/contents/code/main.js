/*
 * Entraille — ouverture et fermeture des fenêtres, façon macOS.
 * Ouverture : la fenêtre grandit de 90 % à 100 % en devenant opaque ; départ rapide, arrivée très douce.
 * Fermeture : plus courte ; elle rétrécit légèrement (94 %) en s'effaçant, et réagit tout de suite.
 * Inspiré de l'effet « scale » de KWin (mêmes exclusions de fenêtres).
 */
"use strict";

// --- Réglages par défaut (modifiables dans kwinrc [Effect-entraille_ouverture]) ---
// Valeurs entre doubles arobases : variables du thème (module entraille-variables), écrites par install.sh.
const DUREE_OUVERTURE = @@duree_ouverture@@;     // ms
const DUREE_FERMETURE = @@duree_fermeture@@;     // ms
const ECHELLE_OUVERTURE = @@echelle_ouverture@@;   // taille de départ
const ECHELLE_FERMETURE = @@echelle_fermeture@@;  // taille d'arrivée
// ---------------------------------------------------------------------------------

const exclus = {
    // Écrans de déconnexion et de démarrage : animés par leurs propres effets.
    "ksmserver ksmserver": [],
    "ksmserver-logout-greeter ksmserver-logout-greeter": [],
    "ksplashqml ksplashqml": [],
    "spectacle org.kde.spectacle": ["region-editor"],
};

class EntrailleOuverture {
    constructor() {
        effect.configChanged.connect(this.lireReglages.bind(this));
        effects.windowAdded.connect(this.ouverture.bind(this));
        effects.windowClosed.connect(this.fermeture.bind(this));
        effects.windowDataChanged.connect(this.donneesChangees.bind(this));
        this.lireReglages();
    }

    lireReglages() {
        // animationTime() applique le réglage global de vitesse des animations de KDE.
        this.dureeOuverture = animationTime(effect.readConfig("DureeOuverture", DUREE_OUVERTURE) || DUREE_OUVERTURE);
        this.dureeFermeture = animationTime(effect.readConfig("DureeFermeture", DUREE_FERMETURE) || DUREE_FERMETURE);
        this.echelleOuverture = effect.readConfig("EchelleOuverture", ECHELLE_OUVERTURE);
        this.echelleFermeture = effect.readConfig("EchelleFermeture", ECHELLE_FERMETURE);
    }

    static aAnimer(fenetre) {
        // Fenêtres de plasmashell : seulement ses dialogues décorés (réglages…).
        if (fenetre.windowClass == "plasmashell plasmashell"
                || fenetre.windowClass == "plasmashell org.kde.plasmashell") {
            return fenetre.hasDecoration;
        }
        const etiquettes = exclus[fenetre.windowClass];
        if (etiquettes && (etiquettes.length === 0 || etiquettes.includes(fenetre.tag))) {
            return false;
        }
        if (fenetre.hasDecoration) {
            return true;
        }
        // Pas les menus, infobulles, listes déroulantes, ni l'écran de verrouillage.
        if (fenetre.popupWindow || fenetre.lockScreen || fenetre.outline || !fenetre.managed) {
            return false;
        }
        return fenetre.normalWindow || fenetre.dialog;
    }

    ouverture(fenetre) {
        if (effects.hasActiveFullScreenEffect || !EntrailleOuverture.aAnimer(fenetre) || !fenetre.visible) {
            return;
        }
        if (effect.isGrabbed(fenetre, Effect.WindowAddedGrabRole)) {
            return;
        }
        fenetre.entrailleOuverture = animate({
            window: fenetre,
            curve: QEasingCurve.OutQuint,
            duration: this.dureeOuverture,
            animations: [
                { type: Effect.Scale, from: this.echelleOuverture },
                // L'opacité arrive un peu plus vite que la taille : la fenêtre est lisible tout de suite.
                { type: Effect.Opacity, from: 0, curve: QEasingCurve.OutCubic }
            ]
        });
    }

    fermeture(fenetre) {
        if (effects.hasActiveFullScreenEffect || !EntrailleOuverture.aAnimer(fenetre)) {
            return;
        }
        if (!fenetre.visible || fenetre.skipsCloseAnimation) {
            return;
        }
        if (effect.isGrabbed(fenetre, Effect.WindowClosedGrabRole)) {
            return;
        }
        if (fenetre.entrailleOuverture) {
            cancel(fenetre.entrailleOuverture);
            delete fenetre.entrailleOuverture;
        }
        fenetre.entrailleFermeture = animate({
            window: fenetre,
            curve: QEasingCurve.OutQuad,
            duration: this.dureeFermeture,
            animations: [
                { type: Effect.Scale, to: this.echelleFermeture },
                { type: Effect.Opacity, to: 0 }
            ]
        });
    }

    // Un autre effet prend la main sur la fenêtre : on arrête la nôtre.
    donneesChangees(fenetre, role) {
        if (role == Effect.WindowAddedGrabRole) {
            if (fenetre.entrailleOuverture && effect.isGrabbed(fenetre, role)) {
                cancel(fenetre.entrailleOuverture);
                delete fenetre.entrailleOuverture;
            }
        } else if (role == Effect.WindowClosedGrabRole) {
            if (fenetre.entrailleFermeture && effect.isGrabbed(fenetre, role)) {
                cancel(fenetre.entrailleFermeture);
                delete fenetre.entrailleFermeture;
            }
        }
    }
}

new EntrailleOuverture();
