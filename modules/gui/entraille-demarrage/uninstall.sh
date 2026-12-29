#!/usr/bin/env bash
# Rend l'écran de démarrage d'origine (sudo).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
sudo ${SUDO_ASKPASS:+-A} bash "$ICI/poser.sh" retirer
echo "Écran de démarrage d'origine rendu."
