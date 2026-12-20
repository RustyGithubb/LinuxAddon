#!/usr/bin/env bash
# Retire Visceral Settings (programme, icône, lanceur). Les réglages de l'app
# (~/.config/visceral-settings/) et du thème (~/.config/entraille/) sont gardés.
set -euo pipefail

rm -f "$HOME/.local/bin/visceral-settings" \
      "${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/256x256/apps/visceral-settings.png" \
      "${XDG_DATA_HOME:-$HOME/.local/share}/applications/visceral-settings.desktop"
update-desktop-database "${XDG_DATA_HOME:-$HOME/.local/share}/applications" >/dev/null 2>&1 || true
echo "Visceral Settings retiré."
