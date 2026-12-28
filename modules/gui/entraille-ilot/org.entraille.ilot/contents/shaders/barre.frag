// Forme de l'îlot Entraille, dessinée par la carte graphique : trois bulles qui se mélangent comme un liquide.
// Les rectangles sont calculés par Bulles.qml (repos, îlot réuni, barre étendue) ; ici, ils sont fondus l'un dans
// l'autre par un minimum adouci (« fusion » : largeur du mélange, en px ; 0 = simple réunion). Avec « colle », la
// forme épouse le haut de l'écran (encoche). Remplissage : fond d'écran flouté (« source », effet aquarelle) sous
// un voile « couleur » ; sans fond d'écran (avecFond = 0), « couleur » seule, translucide.
// Recompiler après modification :
//   qsb-qt6 --glsl "100 es,120,150" --hlsl 50 --msl 12 -o barre.frag.qsb barre.frag
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    vec4 bulle0;        // gauche : x, y, largeur, hauteur (px)
    vec4 bulle1;        // centre
    vec4 bulle2;        // droite
    vec4 couleur;       // voile en haut de la forme (alpha = opacité du voile)
    vec4 couleurBas;    // voile en bas ; identique hors matière « verre dégradé »
    vec4 bord;          // liseré intérieur de 1 px (alpha = opacité ; 0 en barre étendue)
    vec4 rayons;        // rayon des coins de chaque bulle, px (w inutilisé)
    vec4 debords;       // débordement vers le bas au milieu de chaque bulle, px (w : hauteur de référence)
    vec2 taille;        // taille de l'élément (toute la fenêtre de l'îlot), px
    float qt_Opacity;
    float fusion;       // largeur du mélange entre bulles, px
    float avecFond;     // 1 = fond d'écran flouté disponible dans « source »
    float colle;        // 1 = collé au haut de l'écran (encoche) : coins du haut droits, raccords concaves
    float oreille;      // rayon des raccords concaves, px (0 en barre étendue)
    float ombre;        // opacité de l'ombre portée (effacée en barre étendue)
    float portee;       // px : longueur du fondu de l'ombre
    float decalage;     // px : ombre décalée vers le bas
    float coupe;        // px : rien n'est dessiné sous cette ligne (bas de la barre étendue)
};
layout(binding = 1) uniform sampler2D source;

// Distance signée au bord d'une bulle (négative dedans).
float bulle(vec2 p, vec4 b, float rayon) {
    vec2 demi = max(b.zw * 0.5, vec2(0.0));
    vec2 centre = b.xy + b.zw * 0.5;
    float r = max(0.0, min(rayon, min(demi.x, demi.y)));
    r = (p.y < centre.y) ? r * (1.0 - colle) : r;      // encoche : coins du haut droits
    vec2 q = abs(p - centre) - demi + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Minimum adouci : les deux formes s'attirent et se rejoignent par un col, comme deux gouttes.
float melange(float a, float b) {
    float k = max(fusion, 0.001);
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

float forme(vec2 p) {
    return melange(melange(bulle(p, bulle0, rayons.x), bulle(p, bulle1, rayons.y)), bulle(p, bulle2, rayons.z));
}

void main() {
    vec2 p = qt_TexCoord0 * taille;
    // Débordement : la forme est étirée (ou tassée) en hauteur, d'une quantité qui ondule d'une bulle à l'autre.
    float c0 = bulle0.x + bulle0.z * 0.5, c1 = bulle1.x + bulle1.z * 0.5, c2 = bulle2.x + bulle2.z * 0.5;
    float versCentre = smoothstep(c0, c1, p.x), versDroite = smoothstep(c1, c2, p.x);
    float ventre = mix(mix(debords.x, debords.y, versCentre), debords.z, versDroite);
    p.y *= debords.w / max(1.0, debords.w + ventre);
    float d = forme(p);
    vec3 dist = vec3(bulle(p, bulle0, rayons.x), bulle(p, bulle1, rayons.y), bulle(p, bulle2, rayons.z));
    float a = clamp(0.5 - d, 0.0, 1.0) * clamp(coupe - p.y + 0.5, 0.0, 1.0);
    // Oreilles : quart de cercle creux qui raccorde chaque côté de l'encoche au bord haut.
    float e = colle * oreille;
    if (e > 0.5) {
        float dx = max(bulle0.x - p.x, p.x - bulle2.x - bulle2.z);
        if (dx > 0.0 && dx < e && p.y < e) {
            a = max(a, clamp(length(vec2(e - dx, e - p.y)) - e + 0.5, 0.0, 1.0));
        }
    }
    // Ombre portée : même forme décalée vers le bas, fondue sur « portee ».
    float o = ombre * (1.0 - smoothstep(-2.0, portee, forme(p - vec2(0.0, decalage))));
    // Qt transmet les couleurs déjà multipliées par leur opacité.
    // Dégradé : du haut au bas de la bulle à cet endroit. Les hauteurs peuvent être très différentes (îlot déplié à
    // côté de bulles au repos) : poids selon la distance, mélange limité au col.
    vec3 poids = exp((min(dist.x, min(dist.y, dist.z)) - dist) / max(fusion * 0.5, 1.0));
    vec2 h = (bulle0.yw * poids.x + bulle1.yw * poids.y + bulle2.yw * poids.z) / (poids.x + poids.y + poids.z);
    vec4 voile = mix(couleur, couleurBas, clamp((p.y - h.x) / max(h.y, 1.0), 0.0, 1.0));
    vec4 fond = texture(source, qt_TexCoord0);
    vec4 c = avecFond > 0.5 ? vec4(fond.rgb * (1.0 - voile.a) + voile.rgb, 1.0) : voile;
    // Liseré : suit la forme fondue, cols compris.
    vec4 l = bord * clamp(1.0 - abs(d + 0.75), 0.0, 1.0);
    c = c * (1.0 - l.a) + l;
    fragColor = (c * a + vec4(0.0, 0.0, 0.0, o) * (1.0 - a)) * qt_Opacity;
}
