#!/usr/bin/env bash
# Rend à Discover son aspect d'origine.
set -euo pipefail

DOSSIER="${XDG_DATA_HOME:-$HOME/.local/share}/linuxaddon/entraille-discover"
CONSTRUCTION="${XDG_CACHE_HOME:-$HOME/.cache}/linuxaddon/entraille-discover"
KV="${XDG_CONFIG_HOME:-$HOME/.config}/Kvantum"
LANCEUR="$HOME/.local/bin/plasma-discover"
NOM="EntrailleDiscover"

if [[ -f "$LANCEUR" ]] && grep -q "entraille-discover" "$LANCEUR"; then
    rm -f "$LANCEUR"
fi
if [[ -f "$KV/kvantum.kvconfig" ]]; then
    kwriteconfig6 --file "$KV/kvantum.kvconfig" --group Applications --key "$NOM" --delete
fi
rm -rf "${KV:?}/$NOM" "$DOSSIER" "$CONSTRUCTION"
echo "Aspect d'origine rendu (fermer puis rouvrir l'appli)."
