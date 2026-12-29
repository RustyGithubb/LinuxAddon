#!/usr/bin/env bash
# Rend l'écran de connexion d'origine. Nécessite sudo.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
sudo ${SUDO_ASKPASS:+-A} bash "$ICI/poser.sh" retirer
echo "Écran de connexion d'origine remis (visible à la prochaine déconnexion)."
