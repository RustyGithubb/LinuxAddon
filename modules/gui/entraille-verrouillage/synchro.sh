#!/usr/bin/env bash
# Lancé à chaque connexion, avant le bureau Plasma (service entraille-verrouillage) : reconstruit la
# copie du bureau Plasma si celui du système a changé (mise à jour de KDE).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/shells/org.kde.plasma.desktop"

[[ -f "$DEST/.entraille-verrouillage" ]] || exit 0
if [[ "$(cat "$DEST/.entraille-verrouillage")" != "$(bash "$ICI/construire.sh" --empreinte)" ]]; then
    bash "$ICI/construire.sh" "$DEST"
    echo "Écran de verrouillage Entraille : copie du bureau Plasma mise à jour."
fi
