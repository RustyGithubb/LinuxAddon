#!/usr/bin/env bash
# Remet le curseur d'origine.
set -euo pipefail

ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-curseur"
DEFAUT="${XDG_DATA_HOME:-$HOME/.local/share}/icons/default"

ancien="breeze_cursors"
if [[ -s "$ETAT/curseur" ]]; then
    ancien="$(cat "$ETAT/curseur")"
fi
plasma-apply-cursortheme "$ancien"

if [[ -f "$ETAT/default-index.theme" ]]; then
    cp "$ETAT/default-index.theme" "$DEFAUT/index.theme"
else
    rm -f "$DEFAUT/index.theme"
    rmdir "$DEFAUT" 2>/dev/null || true
fi

rm -rf "$ETAT"
echo "Curseur d'origine ($ancien) remis."
