#!/usr/bin/env python3
"""Variables du thème Entraille : lecture et remplacement des « @@cle@@ » dans les fichiers des modules.

Source : theme.json (ce dossier, valeurs de référence), complété et remplacé par
~/.config/entraille/theme.json (réglages de l'utilisateur) s'il existe.

Bibliothèque (générateurs Python des modules) :
    sys.path.insert(0, <dossier entraille-variables>); import theme; v = theme.charger()
Ligne de commande (scripts d'installation) :
    theme.py valeur CLE[:filtre...]    affiche une valeur
    theme.py rendre CHEMIN...          remplace les @@...@@ sur place (fichier ou dossier, récursif)

Filtres (enchaînables, « @@rouge:fonce:rgbe@@ ») :
    rgb    couleur → « 236,95,88 »       rgbe   → « 236, 95, 88 »
    qml    couleur → « 236 / 255, 95 / 255, 88 / 255 » (pour Qt.rgba)
    fonce  couleur assombrie (× 0,8 : boutons appuyés)
    verre  matière → « true » si c'est un verre (uni ou dégradé), sinon « false »
    floue  matière → « true » si elle floute ce qui est derrière (verres, aquarelle), sinon « false »
    pNN    nombre → NN % de la valeur, arrondi à l'entier (« @@ombre_taille:p25@@ » → 6)
"""
import json
import os
import re
import sys
from pathlib import Path

ICI = Path(__file__).resolve().parent
REFERENCE = ICI / "theme.json"
UTILISATEUR = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "entraille" / "theme.json"
MOTIF = re.compile(r"@@([a-z0-9_]+)((?::[a-z0-9]+)*)@@")


def _plat(donnees, origine):
    valeurs = {}
    for section, contenu in donnees.items():
        if section.startswith("_"):
            continue
        for cle, valeur in contenu.items():
            if cle in valeurs:
                raise SystemExit(f"{origine} : clé « {cle} » en double")
            valeurs[cle] = valeur
    return valeurs


def charger():
    """Valeurs de référence, remplacées par celles de l'utilisateur (clés connues seulement).
    Ombres désactivées (« ombre » faux) : taille, opacité et décalage ramenés à 0 pour tous les modules."""
    valeurs = _plat(json.loads(REFERENCE.read_text()), REFERENCE)
    if UTILISATEUR.is_file():
        for cle, valeur in _plat(json.loads(UTILISATEUR.read_text()), UTILISATEUR).items():
            if cle in valeurs:
                valeurs[cle] = valeur
    if not valeurs.get("ombre", True):
        for cle in ("ombre_taille", "ombre_opacite", "ombre_decalage"):
            valeurs[cle] = 0
    return valeurs


def composantes(couleur):
    c = couleur.lstrip("#")
    return [int(c[i:i + 2], 16) for i in (0, 2, 4)]


def rgb(couleur, sep=","):
    return sep.join(str(x) for x in composantes(couleur))


def texte(valeur):
    if isinstance(valeur, bool):
        return "true" if valeur else "false"
    return str(valeur)


FILTRES = {
    "rgb": lambda v: rgb(v),
    "rgbe": lambda v: rgb(v, ", "),
    "qml": lambda v: ", ".join(f"{x} / 255" for x in composantes(v)),
    "fonce": lambda v: "#" + "".join(f"{round(x * 0.8):02x}" for x in composantes(v)),
    "verre": lambda v: v in ("verre", "verre_degrade"),
    "floue": lambda v: v in ("verre", "verre_degrade", "aquarelle"),
}


def valeur(expression, valeurs=None):
    valeurs = valeurs if valeurs is not None else charger()
    cle, *filtres = expression.split(":")
    if cle not in valeurs:
        raise SystemExit(f"variable inconnue : {cle}")
    v = valeurs[cle]
    for f in filtres:
        if re.fullmatch(r"p[0-9]+", f):      # pNN : NN % de la valeur, arrondi à l'entier
            v = round(v * int(f[1:]) / 100)
            continue
        if f not in FILTRES:
            raise SystemExit(f"filtre inconnu : {f}")
        v = FILTRES[f](v)
    return texte(v)


def rendre_texte(contenu, valeurs, origine="?"):
    resultat = MOTIF.sub(lambda m: valeur(m.group(1) + m.group(2), valeurs), contenu)
    if "@@" in resultat:
        raise SystemExit(f"{origine} : « @@ » non remplacé")
    return resultat


def rendre(chemin, valeurs=None):
    valeurs = valeurs if valeurs is not None else charger()
    chemin = Path(chemin)
    fichiers = [chemin] if chemin.is_file() else sorted(p for p in chemin.rglob("*") if p.is_file())
    for f in fichiers:
        try:
            contenu = f.read_text()
        except UnicodeDecodeError:
            continue        # fichier binaire
        if "@@" in contenu:
            f.write_text(rendre_texte(contenu, valeurs, f))


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "valeur":
        print(valeur(sys.argv[2]))
    elif len(sys.argv) >= 3 and sys.argv[1] == "rendre":
        v = charger()
        for c in sys.argv[2:]:
            rendre(c, v)
    else:
        raise SystemExit(__doc__)
