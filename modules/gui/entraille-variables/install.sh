#!/usr/bin/env bash
# Installe les réglages du thème Entraille : ~/.config/entraille/theme.json (copie de theme.json).
# Un fichier déjà présent (réglages de l'utilisateur) est gardé ; les clés absentes y reprennent la valeur de référence.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${XDG_CONFIG_HOME:-$HOME/.config}/entraille/theme.json"

python3 -c 'import json' 2>/dev/null || { echo "python3 introuvable." >&2; exit 1; }
if [[ -f "$DEST" ]]; then
    echo "Réglages existants gardés : $DEST"
else
    mkdir -p "$(dirname "$DEST")"
    cp "$ICI/theme.json" "$DEST"
    echo "Réglages du thème installés : $DEST"
fi
python3 "$ICI/theme.py" valeur fond_fenetre >/dev/null    # vérifie que le fichier se lit
