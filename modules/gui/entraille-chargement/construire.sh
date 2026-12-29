#!/usr/bin/env bash
# Construit dans DOSSIER le paquet de l'écran de chargement, aux valeurs du thème.
# Usage : construire.sh DOSSIER
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VARIABLES="$ICI/../entraille-variables"
DOSSIER="${1:?dossier}"
NOUVEAU="$DOSSIER.nouveau"

rm -rf "$NOUVEAU"
mkdir -p "$(dirname "$DOSSIER")"
cp -r "$ICI/org.entraille.chargement" "$NOUVEAU"
cp "$VARIABLES/qml/fond-ecran.sh" "$NOUVEAU/contents/splash/"
python3 "$VARIABLES/theme.py" rendre "$NOUVEAU"
rm -rf "$DOSSIER"
mv "$NOUVEAU" "$DOSSIER"
