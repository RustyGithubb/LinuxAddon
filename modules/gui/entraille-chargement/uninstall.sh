#!/usr/bin/env bash
# Retire l'écran de chargement Entraille et rend le réglage d'origine.
set -euo pipefail

ID=org.entraille.chargement
RC="${XDG_CONFIG_HOME:-$HOME/.config}/ksplashrc"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-chargement"

# Un autre écran choisi depuis : gardé.
if [[ -f "$ETAT/ksplashrc" && "$(kreadconfig6 --file ksplashrc --group KSplash --key Theme)" == "$ID" ]]; then
    cat "$ETAT/ksplashrc" > "$RC"
fi
rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}/plasma/look-and-feel/$ID" "$ETAT"
echo "Écran de chargement Entraille retiré."
