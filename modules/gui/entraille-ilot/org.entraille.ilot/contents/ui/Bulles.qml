// Forme de l'îlot : trois bulles (gauche, centre, droite) mélangées comme un liquide par shaders/barre.frag.
// Trois états, mélangés en continu :
//   repos      trois bulles serrées au centre de l'écran ;
//   ouvertures une bulle grandit en panneau (îlot déplié), les deux autres restent à côté, poussées par elle ;
//   unions     une seule goutte aux dimensions de « ilot » (activité, notification, encoche) ;
//   etendues   barre étendue, sur toute la largeur.
// Chaque bulle a sa propre avancée (gauche, centre, droite) : elles partent ensemble et arrivent décalées.
// Les bulles des côtés partent devant, celle du centre s'épaissit d'abord : la matière coule du milieu vers les bords.
import QtQuick

ShaderEffect {
    id: b

    // --- Entrées -------------------------------------------------------------------------------
    property vector3d etendues          // 0 = bulle, 1 = barre étendue
    property vector3d unions            // 0 = trois bulles, 1 = une seule goutte (peut dépasser : rebond)
    property vector3d ouvertures        // 0 = bulle, 1 = panneau (peut dépasser : rebond)
    property real elan: 0               // vitesse d'ouverture : les intervalles s'étirent en grandissant, se serrent en se rangeant
    property real largeurPanneau: 440
    property vector3d ventres           // débordement vers le bas, px (Goutte.qml)
    property real largeurCote: 100
    property real largeurCentre: 72
    property real ecart: 6              // entre deux bulles, au repos
    property rect ilot                  // forme réunie, dans l'élément
    property real rayonIlot: 14
    property real hauteurBulle: 28
    property real yBulle: 5
    property vector3d gonfles           // survol (Bousculade.qml) : étirement de chaque bulle, 0 à 1
    property vector3d pousses           // survol : déplacement de chaque bulle, px
    property vector3d tasses            // clic (Bousculade.qml) : écrasement de chaque bulle, 0 à 1 (négatif : rebond)
    property real etirement: 14         // px gagnés en largeur pour un étirement de 1
    property real epaississement: 2.2   // px gagnés en hauteur
    property real basBarre: 36
    property real ombreRepos: 0.5
    property real oreilleRepos: 0
    // Uniformes simples
    property color couleur              // teinte en haut de la forme
    property color couleurBas: couleur  // et en bas (matière « verre dégradé »)
    property color contour: "transparent"
    property real avecFond: 0
    property var source
    property real colle: 0
    property real portee: 2
    property real decalage: 1

    // --- Bulles au repos (abscisses, dans l'élément), aussi lues par le contenu et les clics -------------
    readonly property real milieu: width / 2
    readonly property real demiGroupe: largeurCentre / 2 + ecart + largeurCote
    readonly property real xGauche: milieu - demiGroupe
    readonly property real xDroite: milieu + largeurCentre / 2 + ecart
    // Bousculade : visible au repos seulement, s'efface dès que les bulles se réunissent ou s'étalent.
    readonly property real libre: 1 - avancee
    // Déplacement d'un bord de bulle (cote : -1 gauche, 1 droite).
    function bouge(pousse, gonfle, cote, tasse) {
        return (pousse + cote * (gonfle * etirement / 2 - tasse * 4)) * libre;
    }
    // --- Rangée : bulles posées côte à côte, panneau compris, l'ensemble centré sur l'écran -------------------
    function largeur(base, o) {
        return entre(base, largeurPanneau, Math.max(0, o));
    }
    readonly property real largeur0: largeur(largeurCote, ouvertures.x)
    readonly property real largeur1: largeur(largeurCentre, ouvertures.y)
    readonly property real largeur2: largeur(largeurCote, ouvertures.z)
    readonly property real intervalle: ecart + Math.max(-4, Math.min(12, 1.3 * elan))
    readonly property real x0: milieu - (largeur0 + largeur1 + largeur2) / 2 - intervalle
    readonly property real x1: x0 + largeur0 + intervalle
    readonly property real x2: x1 + largeur1 + intervalle
    // Milieu d'une bulle, pour son contenu.
    readonly property real centre0: x0 + largeur0 / 2 + pousses.x * libre
    readonly property real centre1: x1 + largeur1 / 2 + pousses.y * libre
    readonly property real centre2: x2 + largeur2 / 2 + pousses.z * libre
    // Bord gauche du panneau i une fois ouvert (mouvement fini).
    function xPanneau(i) {
        return milieu - (largeurPanneau + (i === 1 ? 2 * largeurCote : largeurCote + largeurCentre)) / 2 - ecart
            + (i === 0 ? 0 : i === 1 ? largeurCote + ecart : largeurCote + largeurCentre + 2 * ecart);
    }
    // Part de la hauteur de l'îlot prise par chaque bulle : d'un panneau à l'autre, l'une se vide dans l'autre.
    readonly property vector3d parts: {
        const o = [ouvertures.x, ouvertures.y, ouvertures.z].map(v => Math.max(0, v));
        const t = Math.max(0.0001, o[0] + o[1] + o[2]);
        return Qt.vector3d(o[0] / t, o[1] / t, o[2] / t);
    }
    // Bulle sous l'abscisse, telle qu'affichée (étirée ou poussée) : 0, 1, 2, ou -1.
    function bulleSous(x) {
        const dans = (d, l, p, g, t) => x >= d + bouge(p, g, -1, t) && x <= d + l + bouge(p, g, 1, t);
        return dans(x1, largeur1, pousses.y, gonfles.y, tasses.y) ? 1
            : dans(x0, largeur0, pousses.x, gonfles.x, tasses.x) ? 0
            : dans(x2, largeur2, pousses.z, gonfles.z, tasses.z) ? 2 : -1;
    }
    // Survol : bulle au repos sous l'abscisse. Entre deux bulles, l'actuelle reste survolée ; elle garde aussi le
    // bord qu'elle a gagné. Les positions animées n'y entrent pas : le rebond ferait clignoter le survol.
    function bulleSurvolee(x, actuelle) {
        const d = x - milieu, a = Math.abs(d), cote = d < 0 ? 0 : 2;
        if (a <= largeurCentre / 2) {
            return 1;
        }
        if (a < largeurCentre / 2 + ecart) {
            return actuelle;
        }
        return a <= demiGroupe + (actuelle === cote ? etirement / 2 : 0) ? cote : -1;
    }

    // --- Rectangles envoyés au shader --------------------------------------------------------------
    readonly property vector3d us: colle > 0 ? Qt.vector3d(1, 1, 1) : unions   // encoche : d'un seul tenant
    readonly property real progres: (etendues.x + etendues.y + etendues.z) / 3
    readonly property real u: borne((us.x + us.y + us.z) / 3)
    function borne(t) {
        return Math.max(0, Math.min(1, t));
    }
    function entre(a, c, t) {
        return a + (c - a) * t;
    }
    function puissance(t, e) {
        return t > 0 ? Math.pow(t, e) : t;
    }
    // Avancée de la fusion, dans un état ou dans l'autre (0 à 1).
    readonly property real avancee: borne(Math.max(u, progres))
    // Recouvrement de deux bulles voisines : -ecart au repos, elles se touchent vers le tiers du chemin et se
    // pénètrent ensuite, ce qui comble le col peu à peu. À la fin, plus que deux rayons : aucun creux ne reste.
    function recouvrement(uj, pj) {
        return entre(-intervalle, 2 * Math.max(rayonIlot, 14) + 12, puissance(borne(Math.max(uj, pj)), 2.2));
    }
    // Abscisse entre repos, îlot réuni et barre étendue (part 0 à 1 de leur largeur). La barre vise 2 px hors de
    // l'écran de chaque côté : l'anticrénelage laisserait un liseré translucide.
    function abscisse(repos, part, ui, pi) {
        return entre(entre(repos, ilot.x + ilot.width * part, ui),
                     -2 + (width + 4) * part, pi);
    }
    // Jonctions : milieu de l'intervalle entre deux bulles, à l'avancée moyenne des deux.
    function jonction(signe, repos, ui, uc, pi, pc) {
        return abscisse(repos, 0.5 + 0.18 * signe, (ui + uc) / 2, (pi + pc) / 2);
    }
    readonly property real jonctionG: jonction(-1, x1 - intervalle / 2, us.x, us.y, etendues.x, etendues.y)
    readonly property real jonctionD: jonction(1, x2 - intervalle / 2, us.z, us.y, etendues.z, etendues.y)
    readonly property real recouvrementG: recouvrement((us.x + us.y) / 2, (etendues.x + etendues.y) / 2)
    readonly property real recouvrementD: recouvrement((us.z + us.y) / 2, (etendues.z + etendues.y) / 2)
    // Hauteur : celle de l'îlot dès le début de la réunion (il part de la hauteur des bulles et a son ressort).
    function bulle(bord0, bord1, ui, pi, retard, pousse, gonfle, tasse, part) {
        const x0 = bord0 + bouge(pousse, gonfle, -1, tasse), x1 = bord1 + bouge(pousse, gonfle, 1, tasse);
        const gain = gonfle * epaississement / 2 - tasse * 2;
        const ph = puissance(pi, retard), uh = borne(4 * ui);
        const y0 = entre(entre(yBulle - gain, ilot.y, uh) * (1 - colle), -2, ph);
        const y1 = entre(entre(yBulle + hauteurBulle + gain + (ilot.height - hauteurBulle) * part, ilot.y + ilot.height, uh), basBarre + 2, ph);
        return Qt.rect(x0, y0, Math.max(0, x1 - x0), Math.max(0, y1 - y0));
    }
    readonly property rect bulle0: bulle(abscisse(x0, 0, us.x, etendues.x), jonctionG + recouvrementG / 2, us.x, etendues.x, 2.4, pousses.x, gonfles.x, tasses.x, parts.x)
    readonly property rect bulle1: bulle(jonctionG - recouvrementG / 2, jonctionD + recouvrementD / 2, us.y, etendues.y, 1.3, pousses.y, gonfles.y, tasses.y, parts.y)
    readonly property rect bulle2: bulle(jonctionD - recouvrementD / 2, abscisse(x2 + largeur2, 1, us.z, etendues.z), us.z, etendues.z, 2.4, pousses.z, gonfles.z, tasses.z, parts.z)
    readonly property vector4d debords: Qt.vector4d(ventres.x, ventres.y, ventres.z, basBarre)
    // Rectangle affiché d'une bulle, débordement et coupe compris (zone floutée de la matière « verre »).
    function zone(i) {
        const r = i === 0 ? bulle0 : i === 1 ? bulle1 : bulle2;
        const e = (basBarre + (i === 0 ? ventres.x : i === 1 ? ventres.y : ventres.z)) / basBarre;
        return Qt.rect(r.x, r.y * e, r.width, Math.max(0, Math.min(r.y + r.height, coupe) - r.y) * e);
    }
    // Demi-hauteur au repos ; en barre, les coins se redressent avec la hauteur.
    readonly property vector4d rayons: {
        const r = (p, retard, part) => Math.max(0, entre(hauteurBulle / 2, rayonIlot, Math.max(u, part)) * (1 - puissance(p, retard)));
        return Qt.vector4d(r(etendues.x, 2.4, parts.x * borne(4 * ouvertures.x)), r(etendues.y, 1.3, parts.y * borne(4 * ouvertures.y)),
                           r(etendues.z, 2.4, parts.z * borne(4 * ouvertures.z)), 0);
    }
    // Mélange : discret au repos (les bulles se tendent l'une vers l'autre sans se toucher), fort pendant une
    // fusion, nul une fois réuni (il gonflerait les bords communs).
    readonly property real fusion: 8 * (1 - avancee) + 12 * Math.sin(Math.PI * Math.pow(avancee, 0.6))
        + 10 * Math.max(cloche(ouvertures.x), cloche(ouvertures.y), cloche(ouvertures.z))
    function cloche(t) {
        return 4 * borne(t) * (1 - borne(t));
    }
    readonly property size taille: Qt.size(width, height)
    readonly property real calme: Math.max(0, Math.min(1, 1 - puissance(progres, 1.6)))
    readonly property real ombre: ombreRepos * calme
    readonly property color bord: Qt.alpha(contour, contour.a * calme)
    readonly property real oreille: oreilleRepos * calme
    // Elle remonte du bas des bulles à celui de la barre, moins haute.
    readonly property real coupe: progres > 0 ? entre(Math.max(basBarre, yBulle + hauteurBulle + 2), basBarre, puissance(borne(progres), 2.4)) : 100000

    fragmentShader: Qt.resolvedUrl("../shaders/barre.frag.qsb")
}
