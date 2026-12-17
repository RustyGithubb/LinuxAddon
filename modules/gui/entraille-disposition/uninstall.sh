#!/usr/bin/env bash
# Restaure la disposition des panneaux d'avant l'installation.
set -euo pipefail

CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-disposition"
FICHIERS=(plasma-org.kde.plasma.desktop-appletsrc plasmashellrc)

if [[ ! -d "$ETAT" ]]; then
    echo "Aucune sauvegarde trouvée : rien à restaurer." >&2
    exit 1
fi

# plasmashell réécrit sa config en quittant : on l'arrête avant de remettre les fichiers.
systemctl --user stop plasma-plasmashell.service
for f in "${FICHIERS[@]}"; do
    if [[ -f "$ETAT/$f" ]]; then cp "$ETAT/$f" "$CONF/$f"; fi
done
systemctl --user start plasma-plasmashell.service

rm -rf "$ETAT"
echo "Disposition d'origine restaurée."
