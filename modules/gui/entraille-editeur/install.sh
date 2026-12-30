#!/usr/bin/env bash
# Coloration Entraille pour l'éditeur de texte de KDE (sans sudo).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/org.kde.syntax-highlighting/themes"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-editeur"

lire() { kreadconfig6 --file kwriterc --group "KTextEditor Renderer" --key "$1" --default "-"; }

if [[ ! -f "$ETAT/origine" ]]; then
    mkdir -p "$ETAT"
    { lire "Color Theme"; lire "Auto Color Theme Selection"; } > "$ETAT/origine"
fi
mkdir -p "$DEST"
python3 "$ICI/generer.py" "$DEST/Entraille.theme"
kwriteconfig6 --file kwriterc --group "KTextEditor Renderer" --key "Color Theme" Entraille
kwriteconfig6 --file kwriterc --group "KTextEditor Renderer" --key "Auto Color Theme Selection" --type bool false
echo "Coloration Entraille installée (fermer puis rouvrir KWrite)."
