#!/usr/bin/env bash
# Habille le Moniteur du système avec la DA Entraille (sans sudo).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOSSIER="${XDG_DATA_HOME:-$HOME/.local/share}/linuxaddon/entraille-moniteur"
CONSTRUCTION="${XDG_CACHE_HOME:-$HOME/.cache}/linuxaddon/entraille-moniteur"
KV="${XDG_CONFIG_HOME:-$HOME/.config}/Kvantum"
LANCEUR="$HOME/.local/bin/plasma-systemmonitor"
NOM="EntrailleMoniteur"

if [[ -e "$LANCEUR" ]] && ! grep -q "entraille-moniteur" "$LANCEUR"; then
    echo "$LANCEUR existe déjà et ne vient pas de ce module : rien n'est changé." >&2
    exit 1
fi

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

# 3. Style Kvantum, pour le Moniteur seulement : celui d'entraille-configuration, sous un nom à part.
mkdir -p "$KV"
rm -rf "${KV:?}/$NOM"
mkdir "$KV/$NOM"
for ext in svg kvconfig; do
    cp "$CONSTRUCTION/EntrailleConfiguration/EntrailleConfiguration.$ext" "$KV/$NOM/$NOM.$ext"
done
kwriteconfig6 --file "$KV/kvantum.kvconfig" --group Applications --key "$NOM" "plasma-systemmonitor"

# 4. Lanceur.
install -D -m 755 "$ICI/lanceur.sh" "$LANCEUR"
bash "$LANCEUR" --empreinte-entraille > "$DOSSIER/empreinte"
echo "Moniteur du système Entraille installé (fermer puis rouvrir l'appli)."
