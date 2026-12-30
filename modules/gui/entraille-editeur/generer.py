#!/usr/bin/env python3
"""Génère le thème de coloration « Entraille » (KSyntaxHighlighting : KWrite, Kate).

Couleurs : variables du thème et palette du terminal (module entraille-konsole).
Usage : generer.py <fichier de sortie>
"""
import importlib.util
import json
import sys
from pathlib import Path

GUI = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(GUI / "entraille-variables"))
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("palette_konsole", GUI / "entraille-konsole" / "generer.py")
konsole = importlib.util.module_from_spec(spec)
sortie, sys.argv = sys.argv[1], sys.argv[:1]
spec.loader.exec_module(konsole)

V, melange = konsole.V, konsole.melange
FOND, TEXTE, DISCRET = V["fond_vue"], V["texte"], V["texte_discret"]
_, ROUGE, VERT, ORANGE, BLEU, VIOLET, CYAN, CLAIR = konsole.NORMALES


def style(couleur, **options):
    return {"text-color": couleur, "selected-text-color": "#ffffff", **options}


STYLES = {
    **dict.fromkeys(["Normal", "Operator", "Extension"], style(TEXTE)),
    **dict.fromkeys(["Variable", "Attribute"], style(CYAN)),
    **dict.fromkeys(["Keyword", "ControlFlow"], style(VIOLET, bold=True)),
    **dict.fromkeys(["Function", "BuiltIn"], style(BLEU)),
    **dict.fromkeys(["String", "VerbatimString", "Char"], style(VERT)),
    **dict.fromkeys(["SpecialChar", "SpecialString", "DecVal", "BaseN", "Float", "Constant"], style(ORANGE)),
    **dict.fromkeys(["DataType", "Import"], style(CYAN)),
    "Preprocessor": style(ORANGE),
    **dict.fromkeys(["Comment", "Documentation"], style(DISCRET, italic=True)),
    **dict.fromkeys(["Annotation", "CommentVar", "Information", "RegionMarker", "Others"], style(CLAIR)),
    "Warning": style(ORANGE),
    "Alert": style(ROUGE, bold=True),
    "Error": style(ROUGE, underline=True),
}

EDITEUR = {
    "BackgroundColor": FOND,
    "BracketMatching": V["selection"],
    "CodeFolding": V["fond_fenetre"],
    "CurrentLine": V["fond_fenetre"],
    "CurrentLineNumber": TEXTE,
    "IconBorder": FOND,
    "IndentationLine": V["bouton_inactif"],
    "LineNumbers": V["texte_desactive_qt"],
    "MarkBookmark": BLEU,
    "MarkBreakpointActive": ROUGE,
    "MarkBreakpointDisabled": VIOLET,
    "MarkBreakpointReached": ORANGE,
    "MarkError": ROUGE,
    "MarkExecution": DISCRET,
    "MarkWarning": ORANGE,
    "ModifiedLines": ORANGE,
    "ReplaceHighlight": melange(VERT, FOND, 0.6),
    "SavedLines": VERT,
    "SearchHighlight": melange(ORANGE, FOND, 0.6),
    "Separator": V["fond_bouton_qt"],
    "SpellChecking": ROUGE,
    "TabMarker": V["bouton_inactif"],
    "TemplateBackground": V["fond_fenetre"],
    "TemplateFocusedPlaceholder": V["bouton_inactif"],
    "TemplatePlaceholder": V["fond_bouton_qt"],
    "TemplateReadOnlyPlaceholder": V["fond_fenetre"],
    "TextSelection": V["selection"],
    "WordWrapMarker": V["fond_bouton_qt"],
}

Path(sortie).write_text(json.dumps(
    {"metadata": {"name": "Entraille", "revision": 1, "copyright": ["LinuxAddon"], "license": "SPDX-License-Identifier: MIT"},
     "text-styles": STYLES, "editor-colors": EDITEUR}, indent=2, ensure_ascii=False) + "\n")
