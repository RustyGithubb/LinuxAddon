#!/usr/bin/env python3
"""Génère le profil et la palette Konsole « Entraille » (Entraille.profile, Entraille.colorscheme).

Couleurs : variables du thème (module entraille-variables).
Usage : generer.py [dossier de sortie] (par défaut ./Entraille).
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "entraille-variables"))
import theme  # noqa: E402  (variables du thème : module entraille-variables)

V = theme.charger()
SORTIE = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent / "Entraille"

# --- Réglages ---------------------------------------------------------------
VIF = 0.25           # couleurs vives : part de blanc ajoutée
DISCRET = 0.35       # couleurs atténuées : part du fond ajoutée
# ---------------------------------------------------------------------------


def melange(a, b, part):
    """Couleur « a » avec une part de « b »."""
    return "#" + "".join(f"{round(x * (1 - part) + y * part):02x}"
                         for x, y in zip(theme.composantes(a), theme.composantes(b)))


FOND, TEXTE, BLANC = V["fond_vue"], V["texte"], "#ffffff"
# Ordre ANSI : noir, rouge, vert, jaune, bleu, magenta, cyan, blanc. Bleu et violet éclaircis pour rester lisibles sur
# le fond sombre ; pas de cyan dans le thème : mélange du bleu et du vert.
# Blanc : gris clair du thème, pas l'accent (réglable, il peut être coloré).
BLEU = melange(V["bleu_ilot"], BLANC, 0.2)
NORMALES = [V["bouton_inactif"], V["rouge"], V["vert"], V["orange"], BLEU, melange(V["violet_ilot"], BLANC, 0.3),
            melange(melange(V["bleu_ilot"], V["vert"], 0.5), BLANC, 0.2), V["texte_inactif_qt"]]


def palette():
    couleurs = {"Background": (FOND, FOND, FOND),
                "Foreground": (TEXTE, BLANC, melange(TEXTE, FOND, DISCRET))}
    for i, c in enumerate(NORMALES):
        vive = V["texte_discret"] if i == 0 else melange(c, BLANC, VIF)
        couleurs[f"Color{i}"] = (c, vive, melange(c, FOND, DISCRET))
    lignes = ["[General]", "Description=Entraille", "Opacity=1", "Blur=false",   # toujours opaque
              "ColorRandomization=false", "Wallpaper=", ""]
    for nom, variantes in couleurs.items():
        for suffixe, c in zip(("", "Intense", "Faint"), variantes):
            lignes += [f"[{nom}{suffixe}]", f"Color={theme.rgb(c)}", ""]
    return "\n".join(lignes)


def main():
    SORTIE.mkdir(parents=True, exist_ok=True)
    (SORTIE / "Entraille.colorscheme").write_text(palette())
    # Police : celle que KDE donne déjà aux terminaux (chasse fixe du système).
    (SORTIE / "Entraille.profile").write_text(
        "[Appearance]\nColorScheme=Entraille\n\n[General]\nName=Entraille\nParent=FALLBACK/\n")
    print(f"Profil Konsole généré dans {SORTIE}")


if __name__ == "__main__":
    main()
