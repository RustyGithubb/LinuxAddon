#!/usr/bin/env python3
"""Règle la barre de titre de Rider : native (KDE) ou maison (JetBrains).

Usage : reglages.py <dossier options> native|maison
- ui.lnf.xml      : UISettings.mergeMainMenuWithWindowTitle
- ide.general.xml : registre ide.linux.hide.native.title
"""
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

dossier, mode = Path(sys.argv[1]), sys.argv[2]
valeur = "false" if mode == "native" else "true"


def composant(racine, nom):
    c = racine.find(f"component[@name='{nom}']")
    if c is None:
        c = ET.SubElement(racine, "component", name=nom)
    return c


def ouvrir(fichier):
    if fichier.exists():
        return ET.parse(fichier)
    return ET.ElementTree(ET.Element("application"))


# Menu principal fusionné avec la barre de titre.
f = dossier / "ui.lnf.xml"
arbre = ouvrir(f)
ui = composant(arbre.getroot(), "UISettings")
opt = ui.find("option[@name='mergeMainMenuWithWindowTitle']")
if opt is None:
    opt = ET.SubElement(ui, "option", name="mergeMainMenuWithWindowTitle")
opt.set("value", valeur)
ET.indent(arbre, "  ")
arbre.write(f, encoding="unicode")

# Entrée de registre qui masque la barre de titre native sous Linux.
f = dossier / "ide.general.xml"
arbre = ouvrir(f)
reg = composant(arbre.getroot(), "Registry")
ent = reg.find("entry[@key='ide.linux.hide.native.title']")
if ent is None:
    ent = ET.SubElement(reg, "entry", key="ide.linux.hide.native.title")
ent.set("value", valeur)
ent.set("source", "USER")
ET.indent(arbre, "  ")
arbre.write(f, encoding="unicode")
