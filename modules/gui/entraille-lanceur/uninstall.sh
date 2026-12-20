#!/usr/bin/env bash
# Remet le menu des applications d'origine et retire le lanceur Entraille.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ID="org.entraille.lanceur"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-lanceur"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }

origine="org.kde.plasma.kickoff"
if [[ -s "$ETAT/origine" ]]; then
    origine="$(cat "$ETAT/origine")"
fi
js="$(cat "$ICI/restaurer.js")"
"$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "${js//__ORIGINE__/$origine}"

kpackagetool6 --type Plasma/Applet --remove "$ID" || true
rm -rf "$ETAT"
echo "Menu d'origine remis. Redémarre Plasma : systemctl --user restart plasma-plasmashell"
