#!/usr/bin/env bash
# Couleurs Entraille des consoles texte, Ctrl+Alt+F3 à F6 (sudo).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
python3 "$ICI/generer.py" "$TMP"
sudo ${SUDO_ASKPASS:+-A} bash "$ICI/poser.sh" installer "$TMP"
echo "Couleurs des consoles texte installées."
