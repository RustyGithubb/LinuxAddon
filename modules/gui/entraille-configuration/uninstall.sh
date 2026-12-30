#!/usr/bin/env bash
# Rend à la Configuration du système et à Infos sur le système leur aspect d'origine.
set -euo pipefail

DOSSIER="${XDG_DATA_HOME:-$HOME/.local/share}/linuxaddon/entraille-configuration"
CONSTRUCTION="${XDG_CACHE_HOME:-$HOME/.cache}/linuxaddon/entraille-configuration"
KV="${XDG_CONFIG_HOME:-$HOME/.config}/Kvantum"
NOM="EntrailleConfiguration"

for l in "$HOME/.local/bin/systemsettings" "$HOME/.local/bin/kinfocenter"; do
    if [[ -f "$l" ]] && grep -q "entraille-configuration" "$l"; then
        rm -f "$l"
    fi
done
if [[ -f "$KV/kvantum.kvconfig" ]]; then
    kwriteconfig6 --file "$KV/kvantum.kvconfig" --group Applications --key "$NOM" --delete
fi
rm -rf "${KV:?}/$NOM" "$DOSSIER" "$CONSTRUCTION"
echo "Aspect d'origine rendu (fermer puis rouvrir les applis)."
