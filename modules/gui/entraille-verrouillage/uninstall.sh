#!/usr/bin/env bash
# Retire l'écran de verrouillage Entraille : écran de KDE d'origine au prochain verrouillage.
set -euo pipefail

DEST="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/shells/org.kde.plasma.desktop"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-verrouillage"
UNITE="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/entraille-verrouillage.service"

if [[ -f "$UNITE" ]]; then
    systemctl --user disable entraille-verrouillage.service >/dev/null 2>&1 || true
    rm -f "$UNITE"
    systemctl --user daemon-reload
fi
[[ -f "$DEST/.entraille-verrouillage" ]] && rm -rf "$DEST"
if [[ -d "$ETAT/bureau-origine" && ! -e "$DEST" ]]; then
    mv "$ETAT/bureau-origine" "$DEST"
fi
EFFET=entraille_deverrouillage
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] && { "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect "$EFFET" >/dev/null 2>&1 || true; }
kpackagetool6 --type KWin/Effect --remove "$EFFET" >/dev/null 2>&1 || true
if [[ -f "$ETAT/kwinrc" && "$(cat "$ETAT/kwinrc")" != "-" ]]; then
    kwriteconfig6 --file kwinrc --group Plugins --key "${EFFET}Enabled" "$(cat "$ETAT/kwinrc")"
else
    kwriteconfig6 --file kwinrc --group Plugins --key "${EFFET}Enabled" --delete
fi
rm -rf "$ETAT"
echo "Écran de verrouillage Entraille retiré."
