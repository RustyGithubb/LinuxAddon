#!/usr/bin/env bash
# Rend la coloration d'origine de KWrite.
set -euo pipefail

DEST="${XDG_DATA_HOME:-$HOME/.local/share}/org.kde.syntax-highlighting/themes"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-editeur"

rendre() {   # clé, valeur d'origine (« - » : absente)
    if [[ "$2" == "-" ]]; then
        kwriteconfig6 --file kwriterc --group "KTextEditor Renderer" --key "$1" --delete
    else
        kwriteconfig6 --file kwriterc --group "KTextEditor Renderer" --key "$1" "$2"
    fi
}

if [[ -f "$ETAT/origine" ]]; then
    { read -r theme; read -r auto; } < "$ETAT/origine"
    rendre "Color Theme" "$theme"
    rendre "Auto Color Theme Selection" "$auto"
fi
rm -f "$DEST/Entraille.theme"
rmdir -p --ignore-fail-on-non-empty "$DEST" 2>/dev/null || true
rm -rf "$ETAT"
echo "Coloration d'origine rendue."
