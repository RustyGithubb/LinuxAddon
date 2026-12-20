// Style commun de l'îlot, du hub et de la barre longue : couleurs, gris, textes, tailles, rayons, durées.
// Singleton (déclaré dans qmldir) : « Style.xxx » dans tous les fichiers de ce dossier.
// Valeurs entre doubles arobases : variables du thème (module entraille-variables), écrites par install.sh.
pragma Singleton
import QtQuick

QtObject {
    // Fond de l'îlot : UNE seule valeur pour la pilule et la barre étendue (même surface, dessinée par le
    // shader shaders/barre.frag). Même variable que le fond du dock (entraille-dock).
    readonly property color fond: "@@fond_ilot@@"

    // Fond « aquarelle » (fond d'écran flouté sous un voile) : désactivé pour le moment. Valeurs gardées de
    // côté pour les futurs paramètres du thème Entraille.
    readonly property bool fondAquarelle: @@fond_aquarelle@@
    readonly property color fondVoile: Qt.rgba(0, 0, 0, @@fond_voile_alpha@@)   // voile sur le fond d'écran (alpha = opacité)
    readonly property int fondFlou: @@fond_flou@@                          // rayon du flou du fond d'écran
    readonly property real fondSaturation: @@fond_saturation@@                  // saturation ajoutée au fond flouté

    // Couleurs de base
    readonly property color noir: fond                // îlot déplié : même valeur que la pilule et la barre
    readonly property color texte: "@@texte_ilot@@"
    readonly property color texteDoux: "@@texte_doux_ilot@@"
    readonly property color blanc: "#ffffff"
    readonly property color encre: "@@encre_ilot@@"          // icône sur fond clair, pastille

    // Palette (teintes des contrôles actifs)
    readonly property color bleu: "@@bleu_ilot@@"
    readonly property color orange: "@@orange_ilot@@"
    readonly property color jaune: "@@jaune_ilot@@"
    readonly property color violet: "@@violet_ilot@@"
    readonly property color vert: "@@vert@@"
    readonly property color rouge: "@@rouge@@"

    // Gris translucides sur fond noir
    readonly property color contour: Qt.rgba(1, 1, 1, @@contour_alpha@@)
    readonly property color survol: Qt.rgba(1, 1, 1, @@survol_alpha@@)
    readonly property color tuile: Qt.rgba(1, 1, 1, @@tuile_alpha@@)
    readonly property color tuileSurvol: Qt.rgba(1, 1, 1, @@tuile_survol_alpha@@)
    readonly property color controle: Qt.rgba(1, 1, 1, @@controle_alpha@@)
    readonly property color controleSurvol: Qt.rgba(1, 1, 1, @@controle_survol_alpha@@)
    readonly property color remplissage: Qt.rgba(1, 1, 1, @@remplissage_alpha@@)   // grands curseurs

    // Textes (px)
    readonly property int legende: @@police_legende@@
    readonly property int corps: @@police_corps@@
    readonly property int titre: @@police_titre@@
    readonly property int heure: @@police_heure@@

    // Boutons ronds (px)
    readonly property int rondPetit: @@rond_petit@@
    readonly property int rondMoyen: @@rond_moyen@@
    readonly property int rondGrand: @@rond_grand@@
    readonly property int icone: @@icone_ilot@@        // icône d'un petit bouton, icônes de la barre

    // Rayons (px)
    readonly property int rayonIlot: @@rayon_ilot@@
    // Pilule collée au haut de l'écran (encoche façon Dynamic Island / MacBook) : coins du haut droits,
    // raccords concaves de « oreilleEncoche » px vers le bord. false = pilule flottante (écart de 5 px).
    readonly property bool ilotColle: @@ilot_colle@@
    readonly property int oreilleEncoche: @@oreille_encoche@@
    readonly property int margeOmbre: @@marge_ombre@@           // px autour de la forme de l'îlot (fenêtre), place de l'ombre
    readonly property bool ombrePilule: @@ombre_pilule@@      // ombre portée sous la pilule (shader barre.frag)
    readonly property int rayonTuile: @@rayon_tuile@@
    readonly property int rayonLigne: @@rayon_ligne@@
    readonly property int rayonBouton: @@rayon_bouton@@

    // Durées (ms)
    readonly property int rapide: @@duree_rapide@@      // survol, fondus courts, disparitions
    readonly property int fondu: @@duree_fondu@@       // apparition des pages et contenus
    readonly property int ressort: @@duree_ressort@@     // forme de l'îlot, glissement des pages, barre longue
}
