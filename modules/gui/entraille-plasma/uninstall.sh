#!/usr/bin/env bash
# Retire le thème Plasma Entraille et restaure le thème d'avant l'installation.
set -euo pipefail

NOM="Entraille"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/desktoptheme/$NOM"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-plasma"

ancien="default"
if [[ -f "$ETAT/sauvegarde" ]]; then
    valeur="$(sed -n 's/^name=//p' "$ETAT/sauvegarde")"
    if [[ -n "$valeur" && "$valeur" != "$NOM" ]]; then ancien="$valeur"; fi
else
    echo "Aucune sauvegarde trouvée : retour au thème par défaut."
fi

plasma-apply-desktoptheme "$ancien"
rm -rf "$DEST" "$ETAT"
echo "Thème Plasma $NOM retiré, thème restauré : $ancien"
