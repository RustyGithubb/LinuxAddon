#!/usr/bin/env bash
# Met l'écran de connexion Plasma aux couleurs Entraille. Nécessite sudo (fichiers de l'écran de connexion).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PRET="${XDG_CACHE_HOME:-$HOME/.cache}/linuxaddon/entraille-connexion"

mkdir -p "$PRET"
bash "$ICI/construire.sh" "$PRET"
sudo ${SUDO_ASKPASS:+-A} bash "$ICI/poser.sh" installer "$PRET"
rm -rf "$PRET"
echo "Écran de connexion Entraille installé (visible à la prochaine déconnexion)."
