"""Contrôles des popups Plasma (boutons, champs, curseurs, interrupteurs, listes, onglets…).

Appelé par generer.py. Boutons de l'îlot (gris translucide), champs des applications Qt (entraille-kvantum) ;
survols et sélections en blanc transparent, pour rester lisibles sur toutes les matières de popup.
Un fichier présent dans le thème remplace celui de Breeze en entier : tous ses éléments doivent être fournis.
"""
C = 8  # taille des pièces centrales
BORNE = 'fill="#000" fill-opacity="0.001"'
COTES = (("topleft", "top", "topright"), ("left", "center", "right"), ("bottomleft", "bottom", "bottomright"))


def gris(v):
    """Niveau de gris (0-255) ou couleur « #rrggbb »."""
    return v if isinstance(v, str) else f"rgb({v},{v},{v})"


def quart(cx, cy, r, sx, sy):
    b = 1 if sx * sy > 0 else 0
    return f"M{cx},{cy} L{cx + sx * r},{cy} A{r},{r} 0 0 {b} {cx},{cy + sy * r} Z"


class Planche:
    """Un fichier SVG : les éléments sont posés les uns à la suite des autres."""

    def __init__(self):
        self.corps, self.x, self.h = [], 0, 0

    def _avance(self, w, h):
        self.x += w + 4
        self.h = max(self.h, h)

    def cadre(self, prefixe, r, fond=None, contour=0.0, marges=None, retraits=None, vide=0):
        """Rectangle arrondi en 9 pièces. fond : (gris ou couleur, opacité) ; contour : opacité du trait blanc de 1 px.
        vide : bande transparente de ce nombre de px au-dessus et au-dessous du dessin."""
        f = r if r >= 1 else 2
        remplit = f'fill="{gris(fond[0])}" fill-opacity="{fond[1]:.3f}"' if fond else None
        ligne = f'fill="#fff" fill-opacity="{contour}"'
        x, y = (self.x, self.x + f, self.x + f + C), (vide, f + vide, f + vide + C)
        for j in range(3):
            for i in range(3):
                w, h, px, py = C if i == 1 else f, C if j == 1 else f, x[i], y[j]
                o = [f'<rect x="{px}" y="{0 if j == 0 else py}" width="{w}" height="{h if j == 1 else h + vide}" {BORNE}/>']
                if i != 1 and j != 1 and r > 0:
                    sx, sy = (-1 if i == 0 else 1), (-1 if j == 0 else 1)
                    cx, cy = (px + f if i == 0 else px), (py + f if j == 0 else py)
                    if remplit:
                        o.append(f'<path d="{quart(cx, cy, r, sx, sy)}" {remplit}/>')
                    if contour:
                        o.append(f'<path d="{quart(cx, cy, r, sx, sy)} {quart(cx, cy, r - 1, sx, sy)}" '
                                 f'fill-rule="evenodd" {ligne}/>')
                else:
                    if remplit:
                        o.append(f'<rect x="{px}" y="{py}" width="{w}" height="{h}" {remplit}/>')
                    if contour and i != 1:
                        o.append(f'<rect x="{px if i == 0 else px + w - 1}" y="{py}" width="1" height="{h}" {ligne}/>')
                    if contour and j != 1:
                        o.append(f'<rect x="{px}" y="{py if j == 0 else py + h - 1}" width="{w}" height="1" {ligne}/>')
                self.corps.append(f'<g id="{prefixe}{COTES[j][i]}">{"".join(o)}</g>')
        self._avance(2 * f + C, 2 * (f + vide) + C)
        for genre, valeurs in (("margin", marges), ("inset", retraits)):
            if valeurs is not None:
                self.indices(prefixe, genre, valeurs)

    def indices(self, prefixe, genre, valeurs):
        """Marges de contenu ou retraits : (horizontal, vertical)."""
        h, v = valeurs
        for cote in ("left", "right", "top", "bottom"):
            w, k = (h, 2) if cote in ("left", "right") else (2, v)
            self.boite(f"{prefixe}hint-{cote}-{genre}", w, k)

    def boite(self, ident, w, h, dessin=""):
        """Élément simple de taille w × h ; dessin : fonction (x, y du centre) → SVG."""
        contenu = dessin(self.x + w / 2, h / 2) if dessin else ""
        # Marge de 0 : un élément de taille nulle serait ignoré par Plasma, on lui laisse une épaisseur infime.
        borne = f'<rect x="{self.x}" y="0" width="{w or .001}" height="{h or .001}" {BORNE}/>'
        self.corps.append(f'<g id="{ident}">{borne}{contenu}</g>')
        self._avance(w, h)

    def svg(self):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.x}" height="{self.h}">'
                f'{"".join(self.corps)}</svg>\n')


