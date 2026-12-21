// Forme pilule → barre étendue, dessinée par la carte graphique (îlot Entraille).
// « progres » est animé sur le fil de rendu (UniformAnimator) : l'étalement reste fluide même quand
// plasmashell est occupé. La largeur part d'abord, la hauteur suit en douceur (ph = progres^1,6), les
// coins se redressent avec la hauteur. Avec « colle », la pilule épouse le haut de l'écran (encoche). Remplissage : fond d'écran flouté (« source », effet aquarelle) sous un
// voile « couleur » ; sans fond d'écran (avecFond = 0), « couleur » seule, translucide.
// Recompiler après modification :
//   qsb-qt6 --glsl "100 es,120,150" --hlsl 50 --msl 12 -o barre.frag.qsb barre.frag
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progres;      // 0 = pilule, 1 = barre (déjà adouci par la courbe de l'animation)
    float rayonPilule;  // px
    float avecFond;     // 1 = fond d'écran flouté disponible dans « source »
    vec2 taille;        // taille de l'élément (toute la fenêtre de la barre), px
    vec4 pilule;        // rectangle de la pilule dans l'élément : x, y, largeur, hauteur (px)
    vec4 couleur;       // voile (alpha = opacité du voile)
    float colle;        // 1 = pilule collée au haut de l'écran (encoche) : coins du haut droits, raccords
                        //     concaves (« oreilles ») vers le bord ; 0 = pilule flottante
    float oreille;      // rayon des raccords concaves, px
    float ombre;        // opacité de l'ombre portée sous la pilule (ombre commune du thème ; effacée en barre étendue)
    float basBarre;     // px : bas de la barre étendue (hauteur de la barre du panneau)
    float portee;       // px : longueur du fondu de l'ombre (pilule / déplié, rapport fixe de la taille commune)
    float decalage;     // px : ombre décalée vers le bas
};
layout(binding = 1) uniform sampler2D source;

// Distance signée au bord de la forme (négative dedans), pour le point p.
float forme(vec2 p, float x0, float x1, float y0, float y1, float rb) {
    vec2 centre = vec2(x0 + x1, y0 + y1) * 0.5;
    vec2 demi = max(vec2(x1 - x0, y1 - y0) * 0.5, vec2(0.0));
    float rr = max(0.0, min(rb, min(demi.x, demi.y)));
    // Coins du haut droits en encoche (collés au bord), arrondis sinon.
    float r = (p.y < centre.y) ? rr * (1.0 - colle) : rr;
    vec2 q = abs(p - centre) - demi + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    // Hauteur légèrement en retard sur la largeur, sans cassure de vitesse (puissance, pas de seuil) :
    // la goutte s'étale avant de s'épaissir, tout reste continu.
    float pl = progres;
    float ph = sign(progres) * pow(abs(progres), 1.6);   // signé : courbe élastique (dépasse 0 et 1)
    vec2 p = qt_TexCoord0 * taille;
    // Encoche : la pilule part du bord haut de l'écran (y = 0).
    float py0 = mix(pilule.y, 0.0, colle);
    float py1 = pilule.y + pilule.w;
    // Barre étendue : bords haut et côtés poussés 2 px hors de l'écran, sinon l'anticrénelage laissait la
    // première rangée et les colonnes du bord translucides (~90 %).
    float x0 = mix(pilule.x, -2.0, pl);
    float x1 = mix(pilule.x + pilule.z, taille.x + 2.0, pl);
    float y0 = mix(py0, -2.0, ph);
    // Bas de la barre : visé 2 px sous basBarre puis coupé net à basBarre (ci-dessous) ; l'anticrénelage laissait la
    // dernière rangée translucide (70-90 %) et le fond d'écran transparaissait sous la barre.
    float y1 = mix(py1, basBarre + 2.0, ph);
    float rb = rayonPilule * (1.0 - ph);
    float d = forme(p, x0, x1, y0, y1, rb);
    float a = clamp(0.5 - d, 0.0, 1.0);
    if (ph > 0.0 && y1 > basBarre) {     // barre en cours d'extension ou étendue seulement (pas l'îlot déplié)
        a *= step(p.y, basBarre);
    }
    // Oreilles : quart de cercle creux qui raccorde chaque côté de l'encoche au bord haut, s'effacent
    // quand la barre s'étend (elle touche alors les bords de l'écran).
    float e = colle * oreille * clamp(1.0 - ph, 0.0, 1.0);
    if (e > 0.5) {
        float dx = max(x0 - p.x, p.x - x1);
        if (dx > 0.0 && dx < e && p.y < e) {
            float dc = length(vec2(e - dx, e - p.y));   // distance au centre du cercle creux
            a = max(a, clamp(dc - e + 0.5, 0.0, 1.0));
        }
    }
    // Ombre portée : même forme décalée vers le bas, fondue sur « portee » (tient dans la marge de la fenêtre de
    // l'îlot) ; s'efface quand la barre s'étend.
    float ds = forme(p - vec2(0.0, decalage), x0, x1, y0, y1, rb);
    float o = ombre * (1.0 - smoothstep(-2.0, portee, ds)) * clamp(1.0 - ph, 0.0, 1.0);
    vec4 voile = vec4(couleur.rgb * couleur.a, couleur.a);
    vec4 fond = texture(source, qt_TexCoord0);
    vec4 c = avecFond > 0.5 ? vec4(fond.rgb * (1.0 - couleur.a) + voile.rgb, 1.0) : voile;
    fragColor = (c * a + vec4(0.0, 0.0, 0.0, o) * (1.0 - a)) * qt_Opacity;
}
