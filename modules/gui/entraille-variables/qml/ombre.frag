// Ombre commune du thème Entraille autour d'un rectangle arrondi (Matiere.qml) : même calcul que l'ombre de la
// pilule (entraille-ilot, shaders/barre.frag). Fondu sur « portee » px depuis le bord de la forme décalée vers le
// bas, et rien sous la forme elle-même : une matière translucide ne laisse jamais voir l'ombre à travers.
// Recompiler après modification :
//   qsb-qt6 --glsl "100 es,120,150" --hlsl 50 --msl 12 -o ombre.frag.qsb ombre.frag
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 taille;        // taille de l'élément (forme + marges de l'ombre), px
    vec4 forme;         // rectangle de la forme dans l'élément : x, y, largeur, hauteur (px)
    float rayon;        // px
    float ombre;        // opacité de l'ombre au bord de la forme
    float portee;       // px : longueur du fondu
    float decalage;     // px : ombre décalée vers le bas
};

// Distance signée au bord du rectangle arrondi (négative dedans).
float distanceForme(vec2 p) {
    vec2 demi = forme.zw * 0.5;
    vec2 centre = forme.xy + demi;
    float r = max(0.0, min(rayon, min(demi.x, demi.y)));
    vec2 q = abs(p - centre) - demi + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 p = qt_TexCoord0 * taille;
    float a = clamp(0.5 - distanceForme(p), 0.0, 1.0);
    float ds = distanceForme(p - vec2(0.0, decalage));
    float o = ombre * (1.0 - smoothstep(-2.0, portee, ds));
    fragColor = vec4(0.0, 0.0, 0.0, o * (1.0 - a)) * qt_Opacity;
}
