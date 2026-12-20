#!/usr/bin/env bash
# Rider : remet les réglages d'origine de la barre de titre. À lancer Rider FERMÉ.
set -euo pipefail

ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-rider"
APP="com.jetbrains.Rider"
CONFIG="$HOME/.var/app/$APP/config/JetBrains"

if flatpak ps --columns=application 2>/dev/null | grep -qx "$APP"; then
    echo "Rider est ouvert : ferme-le, puis relance ce script." >&2
    exit 1
fi

if [[ ! -d "$ETAT" ]]; then
    echo "Aucune sauvegarde : rien à restaurer."
    exit 0
fi

for sauve in "$ETAT"/*/; do
    version="$(basename "$sauve")"
    d="$CONFIG/$version/options"
    [[ -d "$d" ]] || continue
    for f in ui.lnf.xml ide.general.xml; do
        if [[ -f "$sauve/$f" ]]; then
            cp "$sauve/$f" "$d/$f"
        elif [[ -f "$sauve/$f.absent" ]]; then
            rm -f "$d/$f"
        fi
    done
    echo "$version : réglages d'origine restaurés."
done

rm -rf "$ETAT"
echo "Relance Rider."
