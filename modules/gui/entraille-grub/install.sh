#!/usr/bin/env bash
# Masque le menu de démarrage GRUB (sudo).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
sudo ${SUDO_ASKPASS:+-A} bash "$ICI/poser.sh" installer
echo "Menu GRUB masqué au prochain démarrage (Échap pour l'afficher)."
