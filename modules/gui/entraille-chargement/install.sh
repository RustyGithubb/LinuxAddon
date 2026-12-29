#!/usr/bin/env bash
# Installe l'écran de chargement Entraille (sans sudo) et le choisit dans ksplashrc.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ID=org.entraille.chargement
RC="${XDG_CONFIG_HOME:-$HOME/.config}/ksplashrc"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-chargement"

# Réglage d'origine de l'utilisateur : sauvegardé une seule fois (fichier vide s'il n'y en avait pas).
if [[ ! -f "$ETAT/ksplashrc" ]]; then
    mkdir -p "$ETAT"
    cat "$RC" > "$ETAT/ksplashrc" 2>/dev/null || true
fi
bash "$ICI/construire.sh" "${XDG_DATA_HOME:-$HOME/.local/share}/plasma/look-and-feel/$ID"
kwriteconfig6 --file ksplashrc --group KSplash --key Engine KSplashQML
kwriteconfig6 --file ksplashrc --group KSplash --key Theme "$ID"

echo "Écran de chargement Entraille installé (visible à la prochaine ouverture de session)."
