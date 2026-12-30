#!/usr/bin/env python3
"""Palette des consoles texte, au format de setvtrgb : trois lignes (rouge, vert, bleu) de 16 valeurs.

Mêmes couleurs que le terminal (module entraille-konsole). Usage : generer.py <fichier de sortie>
"""
import importlib.util
import sys
from pathlib import Path

GUI = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(GUI / "entraille-variables"))
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("palette_konsole", GUI / "entraille-konsole" / "generer.py")
konsole = importlib.util.module_from_spec(spec)
sortie, sys.argv = sys.argv[1], sys.argv[:1]
spec.loader.exec_module(konsole)

# Noir pur (fond) : continuité avec l'écran de démarrage. Ordre ANSI, comme le noyau.
normales = ["#000000", *konsole.NORMALES[1:]]
vives = [konsole.V["texte_discret"], *(konsole.melange(c, konsole.BLANC, konsole.VIF) for c in konsole.NORMALES[1:])]
composantes = [konsole.theme.composantes(c) for c in normales + vives]
Path(sortie).write_text("".join(",".join(str(c[i]) for c in composantes) + "\n" for i in range(3)))
