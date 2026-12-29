#!/usr/bin/env bash
# Retire l'écran de déconnexion Entraille et rend le thème global d'origine.
set -euo pipefail

ID=org.entraille.deconnexion
THEMES="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/look-and-feel"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-deconnexion"

# Un autre thème global choisi depuis : gardé.
if [[ "$(kreadconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage)" == "$ID" ]]; then
    ORIGINE="$(cat "$ETAT/theme-global" 2>/dev/null || true)"
    if [[ -n "$ORIGINE" ]]; then
        kwriteconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage "$ORIGINE"
    else
        kwriteconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage --delete
    fi
fi
rm -rf "${THEMES:?}/$ID" "$ETAT"
echo "Écran de déconnexion Entraille retiré."
