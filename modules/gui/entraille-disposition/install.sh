#!/usr/bin/env bash
# Applique la disposition Entraille : barre de menu en haut, dock centré en bas.
# ATTENTION : remplace tous les panneaux actuels (sauvegardés et restaurables par uninstall.sh).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-disposition"
FICHIERS=(plasma-org.kde.plasma.desktop-appletsrc plasmashellrc)

# 1. Sauvegarde de la disposition actuelle (une seule fois).
if [[ ! -d "$ETAT" ]]; then
    mkdir -p "$ETAT"
    for f in "${FICHIERS[@]}"; do
        if [[ -f "$CONF/$f" ]]; then cp "$CONF/$f" "$ETAT/$f"; fi
    done
    echo "Disposition actuelle sauvegardée dans $ETAT"
fi

# 2. Application via plasmashell.
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }
"$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat "$ICI/disposition.js")"
echo "Disposition Entraille appliquée."
