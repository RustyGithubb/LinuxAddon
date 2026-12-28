// Style commun de l'îlot, du hub et de la barre longue : couleurs, gris, textes, tailles, rayons, durées.
// Singleton (déclaré dans qmldir) : « Style.xxx » dans tous les fichiers de ce dossier.
// Valeurs entre doubles arobases : variables du thème (module entraille-variables), écrites par install.sh.
pragma Singleton
import QtQuick

QtObject {
    // Fond de l'îlot : UNE seule valeur pour la pilule et la barre étendue (même surface, dessinée par le
    // shader shaders/barre.frag). Même variable que le fond du dock (entraille-dock).
    readonly property color fond: "@@fond_ilot@@"

    // Matière du thème (section « matiere » de theme.json, commune à toutes les interfaces) :
    // opaque (fond plein), transparent et verre (teinte translucide ; le verre ajoute le flou de KWin derrière
    // la fenêtre), aquarelle (fond d'écran flouté sous la teinte).
    readonly property string matiere: "@@matiere@@"
    readonly property bool matiereOpaque: matiere === "opaque"
    readonly property bool fondAquarelle: matiere === "aquarelle"
    readonly property bool matiereVerre: matiere === "verre" || matiereDegrade
    readonly property bool matiereDegrade: matiere === "verre_degrade"     // verre, teinte fondue de haut en bas
    // Teinte translucide (transparent, verre, aquarelle), en haut et en bas de la forme : égales sauf en verre dégradé.
    readonly property color fondVoile: Qt.rgba(@@fond_ilot:qml@@, matiereDegrade ? @@matiere_opacite_haut@@ : @@matiere_opacite@@)
    readonly property color fondVoileBas: Qt.rgba(@@fond_ilot:qml@@, matiereDegrade ? @@matiere_opacite_bas@@ : @@matiere_opacite@@)
    readonly property int fondFlou: @@matiere_flou@@ * 8                          // intensité 1 à 15 (échelle de KWin) → rayon en px
    readonly property real fondSaturation: @@matiere_saturation@@                  // saturation ajoutée au fond flouté

    // Couleurs de base
    readonly property color noir: fond                // îlot déplié : même valeur que la pilule et la barre
    readonly property color texte: "@@texte_ilot@@"
    // Gris éclairci en verre dégradé : illisible sinon en bas des surfaces, presque sans teinte.
    readonly property color texteDoux: "@@matiere@@" === "verre_degrade" ? Qt.tint("@@texte_doux_ilot@@", "#b3ffffff") : "@@texte_doux_ilot@@"
    readonly property color blanc: "#ffffff"
    readonly property color encre: "@@encre_ilot@@"          // icône sur fond clair, pastille

    // Palette (teintes des contrôles actifs)
    // Accent des contrôles actifs : celui du thème, ou la teinte du fond d'écran (réglage accent_fond_ecran, posée
    // par main.qml ; transparent = aucune).
    property color accentFond: "transparent"
    readonly property color bleu: accentFond.a > 0 ? accentFond : "@@bleu_ilot@@"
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

    // Vides verticaux des panneaux (px), trois niveaux : entre blocs, à l'intérieur d'un bloc (titre et contenu,
    // rangées de même nature), entre lignes de texte liées.
    readonly property int espaceBloc: 20
    readonly property int espaceGroupe: 12
    readonly property int espaceLigne: 4

    // Rayons (px)
    readonly property int rayonIlot: @@rayon_ilot@@
    // Pilule collée au haut de l'écran (encoche façon Dynamic Island / MacBook) : coins du haut droits,
    // raccords concaves de « oreilleEncoche » px vers le bord. false = pilule flottante (écart de 5 px).
    readonly property bool ilotColle: @@ilot_colle@@
    readonly property int oreilleEncoche: @@oreille_encoche@@
    readonly property int margeOmbre: @@marge_ombre@@           // px autour de la forme de l'îlot (fenêtre), place de l'ombre
    readonly property int rayonTuile: @@rayon_tuile@@
    readonly property int rayonLigne: @@rayon_ligne@@
    readonly property int rayonBouton: @@rayon_bouton@@

    // Élasticité des bulles (réglage elasticite_pilule) : 0 = aucun rebond, 0,5 = d'origine, 1 = très élastique.
    // Donne l'amortissement d'un ressort à partir de celui d'origine.
    readonly property real elasticite: @@elasticite_pilule@@
    function rebond(origine) {
        return Math.max(0.25, Math.min(1, 1 - (1 - origine) * 2 * elasticite));
    }

    // Durées (ms)
    readonly property int rapide: @@duree_rapide@@      // survol, fondus courts, disparitions
    readonly property int fondu: @@duree_fondu@@       // apparition des pages et contenus
    readonly property int ressort: @@duree_ressort@@     // forme de l'îlot, glissement des pages, barre longue
}
