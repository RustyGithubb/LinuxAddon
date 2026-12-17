#!/usr/bin/env bash
# Retire le thème Kvantum Entraille et restaure le style d'avant l'installation.
set -euo pipefail

NOM="Entraille"
KV="${XDG_CONFIG_HOME:-$HOME/.config}/Kvantum"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-kvantum"

ancien_theme=""
ancien_style=""
if [[ -f "$ETAT/sauvegarde" ]]; then
    ancien_theme="$(sed -n 's/^theme=//p' "$ETAT/sauvegarde")"
    ancien_style="$(sed -n 's/^widgetStyle=//p' "$ETAT/sauvegarde")"
else
    echo "Aucune sauvegarde trouvée : retour à Breeze."
fi

if [[ -n "$ancien_theme" && "$ancien_theme" != "$NOM" ]]; then
    kwriteconfig6 --file "$KV/kvantum.kvconfig" --group General --key theme "$ancien_theme"
else
    kwriteconfig6 --file "$KV/kvantum.kvconfig" --group General --key theme --delete
fi

if [[ -n "$ancien_style" ]]; then
    kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle "$ancien_style"
else
    kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle --delete
fi

rm -rf "${KV:?}/$NOM" "$ETAT"
echo "Style Entraille retiré. Relance les applications ouvertes."
