// Avancée d'une bulle vers la barre étendue (0 = bulle, 1 = barre) : ressort commun, plus le débordement.
// Ouverture : vive, dépasse puis ondule ; rangement : environ deux fois plus rapide, sans rebond.
import QtQuick

Ressort {
    id: g
    property bool ouverte: false
    property int ouverture: 560         // ms (réponse) : différente pour chaque bulle, d'où l'ondulation
    property int rangement: 260
    property real rebond: Style.rebond(0.45)
    property real ampleur: 60           // px de ventre pour un dépassement de 1
    property real etirement: 0.5        // px perdus par unité de vitesse : la goutte s'affine en filant

    // Largeur : une fois le bord de l'écran atteint, elle y reste (le rebond découvrirait les côtés).
    property bool posee: false
    readonly property real etendue: posee ? 1 : Math.max(0, Math.min(1, valeur))
    // Rebond rendu vers le bas : ventre quand la valeur dépasse, amincissement quand elle file vers 1.
    readonly property real debord: !running ? 0
        : Math.max(-8, Math.min(14, (posee || valeur > 1 ? (valeur - 1) * ampleur : 0) - vitesse * etirement))

    cible: ouverte ? 1 : 0
    reponse: ouverte ? ouverture : rangement
    amortissement: ouverte ? rebond : 1
    seuil: 0.002
    onOuverteChanged: if (!ouverte) posee = false
    onValeurChanged: if (ouverte && valeur >= 1) posee = true
}
