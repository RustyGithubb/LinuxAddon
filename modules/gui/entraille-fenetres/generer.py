#!/usr/bin/env python3
"""Génère le thème Aurorae Entraille (SVG) dans ./Entraille/.

Couleurs, rayon, ombre et boutons : variables du thème (module entraille-variables, mêmes valeurs que la
décoration native entraille-decoration). Usage : generer.py [dossier de sortie] (par défaut ./Entraille).
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "entraille-variables"))
import theme  # noqa: E402  (variables du thème : module entraille-variables)

V = theme.charger()

NOM = "Entraille"
SORTIE = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent / NOM

# --- Réglages ---------------------------------------------------------------
P = V["ombre_taille"]      # taille de l'ombre (px), ombre commune du thème (sans décalage ici)
R = V["rayon_fenetre"]     # rayon des coins hauts
C = 8           # taille des pièces centrales (étirées par KWin)

ACTIF = dict(fond=theme.rgb(V["fond_barre_titre"]), reflet=theme.rgb(V["reflet_actif"]),
             contour=theme.rgb(V["contour_fenetre_actif"]), ombre=V["ombre_opacite"])
INACTIF = dict(fond=theme.rgb(V["fond_fenetre"]), reflet=theme.rgb(V["reflet_inactif"]),
               contour=theme.rgb(V["contour_fenetre_inactif"]), ombre=V["ombre_opacite"] * V["ombre_inactive"])

BOUTON = V["bouton_fenetre"]     # diamètre des boutons
BTN = {         # couleurs des boutons (RGB)
    "couleur": {"close": theme.rgb(V["rouge"]), "minimize": theme.rgb(V["orange"]),
                "maximize": theme.rgb(V["vert"]), "restore": theme.rgb(V["vert"])},   # active : rouge / orange / vert
    "inactif": theme.rgb(V["bouton_inactif"]),       # fenêtre inactive : gris
    "desactive": theme.rgb(V["bouton_desactive"]),
    "glyphe": theme.rgb(V["glyphe"]),                # symbole affiché au survol
}
# ---------------------------------------------------------------------------

L = P + R               # largeur des colonnes gauche/droite = hauteur des rangées haut/bas
W = L + C + L           # largeur totale du SVG d'une décoration
FONDU = [(0.0, 1.0), (0.25, 0.56), (0.5, 0.25), (0.75, 0.06), (1.0, 0.0)]  # atténuation de l'ombre


def rgb(c):
    return f"rgb({c})"


def stops(alpha, debut=0.0):
    """Stops d'ombre : de `debut` (bord du corps) à 1 (extérieur)."""
    return "".join(
        f'<stop offset="{debut + t * (1 - debut):.4f}" stop-color="#000" stop-opacity="{alpha * a:.3f}"/>'
        for t, a in FONDU)


def quart(cx, cy, r, sx, sy):
    """Quart de disque de centre (cx,cy), orienté vers (sx,sy) = (-1|1, -1|1)."""
    balayage = 1 if sx * sy > 0 else 0
    return (f"M{cx},{cy} L{cx + sx * r},{cy} "
            f"A{r},{r} 0 0 {balayage} {cx},{cy + sy * r} Z")


def decoration(prefixe, s, oy):
    """Les 9 pièces d'une décoration, décalées verticalement de oy."""
    a = s["ombre"]
    o = []
    defs = []

    def lin(nom, x1, y1, x2, y2):
        defs.append(f'<linearGradient id="{nom}" gradientUnits="userSpaceOnUse" '
                    f'x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{stops(a)}</linearGradient>')

    def rad(nom, cx, cy):
        defs.append(f'<radialGradient id="{nom}" gradientUnits="userSpaceOnUse" '
                    f'cx="{cx}" cy="{cy}" r="{L}">{stops(a, R / L)}</radialGradient>')

    def piece(nom, x, y, w, h, contenu, ombre):
        o.append(f'<g id="{prefixe}{nom}"><rect x="{x}" y="{y}" width="{w}" height="{h}" '
                 f'fill="url(#{ombre})"/>{contenu}</g>')

    g = prefixe.replace("-", "")
    y0, y1, y2 = oy, oy + L, oy + L + C      # haut des 3 rangées
    x0, x1, x2 = 0, L, L + C                 # gauche des 3 colonnes

    # Coins hauts : arrondis (contour, reflet, fond).
    for cote, x, cx, sx in (("topleft", x0, x1, -1), ("topright", x2, x2, 1)):
        rad(f"{g}o-{cote}", cx, y1)
        corps = "".join(f'<path d="{quart(cx, y1, r, sx, -1)}" fill="{rgb(c)}"/>'
                        for r, c in ((R, s["contour"]), (R - 1, s["reflet"]), (R - 2, s["fond"])))
        piece(cote, x, y0, L, L, corps, f"{g}o-{cote}")

    # Bord haut.
    lin(f"{g}o-top", 0, y0 + P, 0, y0)
    corps = (f'<rect x="{x1}" y="{y0 + P}" width="{C}" height="1" fill="{rgb(s["contour"])}"/>'
             f'<rect x="{x1}" y="{y0 + P + 1}" width="{C}" height="1" fill="{rgb(s["reflet"])}"/>'
             f'<rect x="{x1}" y="{y0 + P + 2}" width="{C}" height="{R - 2}" fill="{rgb(s["fond"])}"/>')
    piece("top", x1, y0, C, L, corps, f"{g}o-top")

    # Bords gauche / droit : contour 1 px puis fond (caché sous la fenêtre).
    for cote, x, bx, gx1, gx2 in (("left", x0, P, P, 0), ("right", x2, x2, x2 + R, x2 + L)):
        lin(f"{g}o-{cote}", gx1, 0, gx2, 0)
        cx = bx if cote == "left" else bx + R - 1
        corps = (f'<rect x="{bx}" y="{y1}" width="{R}" height="{C}" fill="{rgb(s["fond"])}"/>'
                 f'<rect x="{cx}" y="{y1}" width="1" height="{C}" fill="{rgb(s["contour"])}"/>')
        piece(cote, x, y1, L, C, corps, f"{g}o-{cote}")

    # Centre : fond de la barre de titre.
    o.append(f'<g id="{prefixe}center"><rect x="{x1}" y="{y1}" width="{C}" height="{C}" '
             f'fill="{rgb(s["fond"])}"/></g>')

    # Coins bas : carrés (la fenêtre n'est pas découpée par KWin), ombre arrondie.
    for cote, x, cx, bx in (("bottomleft", x0, x1, P), ("bottomright", x2, x2, x2)):
        rad(f"{g}o-{cote}", cx, y2)
        corps = (f'<rect x="{bx}" y="{y2}" width="{R}" height="{R}" fill="{rgb(s["contour"])}"/>')
        piece(cote, x, y2, L, L, corps, f"{g}o-{cote}")

    # Bord bas.
    lin(f"{g}o-bottom", 0, y2 + R, 0, y2 + L)
    corps = f'<rect x="{x1}" y="{y2}" width="{C}" height="{R}" fill="{rgb(s["contour"])}"/>'
    piece("bottom", x1, y2, C, L, corps, f"{g}o-bottom")

    return defs, o


