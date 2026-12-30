#!/usr/bin/env bash
# Rend les couleurs d'origine des consoles texte (sudo).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
sudo ${SUDO_ASKPASS:+-A} bash "$ICI/poser.sh" retirer
echo "Couleurs d'origine des consoles texte rendues."
