#!/usr/bin/env python3
"""Génère le thème Plasma Entraille (SVG) dans ./Entraille/.

Les éléments absents retombent sur le thème Plasma par défaut (Breeze).
Les couleurs du texte suivent le schéma de couleurs du système (module entraille-couleurs).
Couleurs, contour et rayons : variables du thème (module entraille-variables). Le reste : réglages ci-dessous.
Usage : generer.py [dossier de sortie] (par défaut ./Entraille).
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "entraille-variables"))
import theme  # noqa: E402  (variables du thème : module entraille-variables)
import controles  # noqa: E402  (boutons, champs, curseurs, listes…)

V = theme.charger()

NOM = "Entraille"
SORTIE = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent / NOM

# --- Réglages ---------------------------------------------------------------
FOND = theme.rgb(V["fond_fenetre"])   # fond des panneaux / popups
CONTOUR = "255,255,255"   # contour fin, très transparent
CONTOUR_ALPHA = V["contour_alpha"]
# Popups : matière commune du thème. Opaque : quasi opaques (opacite_popups) ; transparent, verre, aquarelle :
# teinte à matiere_opacite (flou activé dans plasmarc en verre et aquarelle). Même opacité avec ou sans le flou
# de KWin (dossiers « » et translucent/).
# Verre dégradé : (opacité du haut, opacité du bas) ; coins du haut et du bas unis, le fondu est dans les côtés et le
# centre, étirés par Plasma à la hauteur de la popup.
OPACITE = (V["matiere_opacite_haut"], V["matiere_opacite_bas"]) if V["matiere"] == "verre_degrade" else V["opacite_popups"] if V["matiere"] == "opaque" else V["matiere_opacite"]
OPACITE_FLOU = OPACITE
# Panneaux (barre du haut, dock) : toujours opaques, sans effet de verre.
# Ombre commune du thème (section « ombre ») : popups aux 3/4 de la taille des fenêtres, sans décalage
# (pièces symétriques dessinées par KWin). Ombres désactivées : taille 0, aucune pièce.
OMBRE = round(V["ombre_taille"] * 0.75)   # taille de l'ombre des popups
OMBRE_ALPHA = V["ombre_opacite"]

FRAMES = {  # fichier : rayon des coins
    "dialogs/background.svg": V["rayon_ilot"],         # popups des widgets : coins de l'îlot déplié
    "widgets/background.svg": V["rayon_popup"],        # widgets posés sur le bureau
    "widgets/tooltip.svg": V["rayon_petit"],           # infobulles
    "widgets/panel-background.svg": V["rayon_popup"],  # dock (et panneaux flottants)
}
MARGE_POPUP = 16   # place entre le bord d'un popup et son contenu (coins très arrondis)
# ---------------------------------------------------------------------------

C = 8  # taille des pièces centrales
FONDU = [(0.0, 1.0), (0.25, 0.56), (0.5, 0.25), (0.75, 0.06), (1.0, 0.0)]


def quart(cx, cy, r, sx, sy):
    b = 1 if sx * sy > 0 else 0
    return f"M{cx},{cy} L{cx + sx * r},{cy} A{r},{r} 0 0 {b} {cx},{cy + sy * r} Z"


def neuf(prefixe, ox, oy, r, fond, alpha, contour=True, masque=False):
    """9 pièces d'un rectangle arrondi de rayon r (r=0 : carré)."""
    f = max(r, 2)
    o = []
    haut, bas = alpha if isinstance(alpha, tuple) else (alpha, alpha)
    degrade = f"d-{prefixe}{ox}"
    if haut != bas and not masque:
        o.append(f'<linearGradient id="{degrade}" gradientUnits="userSpaceOnUse" x1="0" x2="0" y1="{oy + f}" y2="{oy + f + C}">'
                 f'<stop offset="0" stop-color="rgb({fond})" stop-opacity="{haut}"/>'
                 f'<stop offset="1" stop-color="rgb({fond})" stop-opacity="{bas}"/></linearGradient>')
    ligne = f'fill="rgb({CONTOUR})" fill-opacity="{CONTOUR_ALPHA}"'
    borne = 'fill="#000" fill-opacity="0.001"'
    x = [ox, ox + f, ox + f + C]
    y = [oy, oy + f, oy + f + C]
    noms = [["topleft", "top", "topright"], ["left", "center", "right"],
            ["bottomleft", "bottom", "bottomright"]]
    for j in range(3):
        if masque:
            remplissage = 'fill="#000"'
        elif j == 1 and haut != bas:
            remplissage = f'fill="url(#{degrade})"'
        else:
            remplissage = f'fill="rgb({fond})" fill-opacity="{haut if j < 2 else bas}"'
        for i in range(3):
            nom = noms[j][i]
            w = C if i == 1 else f
            h = C if j == 1 else f
            px, py = x[i], y[j]
            contenu = [f'<rect x="{px}" y="{py}" width="{w}" height="{h}" {borne}/>']
            if i != 1 and j != 1 and r > 0:  # coin arrondi
                sx, sy = (-1 if i == 0 else 1), (-1 if j == 0 else 1)
                cx, cy = (px + f if i == 0 else px), (py + f if j == 0 else py)
                contenu.append(f'<path d="{quart(cx, cy, r, sx, sy)}" {remplissage}/>')
                if contour and not masque:
                    contenu.append(f'<path d="{quart(cx, cy, r, sx, sy)} {quart(cx, cy, r - 1, sx, sy)}" '
                                   f'fill-rule="evenodd" {ligne}/>')
            else:
                contenu.append(f'<rect x="{px}" y="{py}" width="{w}" height="{h}" {remplissage}/>')
                if contour and not masque and nom != "center":
                    lx = px if i == 0 else (px + w - 1 if i == 2 else px)
                    ly = py if j == 0 else (py + h - 1 if j == 2 else py)
                    lw = 1 if i != 1 else w
                    lh = 1 if j != 1 else h
                    if i != 1 and j != 1:  # coin carré : deux traits
                        contenu.append(f'<rect x="{px}" y="{ly}" width="{w}" height="1" {ligne}/>')
                        contenu.append(f'<rect x="{lx}" y="{py}" width="1" height="{h}" {ligne}/>')
                    else:
                        contenu.append(f'<rect x="{lx}" y="{ly}" width="{lw}" height="{lh}" {ligne}/>')
            o.append(f'<g id="{prefixe}{nom}">{"".join(contenu)}</g>')
    return o, 2 * f + C