def svg(w, h, defs, corps):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
            f'<defs>{"".join(defs)}</defs>{"".join(corps)}</svg>\n')


def fichier_decoration():
    hauteur = L + C + L
    d1, c1 = decoration("decoration-", ACTIF, 0)
    d2, c2 = decoration("decoration-inactive-", INACTIF, hauteur + 10)
    return svg(W, 2 * hauteur + 10, d1 + d2, c1 + c2)


def glyphe(bouton, cx, cy):
    """Symbole affiché au survol."""
    t = 3.2
    trait = f'stroke="{rgb(BTN["glyphe"])}" stroke-width="1.4" stroke-linecap="round" fill="none"'
    plein = f'fill="{rgb(BTN["glyphe"])}"'
    if bouton == "close":
        return (f'<path d="M{cx - t},{cy - t} L{cx + t},{cy + t} M{cx + t},{cy - t} L{cx - t},{cy + t}" {trait}/>')
    if bouton == "minimize":
        return f'<path d="M{cx - t - .6},{cy} L{cx + t + .6},{cy}" {trait}/>'
    k = 3.6
    if bouton == "maximize":   # deux triangles vers l'extérieur
        return (f'<path d="M{cx - k},{cy - k} L{cx + 1},{cy - k} L{cx - k},{cy + 1} Z" {plein}/>'
                f'<path d="M{cx + k},{cy + k} L{cx - 1},{cy + k} L{cx + k},{cy - 1} Z" {plein}/>')
    # restore : deux triangles vers l'intérieur
    return (f'<path d="M{cx - .5},{cy - .5} L{cx - k},{cy - .5} L{cx - .5},{cy - k} Z" {plein}/>'
            f'<path d="M{cx + .5},{cy + .5} L{cx + k},{cy + .5} L{cx + .5},{cy + k} Z" {plein}/>')


def fichier_bouton(bouton):
    etats = [  # (élément, couleur, glyphe ?)
        ("active-center", BTN["couleur"][bouton], False),
        ("hover-center", BTN["couleur"][bouton], True),
        ("pressed-center", BTN["couleur"][bouton], True),
        ("deactivated-center", BTN["desactive"], False),
        ("inactive-center", BTN["inactif"], False),
        ("hover-inactive-center", BTN["couleur"][bouton], True),
        ("pressed-inactive-center", BTN["couleur"][bouton], True),
        ("deactivated-inactive-center", BTN["desactive"], False),
    ]
    b, corps = BOUTON, []
    for i, (nom, couleur, avec_glyphe) in enumerate(etats):
        x = i * (b + 4)
        cx = cy = b / 2
        cx += x
        r = b / 2
        if nom.startswith("pressed"):
            couleur = ",".join(str(int(int(v) * 0.8)) for v in couleur.split(","))
        g = glyphe(bouton, cx, cy) if avec_glyphe else ""
        corps.append(f'<g id="{nom}"><rect x="{x}" y="0" width="{b}" height="{b}" fill="#000" fill-opacity="0.001"/>'
                     f'<circle cx="{cx}" cy="{cy}" r="{r - .5}" fill="{rgb(couleur)}" '
                     f'stroke="#000" stroke-opacity="0.25" stroke-width="1"/>{g}</g>')
    return svg(len(etats) * (b + 4), b, [], corps)


def main():
    SORTIE.mkdir(exist_ok=True)
    (SORTIE / "decoration.svg").write_text(fichier_decoration())
    for bouton in ("close", "minimize", "maximize", "restore"):
        (SORTIE / f"{bouton}.svg").write_text(fichier_bouton(bouton))
    print(f"Thème généré dans {SORTIE}")


if __name__ == "__main__":
    main()