def disque(r, v, alpha=1.0, trait=0.0):
    """Disque gris, avec un trait blanc intérieur de 1 px si demandé."""
    def dessin(cx, cy):
        s = f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{gris(v)}" fill-opacity="{alpha}"/>' if alpha else ""
        if trait:
            s += f'<circle cx="{cx}" cy="{cy}" r="{r - .5}" fill="none" stroke="#fff" stroke-opacity="{trait}"/>'
        return s
    return dessin


def ajout(dessous, total):
    """Opacité à poser sur un voile blanc « dessous » pour obtenir l'opacité « total »."""
    return max(0.0, (total - dessous) / (1 - dessous)) if dessous < 1 else 0.0


def fichiers(V):
    """{chemin : contenu SVG}."""
    RP = V["rayon_petit"]
    RL = 5                       # lignes de liste : comme entraille-kvantum
    FOCUS = V["contour_champ_actif_qt"]
    CLAIR = V["symboles_qt"]     # case cochée, rail rempli, jauges
    ALLUME = round(CLAIR * .7)   # interrupteur allumé : la pastille claire doit rester visible dessus
    ENCRE = 24                   # dessin sur fond clair
    SURVOL_ALPHA, CHOIX_ALPHA = V["survol_alpha"], V["controle_survol_alpha"]
    MARGE = (6, 6)
    TRAIT = f'fill="#fff" fill-opacity="{V["contour_alpha"]}"'
    s = {}

    # Boutons : gris translucide sans contour de ceux de l'îlot (BoutonTexte.qml). Servent aussi de fond aux cases à
    # cocher (16 px), d'où le rayon limité à 6 : à 8, une case devient ronde et se confond avec un bouton radio.
    # Le survol, l'appui et le focus se posent par-dessus le fond au repos : on n'ajoute que la différence.
    RB = min(RP, 6)
    REPOS, SURVOL, APPUI = V["controle_alpha"], V["controle_survol_alpha"], V["controle_survol_alpha"] + .1
    p = Planche()
    p.cadre("shadow-", 3, marges=(3, 3))
    p.cadre("normal-", RB, (255, REPOS), marges=MARGE)
    p.cadre("focus-background-", RB, (255, .001), FOCUS, MARGE)
    p.cadre("pressed-", RB, (255, ajout(REPOS, APPUI)), marges=MARGE)
    p.cadre("hover-", RB, (255, ajout(REPOS, SURVOL)), marges=(0, 0))
    p.cadre("focus-", RB, None, FOCUS, (0, 0))
    p.cadre("toolbutton-hover-", RB, (255, SURVOL_ALPHA), marges=(4, 4))
    p.cadre("toolbutton-pressed-", RB, (255, REPOS), marges=(4, 4))
    p.cadre("toolbutton-focus-", RB, None, FOCUS, (0, 0))
    s["button"] = p

    # Boutons ronds : comme Rond.qml de l'îlot.
    p = Planche()
    for prefixe, t in (("", 32), ("16-16-", 16), ("22-22-", 22), ("24-24-", 24)):
        p.boite(f"{prefixe}normal", t, t, disque(t / 2, 255, REPOS))
        p.boite(f"{prefixe}hover", t, t, disque(t / 2, 255, SURVOL))
        p.boite(f"{prefixe}pressed", t, t, disque(t / 2, 255, APPUI))
        p.boite(f"{prefixe}focus", t, t, disque(t / 2, 255, SURVOL, FOCUS))
    s["actionbutton"] = p

    # Champs de saisie : survol et saisie ne changent que le contour.
    p = Planche()
    p.cadre("base-", RP, (20, 1), .10, MARGE)
    p.cadre("hover-", RP, None, .10, (0, 0))
    p.cadre("focus-", RP, None, FOCUS, (0, 0))
    p.cadre("focusframe-", RP, None, FOCUS, (0, 0))
    p.boite("hint-focus-over-base", 2, 2)
    s["lineedit"] = p

    # Coches : pastille claire qui couvre le fond de la case (16 px).

    def coche(cx, cy):
        return (f'<rect x="{cx - 8}" y="{cy - 8}" width="16" height="16" rx="{RB}" fill="{gris(CLAIR)}"/>'
                f'<path d="M{cx - 4},{cy + .5} L{cx - 1},{cy + 3.5} L{cx + 4},{cy - 3}" fill="none" '
                f'stroke="{gris(ENCRE)}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>')
    p = Planche()
    p.boite("checkbox", 16, 16, coche)
    p.boite("radiobutton", 16, 16, disque(3, CLAIR))
    s["checkmarks"] = p

    p = Planche()
    p.boite("normal", 16, 16, disque(8, 20, 1, .22))
    p.boite("checked", 16, 16, disque(8, CLAIR))
    p.boite("symbol", 6, 6, disque(3, ENCRE))
    p.boite("hover", 16, 16, disque(8, 255, 0, FOCUS))
    p.boite("focus", 16, 16, disque(8, 255, 0, FOCUS))
    p.boite("shadow", 16, 16)
    p.boite("hint-size", 16, 16)
    s["radiobutton"] = p

    # Curseurs : rail et poignée de la taille de ceux des applications Qt.
    rail, poignee = V["curseur_qt"], V["poignee_curseur_qt"]
    p = Planche()
    p.cadre("groove-", rail / 2, (255, V["controle_alpha"]))
    p.cadre("groove-highlight-", rail / 2, (CLAIR, 1))
    for sens in ("horizontal", "vertical"):
        p.boite(f"{sens}-slider-handle", poignee, poignee, disque(poignee / 2, 225))
        p.boite(f"{sens}-slider-hover", poignee, poignee, disque(poignee / 2, 255))
        p.boite(f"{sens}-slider-focus", poignee + 6, poignee + 6, disque(poignee / 2 + 3, 255, 0, FOCUS))
        p.boite(f"{sens}-slider-shadow", poignee, poignee)
    p.boite("hint-handle-size", poignee, poignee)
    s["slider"] = p

    # Interrupteurs : pilule 36 × 20, pastille de 14 px à 3 px du bord.
    def bout(cote, v, alpha):
        def dessin(cx, cy):
            sx = -1 if cote == "left" else 1
            x0 = cx - 5 * sx
            return (f'<path d="M{x0},{cy - 10} A10,10 0 0 {1 if sx > 0 else 0} {x0},{cy + 10} Z" '
                    f'fill="{gris(v)}" fill-opacity="{alpha}"/>')
        return dessin
    p = Planche()
    for etat, v, alpha in (("inactive", 255, V["controle_alpha"]), ("active", ALLUME, 1)):
        p.boite(f"{etat}-left", 10, 20, bout("left", v, alpha))
        p.boite(f"{etat}-center", 8, 20, lambda cx, cy, v=v, alpha=alpha:
                f'<rect x="{cx - 4}" y="{cy - 10}" width="8" height="20" fill="{gris(v)}" fill-opacity="{alpha}"/>')
        p.boite(f"{etat}-right", 10, 20, bout("right", v, alpha))
    p.boite("handle", 20, 20, disque(7, 235))
    p.boite("handle-hover", 20, 20, disque(7, 255))
    p.boite("handle-pressed", 20, 20, disque(7, 255))
    p.boite("handle-focus", 20, 20, disque(9, 255, 0, FOCUS))
    p.boite("handle-shadow", 20, 20)
    p.boite("hint-bar-size", 36, 20)
    p.boite("hint-stretch-borders", 4, 4)
    s["switch"] = p

    # Barres de défilement : discrètes, plus claires au survol.
    p = Planche()
    p.cadre("slider-", 3, (255, V["defilement_alpha"]), retraits=MARGE)
    p.cadre("mouseover-slider-", 3, (255, V["defilement_survol_alpha"]), retraits=MARGE)
    p.cadre("background-vertical-", 3, (255, .05), retraits=MARGE)
    p.cadre("background-horizontal-", 3, (255, .05), retraits=MARGE)
    p.boite("hint-scrollbar-size", 6, 6)
    s["scrollbar"] = p

    # Onglets : pastille bleue des réglages actifs de l'îlot derrière l'onglet actif (environ 38 px de haut), sans toucher le
    # trait de l'en-tête.
    RO = min(V["rayon_tuile"], 15)
    p = Planche()
    for bord in ("north", "south"):
        p.cadre(f"{bord}-active-tab-", RO, (V["bleu_ilot"], 1), 0, (6, 10), vide=3)
    for bord in ("east", "west"):
        p.cadre(f"{bord}-active-tab-", RO, (V["bleu_ilot"], 1), 0, (6, 6))
    s["tabbar"] = p

    # Jauges.
    for nom in ("bar_meter_horizontal", "bar_meter_vertical"):
        p = Planche()
        p.cadre("bar-inactive-", 3, (255, V["tuile_alpha"]))
        p.cadre("bar-active-", 3, (CLAIR, 1))
        p.boite("hint-bar-size", 6, 6)
        s[nom] = p

    # Lignes de liste.
    p = Planche()
    p.cadre("normal-", RL)
    p.cadre("hover-", RL, (255, SURVOL_ALPHA))
    p.cadre("selected-", RL, (255, V["controle_alpha"]))
    p.cadre("selected+hover-", RL, (255, CHOIX_ALPHA))
    s["viewitem"] = p

    p = Planche()
    p.cadre("normal-", RL, marges=MARGE)
    p.cadre("hover-", RL, (255, SURVOL_ALPHA), marges=MARGE)
    p.cadre("pressed-", RL, (255, V["controle_alpha"]), marges=MARGE)
    p.cadre("section-", RL, marges=MARGE)
    p.boite("separator", 40, 1, lambda cx, cy: f'<rect x="{cx - 20}" y="0" width="40" height="1" {TRAIT}/>')
    s["listitem"] = p

    # Séparateurs.
    p = Planche()
    for sens in ("horizontal", "vertical"):
        p.boite(f"{sens}-line", 1, 1, lambda cx, cy: f'<rect x="{cx - .5}" y="0" width="1" height="1" {TRAIT}/>')
    s["line"] = p

    # En-tête et pied des popups : pas de bandeau, un simple trait du côté du contenu.
    p = Planche()
    for prefixe, cote in (("header-", "bottom"), ("footer-", "top")):
        for rang in COTES:
            for nom in rang:
                w, h = C if nom in ("top", "center", "bottom") else 6, C if nom in ("left", "center", "right") else 6
                y = 5 if cote == "bottom" else 0
                ligne = (lambda cx, cy, w=w, y=y: f'<rect x="{cx - w / 2}" y="{y}" width="{w}" height="1" {TRAIT}/>') \
                    if nom.startswith(cote) else ""
                p.boite(prefixe + nom, w, h, ligne)
    p.indices("", "margin", MARGE)
    p.boite("hint-stretch-borders", 5, 5)
    s["plasmoidheading"] = p

    return {f"widgets/{nom}.svg": planche.svg() for nom, planche in s.items()}