def ombre(prefixe, ox, oy, defs, r=0):
    """Pièces shadow-* : dessinées par KWin autour de la popup.
    r : rayon de la popup. Les pièces d'angle rentrent alors de r sous la fenêtre et l'ombre suit l'arrondi, au lieu
    de partir de l'angle droit (vide visible avec de grands rayons). Les marges donnent à KWin la part extérieure."""
    s, o = OMBRE, []
    q = s + r   # côté d'une pièce d'angle
    a = OMBRE_ALPHA

    def st():
        return "".join(f'<stop offset="{t}" stop-color="#000" stop-opacity="{a * k:.3f}"/>' for t, k in FONDU)

    def st_angle():
        return "".join(f'<stop offset="{(r + t * s) / q:.4f}" stop-color="#000" stop-opacity="{a * k:.3f}"/>' for t, k in FONDU)

    x = [ox, ox + q, ox + q + C]
    y = [oy, oy + q, oy + q + C]
    for j, rang in enumerate((("topleft", "top", "topright"), ("left", None, "right"),
                              ("bottomleft", "bottom", "bottomright"))):
        for i, nom in enumerate(rang):
            if nom is None:
                continue
            angle = i != 1 and j != 1
            w = C if i == 1 else q if angle else s
            h = C if j == 1 else q if angle else s
            px, py = x[i], y[j]
            forme = f'<rect x="{px}" y="{py}" width="{w}" height="{h}" '
            gid = f"g-{prefixe}{nom}".replace("/", "")
            if i != 1 and j != 1:
                cx = px + q if i == 0 else px
                cy = py + q if j == 0 else py
                defs.append(f'<radialGradient id="{gid}" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" '
                            f'r="{q}">{st_angle()}</radialGradient>')
                if r:   # rien sous la fenêtre : l'ombre se verrait à travers une matière translucide
                    sx, sy = (-1 if i == 0 else 1), (-1 if j == 0 else 1)
                    forme = f'<path fill-rule="evenodd" d="M{px},{py} h{q} v{q} h-{q} Z {quart(cx, cy, r, sx, sy)}" '
            else:
                if j == 1:
                    x1, x2 = (px + s, px) if i == 0 else (px, px + s)
                    y1 = y2 = 0
                else:
                    y1, y2 = (py + s, py) if j == 0 else (py, py + s)
                    x1 = x2 = 0
                defs.append(f'<linearGradient id="{gid}" gradientUnits="userSpaceOnUse" x1="{x1}" y1="{y1}" '
                            f'x2="{x2}" y2="{y2}">{st()}</linearGradient>')
            o.append(f'<g id="{prefixe}shadow-{nom}">{forme}fill="url(#{gid})"/></g>')
    if r:
        for i, cote in enumerate(("left", "right", "top", "bottom")):
            w, h = (s, 2) if i < 2 else (2, s)
            o.append(f'<rect id="{prefixe}shadow-hint-{cote}-margin" x="{ox}" y="{y[2] + q + 4}" width="{w}" '
                     f'height="{h}" fill="#000" fill-opacity="0.001"/>')
    return o


