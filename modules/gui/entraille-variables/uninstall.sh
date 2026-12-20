#!/usr/bin/env bash
# Retire les réglages du thème Entraille (~/.config/entraille/theme.json). Les modules déjà installés gardent
# les valeurs avec lesquelles ils ont été installés ; une réinstallation reprend les valeurs de référence.
set -euo pipefail

DEST="${XDG_CONFIG_HOME:-$HOME/.config}/entraille/theme.json"
rm -f "$DEST"
rmdir "$(dirname "$DEST")" 2>/dev/null || true
echo "Réglages du thème retirés."
