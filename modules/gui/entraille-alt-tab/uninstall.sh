#!/usr/bin/env bash
# Remet le sélecteur de fenêtres d'origine et retire celui d'Entraille.
set -euo pipefail

ID="entraille_alt_tab"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-alt-tab"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"

if [[ -s "$ETAT/origine" ]]; then
    kwriteconfig6 --file kwinrc --group TabBox --key LayoutName "$(cat "$ETAT/origine")"
else
    kwriteconfig6 --file kwinrc --group TabBox --key LayoutName --delete
fi
[[ -z "$QDBUS" ]] || "$QDBUS" org.kde.KWin /KWin reconfigure
kpackagetool6 --type KWin/WindowSwitcher --remove "$ID" || true
rm -rf "$ETAT"
echo "Alt+Tab d'origine remis."
