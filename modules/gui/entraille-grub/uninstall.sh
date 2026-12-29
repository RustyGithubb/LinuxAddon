#!/usr/bin/env bash
# Rend le menu de démarrage GRUB d'origine (sudo).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
sudo ${SUDO_ASKPASS:+-A} bash "$ICI/poser.sh" retirer
echo "Menu GRUB d'origine rendu."
