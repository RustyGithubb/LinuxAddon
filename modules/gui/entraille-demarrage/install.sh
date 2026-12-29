#!/usr/bin/env bash
# Installe l'écran de démarrage Entraille (sudo).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
bash "$ICI/construire.sh" "$TMP"
sudo ${SUDO_ASKPASS:+-A} bash "$ICI/poser.sh" installer "$TMP"
echo "Écran de démarrage Entraille installé (visible au prochain démarrage)."