def fichier(r, alpha, panneau=False, marge=None):
    """marge : place laissée au contenu ; sans elle, Plasma prend le rayon."""
    defs, corps, ox = [], [], 0
    if marge:
        for i, cote in enumerate(("left", "right", "top", "bottom")):
            w, h = (marge, 2) if i < 2 else (2, marge)
            corps.append(f'<rect id="hint-{cote}-margin" x="0" y="0" width="{w}" height="{h}" '
                         f'fill="#000" fill-opacity="0.001"/>')
    for prefixe, rayon, masque in (("", r, False), ("mask-", r, True)):
        pieces, taille = neuf(prefixe, ox, 0, rayon, FOND, alpha, masque=masque)
        corps += pieces
        ox += taille + 10
    if panneau:
        # Barre du haut : collée au bord, sans arrondi (préfixe north-).
        for prefixe, masque in (("north-", False), ("north-mask-", True)):
            pieces, taille = neuf(prefixe, ox, 0, 0, FOND, alpha, masque=masque)
            corps += pieces
            ox += taille + 10
    if not panneau and OMBRE > 0:
        # Pas d'ombre KWin sur les panneaux : la barre du haut n'en a pas besoin et
        # le dock (entraille-dock) dessine la sienne, son panneau étant transparent en haut.
        corps += ombre("", ox, 0, defs, r if marge else 0)
    # Côtés étirés et non répétés : sinon le fondu du verre dégradé y devient une suite de petites bandes.
    corps.append('<rect id="hint-stretch-borders" x="0" y="0" width="2" height="2" fill="#000" fill-opacity="0.001"/>')
    largeur = ox + 2 * (OMBRE + r) + C
    hauteur = 2 * (2 * (OMBRE + r) + C) + 10
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{largeur}" height="{hauteur}">'
            f'<defs>{"".join(defs)}</defs>{"".join(corps)}</svg>\n')


def taches():
    """Gestionnaire de tâches : aucun fond derrière les icônes (ouvertes, actives, survolées)."""
    borne = 'fill="#000" fill-opacity="0.001"'
    corps, ox = [], 0
    for etat in ("normal", "focus", "hover", "attention", "minimized"):
        f = 2
        x = [ox, ox + f, ox + f + C]
        for j, rang in enumerate((("topleft", "top", "topright"), ("left", "center", "right"),
                                  ("bottomleft", "bottom", "bottomright"))):
            for i, nom in enumerate(rang):
                w = C if i == 1 else f
                h = C if j == 1 else f
                y = [0, f, f + C][j]
                corps.append(f'<g id="{etat}-{nom}"><rect x="{x[i]}" y="{y}" width="{w}" height="{h}" {borne}/></g>')
        ox += 2 * f + C + 4
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{ox}" height="{2 * 2 + C}">'
            f'{"".join(corps)}</svg>\n')


def main():
    for chemin, r in FRAMES.items():
        panneau = chemin.endswith("panel-background.svg")
        for dossier, alpha in (("", OPACITE), ("translucent/", OPACITE_FLOU), ("opaque/", 1.0)):
            cible = SORTIE / dossier / chemin
            cible.parent.mkdir(parents=True, exist_ok=True)
            cible.write_text(fichier(r, 1.0 if panneau else alpha, panneau,
                                     MARGE_POPUP if chemin == "dialogs/background.svg" else None))
    (SORTIE / "widgets/tasks.svg").write_text(taches())
    for chemin, svg in controles.fichiers(V).items():
        (SORTIE / chemin).write_text(svg)
    print(f"Thème généré dans {SORTIE}")


if __name__ == "__main__":
    main()
