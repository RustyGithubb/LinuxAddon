#!/usr/bin/env python3
"""Génère Entraille/Entraille.svg pour Kvantum (style des applications Qt).

Chaque cadre est un rectangle arrondi découpé en 9 pièces, décliné par état.
Les paramètres de comportement (tailles, marges, couleurs du texte) sont dans Entraille/Entraille.kvconfig.
Rayons des cadres : variables du thème (module entraille-variables). Usage : generer.py [fichier SVG de sortie].
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "entraille-variables"))
import theme  # noqa: E402  (variables du thème : module entraille-variables)

V = theme.charger()

SORTIE = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent / "Entraille" / "Entraille.svg"
RP, RM = V["rayon_petit"], V["rayon_popup"]     # boutons, champs, onglets, infobulles / menus

# --- Réglages ---------------------------------------------------------------
# État : (gris du fond, opacité du fond, opacité du contour blanc). None = rien.
BLANC = "255,255,255"
CADRES = {  # élément : (rayon, {état: style})
    "button":      (RP, {"normal": (V["gris_bouton_qt"], 1, V["contour_bouton_qt"]), "focused": (V["gris_bouton_survol_qt"], 1, .09),
                        "pressed": (V["gris_bouton_appui_qt"], 1, V["contour_bouton_actif_qt"]),
                        "toggled": (V["gris_bouton_coche_qt"], 1, V["contour_bouton_actif_qt"]), "disabled": (36, 1, .03)}),
    "tbutton":     (RP, {"normal": None, "focused": (52, 1, .06), "pressed": (70, 1, .08),
                        "toggled": (62, 1, .08), "disabled": None}),
    "lineedit":    (RP, {"normal": (20, 1, .10), "focused": (20, 1, V["contour_champ_actif_qt"]),
                        "pressed": (20, 1, V["contour_champ_actif_qt"]), "toggled": (20, 1, V["contour_champ_actif_qt"]), "disabled": (24, 1, .04)}),
    "tab":         (RP, {"normal": None, "focused": (40, 1, 0), "pressed": (58, 1, .06),
                        "toggled": (58, 1, .06), "disabled": None}),
    "tabframe":    (8, {"normal": (24, 1, .07)}),
    "menu":        (RM, {"normal": (30, 1, .10)}),
    "menuitem":    (5, {"normal": None, "focused": (88, 1, 0), "pressed": (88, 1, 0),
                        "toggled": (88, 1, 0)}),
    "menubaritem": (5, {"normal": None, "focused": (58, 1, 0), "pressed": (70, 1, 0),
                        "toggled": (70, 1, 0)}),
    "tooltip":     (RP, {"normal": (36, 1, .10)}),
    "itemview":    (5, {"normal": None, "focused": (40, 1, 0), "pressed": (88, 1, 0),
                        "toggled": (70, 1, 0)}),
    "scrollbarslider": (3, {"normal": (255, V["defilement_alpha"], 0), "focused": (255, V["defilement_survol_alpha"], 0),
                            "pressed": (255, V["defilement_appui_alpha"], 0), "disabled": (255, .08, 0)}),
    "slider":      (2, {"normal": (64, 1, 0), "toggled": (190, 1, 0), "focused": (64, 1, 0),
                        "disabled": (40, 1, 0)}),
    "progress":    (3, {"normal": (46, 1, 0)}),
    "progress-pattern": (3, {"normal": (190, 1, 0)}),
    "header":      (0, {"normal": (32, 1, .05), "focused": (40, 1, .05), "pressed": (46, 1, .05)}),
    "group":       (8, {"normal": (255, .03, .07)}),
    "common":      (RP, {"normal": (0, 0, .08)}),
}
INDIC = V["symboles_qt"]          # gris des symboles (flèches, coches)
INDIC_OFF = V["symboles_off_qt"]  # symboles désactivés
COCHE_FOND = 200   # case cochée / radio cochée
# ---------------------------------------------------------------------------

C = 8
ETATS = ("normal", "focused", "pressed", "toggled", "disabled")
BORNE = 'fill="#000" fill-opacity="0.001"'


def quart(cx, cy, r, sx, sy):
    b = 1 if sx * sy > 0 else 0
    return f"M{cx},{cy} L{cx + sx * r},{cy} A{r},{r} 0 0 {b} {cx},{cy + sy * r} Z"


def gris(v):
    return f"rgb({v},{v},{v})"


def cadre(nom, ox, oy, r, style):
    """Intérieur (nom) + 8 pièces de bord (nom-côté)."""
    f = max(r, 2)
    gv, ga, ca = style
    fond = f'fill="{gris(gv)}" fill-opacity="{ga}"' if ga else 'fill="none"'
    ligne = f'fill="rgb({BLANC})" fill-opacity="{ca}"'
    x = [ox, ox + f, ox + f + C]
    y = [oy, oy + f, oy + f + C]
    cotes = [["topleft", "top", "topright"], ["left", None, "right"], ["bottomleft", "bottom", "bottomright"]]
    o = []
    for j in range(3):
        for i in range(3):
            w = C if i == 1 else f
            h = C if j == 1 else f
            px, py = x[i], y[j]
            ident = nom if (i == 1 and j == 1) else f"{nom}-{cotes[j][i]}"
            c = [f'<rect x="{px}" y="{py}" width="{w}" height="{h}" {BORNE}/>']
            if i != 1 and j != 1 and r > 0:
                sx, sy = (-1 if i == 0 else 1), (-1 if j == 0 else 1)
                cx, cy = (px + f if i == 0 else px), (py + f if j == 0 else py)
                if ga:
                    c.append(f'<path d="{quart(cx, cy, r, sx, sy)}" {fond}/>')
                if ca:
                    c.append(f'<path d="{quart(cx, cy, r, sx, sy)} {quart(cx, cy, r - 1, sx, sy)}" '
                             f'fill-rule="evenodd" {ligne}/>')
            else:
                if ga:
                    c.append(f'<rect x="{px}" y="{py}" width="{w}" height="{h}" {fond}/>')
                if ca and not (i == 1 and j == 1):
                    if i != 1:
                        lx = px if i == 0 else px + w - 1
                        c.append(f'<rect x="{lx}" y="{py}" width="1" height="{h}" {ligne}/>')
                    if j != 1:
                        ly = py if j == 0 else py + h - 1
                        c.append(f'<rect x="{px}" y="{ly}" width="{w}" height="1" {ligne}/>')
            o.append(f'<g id="{ident}">{"".join(c)}</g>')
    return o, 2 * f + C


def ombre(nom, ox, oy, d, r, style):
    """Ombre d'un menu ou d'une infobulle (nom-shadow-côté) : d px d'ombre autour du bord (r px) de l'élément.
    Sans ces pièces, Kvantum prend celles de son thème par défaut, avec leur cadre gris."""
    gv, _, ca = style
    f, op = d + r, V["ombre_opacite"] if V["ombre"] else 0
    x, y = [ox, ox + f, ox + f + C], [oy, oy + f, oy + f + C]
    cotes = [["topleft", "top", "topright"], ["left", None, "right"], ["bottomleft", "bottom", "bottomright"]]
    # Fondu en trois paliers, de l'élément vers l'extérieur.
    def fondu(debut):
        return "".join(f'<stop offset="{debut + (1 - debut) * t:.4f}" stop-color="#000" stop-opacity="{op * a:.4f}"/>'
                       for t, a in ((0, .8), (.35, .4), (.7, .12), (1, 0)))
    o = []
    for j in range(3):
        for i in range(3):
            if i == 1 and j == 1:
                continue
            w, h = C if i == 1 else f, C if j == 1 else f
            px, py = x[i], y[j]
            ident = f"{nom}-shadow-{cotes[j][i]}"
            sx, sy = i - 1, j - 1                                    # vers l'extérieur
            cx, cy = (px + f if i == 0 else px), (py + f if j == 0 else py)   # coin côté intérieur
            c = [f'<rect x="{px}" y="{py}" width="{w}" height="{h}" {BORNE}/>']
            if sx and sy:
                o.append(f'<defs><radialGradient id="g-{ident}" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" '
                         f'r="{f}">{fondu(r / f)}</radialGradient></defs>')
                c.append(f'<path d="{quart(cx, cy, f, sx, sy)} {quart(cx, cy, r, sx, sy)}" fill-rule="evenodd" '
                         f'fill="url(#g-{ident})"/>')
                c.append(f'<path d="{quart(cx, cy, r, sx, sy)}" fill="{gris(gv)}"/>')
                c.append(f'<path d="{quart(cx, cy, r, sx, sy)} {quart(cx, cy, r - 1, sx, sy)}" fill-rule="evenodd" '
                         f'fill="rgb({BLANC})" fill-opacity="{ca}"/>')
            else:
                o.append(f'<defs><linearGradient id="g-{ident}" gradientUnits="userSpaceOnUse" x1="{cx}" y1="{cy}" '
                         f'x2="{cx + sx * f}" y2="{cy + sy * f}">{fondu(r / f)}</linearGradient></defs>')

                def bande(de, a, remplissage):   # de..a : distance au bord intérieur
                    if sx:
                        return (f'<rect x="{cx + (de if sx > 0 else -a)}" y="{py}" width="{a - de}" height="{h}" '
                                f'{remplissage}/>')
                    return (f'<rect x="{px}" y="{cy + (de if sy > 0 else -a)}" width="{w}" height="{a - de}" '
                            f'{remplissage}/>')
                c.append(bande(r, f, f'fill="url(#g-{ident})"'))
                c.append(bande(0, r, f'fill="{gris(gv)}"'))
                c.append(bande(r - 1, r, f'fill="rgb({BLANC})" fill-opacity="{ca}"'))
            o.append(f'<g id="{ident}">{"".join(c)}</g>')
    # Repères lus par Kvantum : part de l'ombre dans chaque côté.
    hx = ox + 2 * f + C + 4
    for k, cote in enumerate(("top", "bottom", "left", "right")):
        o.append(f'<rect id="{nom}-shadow-hint-{cote}" x="{hx + 6 * k}" y="{oy}" width="{2 if k < 2 else d}" '
                 f'height="{d if k < 2 else 2}" fill="#000"/>')
        hx += d
    return o, 2 * f + C


def chevron(direction, cx, cy, v, t=3.0):
    pts = {"down": [(-t, -t / 2), (0, t / 2), (t, -t / 2)], "up": [(-t, t / 2), (0, -t / 2), (t, t / 2)],
           "right": [(-t / 2, -t), (t / 2, 0), (-t / 2, t)], "left": [(t / 2, -t), (-t / 2, 0), (t / 2, t)]}
    d = "M" + " L".join(f"{cx + a},{cy + b}" for a, b in pts[direction])
    return (f'<path d="{d}" fill="none" stroke="{gris(v)}" stroke-width="1.6" '
            f'stroke-linecap="round" stroke-linejoin="round"/>')


def indicateurs(ox, oy):
    o, s, pas = [], 16, 20
    x = ox

    def bloc(ident, contenu):
        nonlocal x
        o.append(f'<g id="{ident}"><rect x="{x}" y="{oy}" width="{s}" height="{s}" {BORNE}/>{contenu}</g>')
        x += pas

    for etat in ETATS:
        v = INDIC_OFF if etat == "disabled" else (255 if etat in ("focused", "pressed") else INDIC)
        for direction in ("up", "down", "left", "right"):
            bloc(f"arrow-{direction}-{etat}", chevron(direction, x + s / 2, oy + s / 2, v))
        bloc(f"tree-plus-{etat}", chevron("right", x + s / 2, oy + s / 2, v))
        bloc(f"tree-minus-{etat}", chevron("down", x + s / 2, oy + s / 2, v))

    for etat in ("normal", "focused", "pressed", "disabled"):
        off = etat == "disabled"
        bord = .08 if off else (.35 if etat != "normal" else .22)
        vide = (f'<rect x="{x + .5}" y="{oy + .5}" width="{s - 1}" height="{s - 1}" rx="4" fill="{gris(20)}" '
                f'stroke="#fff" stroke-opacity="{bord}"/>')
        bloc(f"checkbox-{etat}", vide)
        plein_v = 90 if off else (230 if etat != "normal" else COCHE_FOND)
        plein = f'<rect x="{x}" y="{oy}" width="{s}" height="{s}" rx="4" fill="{gris(plein_v)}"/>'
        coche = (f'<path d="M{x + 4},{oy + 8.5} L{x + 7},{oy + 11.5} L{x + 12},{oy + 5}" fill="none" '
                 f'stroke="{gris(24)}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>')
        bloc(f"checkbox-checked-{etat}", plein + coche)
        tiret = (f'<rect x="{x}" y="{oy}" width="{s}" height="{s}" rx="4" fill="{gris(plein_v)}"/>'
                 f'<path d="M{x + 4.5},{oy + 8} L{x + 11.5},{oy + 8}" stroke="{gris(24)}" stroke-width="2" '
                 f'stroke-linecap="round"/>')
        bloc(f"checkbox-tristate-{etat}", tiret)
        rond = (f'<circle cx="{x + s / 2}" cy="{oy + s / 2}" r="{s / 2 - .5}" fill="{gris(20)}" '
                f'stroke="#fff" stroke-opacity="{bord}"/>')
        bloc(f"radio-{etat}", rond)
        rond_plein = (f'<circle cx="{x + s / 2}" cy="{oy + s / 2}" r="{s / 2}" fill="{gris(plein_v)}"/>'
                      f'<circle cx="{x + s / 2}" cy="{oy + s / 2}" r="3" fill="{gris(24)}"/>')
        bloc(f"radio-checked-{etat}", rond_plein)
        curseur_v = 110 if off else (255 if etat != "normal" else 225)
        bloc(f"slidercursor-{etat}",
             f'<circle cx="{x + s / 2}" cy="{oy + s / 2}" r="{s / 2 - .5}" fill="{gris(curseur_v)}" '
             f'stroke="#000" stroke-opacity=".3"/>')
    return o, x


def main():
    corps, x, y, ligne_h = [], 0, 0, 0
    for nom, (r, etats) in CADRES.items():
        for etat, style in etats.items():
            if style is None:
                continue
            pieces, taille = cadre(f"{nom}-{etat}", x, y, r, style)
            corps += pieces
            x += taille + 6
            ligne_h = max(ligne_h, taille)
        x, y = 0, y + ligne_h + 6
        ligne_h = 0
    for nom, part in (("menu", .25), ("tooltip", .17)):   # mêmes parts que *_shadow_depth dans Entraille.kvconfig
        r, etats = CADRES[nom]
        pieces, taille = ombre(nom, x, y, round(V["ombre_taille"] * part), r, etats["normal"])
        corps += pieces
        x += taille + 80
        ligne_h = max(ligne_h, taille)
    y += ligne_h + 6
    pieces, largeur = indicateurs(0, y)
    corps += pieces
    hauteur = y + 20
    largeur = max(largeur, 400)
    SORTIE.parent.mkdir(exist_ok=True)
    SORTIE.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{largeur}" height="{hauteur}">'
                      f'{"".join(corps)}</svg>\n')
    print(f"SVG généré : {SORTIE}")


if __name__ == "__main__":
    main()
