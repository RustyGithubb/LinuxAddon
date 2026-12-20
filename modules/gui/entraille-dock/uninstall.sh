#!/usr/bin/env bash
# Remet le gestionnaire de tâches de Plasma et l'état d'origine du panneau, puis retire Entraille Dock.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ID="org.entraille.dock"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-dock"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }

etat="null"
if [[ -f "$ETAT/panneau.json" ]]; then
    etat="$(cat "$ETAT/panneau.json")"
else
    echo "Aucune sauvegarde du panneau : seul le widget est remplacé."
fi

js="$(cat "$ICI/restaurer.js")"
"$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "${js//__ETAT__/$etat}"

# Réglage KWin d'origine (bords d'écran en plein écran).
if [[ -f "$ETAT/kwin-plein-ecran" ]]; then
    ancien="$(cat "$ETAT/kwin-plein-ecran")"
    if [[ -n "$ancien" ]]; then
        kwriteconfig6 --file kwinrc --group ScreenEdges --key RemainActiveOnFullscreen "$ancien"
    else
        kwriteconfig6 --file kwinrc --group ScreenEdges --key RemainActiveOnFullscreen --delete
    fi
    "$QDBUS" org.kde.KWin /KWin reconfigure
fi

kpackagetool6 --type Plasma/Applet --remove "$ID" || true
rm -rf "$ETAT"
echo "Entraille Dock retiré."
