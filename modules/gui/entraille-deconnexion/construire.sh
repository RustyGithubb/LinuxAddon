#!/usr/bin/env bash
# Construit dans DOSSIER le thème global Entraille (écran de déconnexion), aux valeurs du thème.
# Usage : construire.sh DOSSIER
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VARIABLES="$ICI/../entraille-variables"
DOSSIER="${1:?dossier}"
NOUVEAU="$DOSSIER.nouveau"

rm -rf "$NOUVEAU"
mkdir -p "$(dirname "$DOSSIER")"
cp -r "$ICI/org.entraille.deconnexion" "$NOUVEAU"
cp "$VARIABLES"/qml/{Matiere.qml,fond-ecran.sh,Ressort.qml,Texte.qml,ombre.frag.qsb} "$NOUVEAU/contents/logout/"
python3 "$VARIABLES/theme.py" rendre "$NOUVEAU"
rm -rf "$DOSSIER"
mv "$NOUVEAU" "$DOSSIER"
