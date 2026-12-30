#!/usr/bin/env bash
# Habille la Configuration du système et Infos sur le système de KDE avec la DA Entraille (sans sudo).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOSSIER="${XDG_DATA_HOME:-$HOME/.local/share}/linuxaddon/entraille-configuration"
CONSTRUCTION="${XDG_CACHE_HOME:-$HOME/.cache}/linuxaddon/entraille-configuration"
KV="${XDG_CONFIG_HOME:-$HOME/.config}/Kvantum"
LANCEURS=("$HOME/.local/bin/systemsettings" "$HOME/.local/bin/kinfocenter")
NOM="EntrailleConfiguration"

for l in "${LANCEURS[@]}"; do
    if [[ -e "$l" ]] && ! grep -q "entraille-configuration" "$l"; then
        echo "$l existe déjà et ne vient pas de ce module : rien n'est changé." >&2
        exit 1
    fi
done

# 1. Construction à part : en cas d'échec, l'installation précédente reste en place.
mkdir -p "$CONSTRUCTION"
if ! bash "$ICI/construire.sh" "$CONSTRUCTION" > "$CONSTRUCTION/journal" 2>&1; then
    tail -n 15 "$CONSTRUCTION/journal" >&2
    echo "Construction impossible : rien n'est changé." >&2
    exit 1
fi

# 2. Composants. Sans empreinte pendant l'échange, le lanceur ouvre l'appli d'origine.
mkdir -p "$DOSSIER"
rm -rf "$DOSSIER/empreinte" "$DOSSIER/qml.neuf"
cp -a "$CONSTRUCTION/qml" "$DOSSIER/qml.neuf"
rm -rf "$DOSSIER/qml"
mv "$DOSSIER/qml.neuf" "$DOSSIER/qml"

# 3. Style Kvantum, pour ces deux applis seulement.
mkdir -p "$KV"
rm -rf "${KV:?}/$NOM"
cp -r "$CONSTRUCTION/$NOM" "$KV/$NOM"
kwriteconfig6 --file "$KV/kvantum.kvconfig" --group Applications --key "$NOM" "systemsettings,kinfocenter"

# 4. Lanceurs.
for l in "${LANCEURS[@]}"; do install -D -m 755 "$ICI/lanceur.sh" "$l"; done
bash "${LANCEURS[0]}" --empreinte-entraille > "$DOSSIER/empreinte"
echo "Configuration du système et Infos sur le système Entraille installées (fermer puis rouvrir les applis)."
