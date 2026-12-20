// Style commun de l'îlot, du hub et de la barre longue : couleurs, gris, textes, tailles, rayons, durées.
// Singleton (déclaré dans qmldir) : « Style.xxx » dans tous les fichiers de ce dossier.
pragma Singleton
import QtQuick

QtObject {
    // Fond de l'îlot : UNE seule valeur pour la pilule et la barre étendue (même surface, dessinée par le
    // shader shaders/barre.frag). Même valeur dans le dock (entraille-dock, fond du dock) : à changer ensemble.
    readonly property color fond: "#000000"

    // Fond « aquarelle » (fond d'écran flouté sous un voile) : désactivé pour le moment. Valeurs gardées de
    // côté pour les futurs paramètres du thème Entraille.
    readonly property bool fondAquarelle: false
    readonly property color fondVoile: Qt.rgba(0, 0, 0, 0.6)   // voile sur le fond d'écran (alpha = opacité)
    readonly property int fondFlou: 64                          // rayon du flou du fond d'écran
    readonly property real fondSaturation: 0.3                  // saturation ajoutée au fond flouté

    // Couleurs de base
    readonly property color noir: fond                // îlot déplié : même valeur que la pilule et la barre
    readonly property color texte: "#f0f0f0"
    readonly property color texteDoux: "#9a9a9a"
    readonly property color blanc: "#ffffff"
    readonly property color encre: "#3a3a3c"          // icône sur fond clair, pastille

    // Palette (teintes des contrôles actifs)
    readonly property color bleu: "#0a84ff"
    readonly property color orange: "#ff9f0a"
    readonly property color jaune: "#ffd60a"
    readonly property color violet: "#5e5ce6"
    readonly property color vert: "#58be5a"
    readonly property color rouge: "#ec5f58"

    // Gris translucides sur fond noir
    readonly property color contour: Qt.rgba(1, 1, 1, 0.08)
    readonly property color survol: Qt.rgba(1, 1, 1, 0.10)
    readonly property color tuile: Qt.rgba(1, 1, 1, 0.12)
    readonly property color tuileSurvol: Qt.rgba(1, 1, 1, 0.18)
    readonly property color controle: Qt.rgba(1, 1, 1, 0.20)
    readonly property color controleSurvol: Qt.rgba(1, 1, 1, 0.28)
    readonly property color remplissage: Qt.rgba(1, 1, 1, 0.92)   // grands curseurs

    // Textes (px)
    readonly property int legende: 11
    readonly property int corps: 13
    readonly property int titre: 15
    readonly property int heure: 38

    // Boutons ronds (px)
    readonly property int rondPetit: 28
    readonly property int rondMoyen: 36
    readonly property int rondGrand: 46
    readonly property int icone: 18        // icône d'un petit bouton, icônes de la barre

    // Rayons (px)
    readonly property int rayonIlot: 28
    // Pilule collée au haut de l'écran (encoche façon Dynamic Island / MacBook) : coins du haut droits,
    // raccords concaves de « oreilleEncoche » px vers le bord. false = pilule flottante (écart de 5 px).
    readonly property bool ilotColle: false
    readonly property int oreilleEncoche: 10
    readonly property int margeOmbre: 8           // px autour de la forme de l'îlot (fenêtre), place de l'ombre
    readonly property bool ombrePilule: true      // ombre portée sous la pilule (shader barre.frag)
    readonly property int rayonTuile: 20
    readonly property int rayonLigne: 12
    readonly property int rayonBouton: 8

    // Durées (ms)
    readonly property int rapide: 150      // survol, fondus courts, disparitions
    readonly property int fondu: 260       // apparition des pages et contenus
    readonly property int ressort: 420     // forme de l'îlot, glissement des pages, barre longue
}
