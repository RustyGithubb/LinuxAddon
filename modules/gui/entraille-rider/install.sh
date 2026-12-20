#!/usr/bin/env bash
# Rider (Flatpak) : barre de titre native → décoration Entraille de KDE (ronds orange / vert / rouge).
# À lancer Rider FERMÉ (il réécrit ses réglages en quittant).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-rider"
APP="com.jetbrains.Rider"
CONFIG="$HOME/.var/app/$APP/config/JetBrains"

if flatpak ps --columns=application 2>/dev/null | grep -qx "$APP"; then
    echo "Rider est ouvert : ferme-le, puis relance ce script." >&2
    exit 1
fi

trouve=0
for d in "$CONFIG"/Rider*/options; do
    [[ -d "$d" ]] || continue
    version="$(basename "$(dirname "$d")")"
    if [[ "$version" == *-backup ]]; then
        continue
    fi
    trouve=1
    # Sauvegarde des deux fichiers d'origine (une seule fois par version).
    sauve="$ETAT/$version"
    if [[ ! -d "$sauve" ]]; then
        mkdir -p "$sauve"
        for f in ui.lnf.xml ide.general.xml; do
            if [[ -f "$d/$f" ]]; then
                cp "$d/$f" "$sauve/$f"
            else
                touch "$sauve/$f.absent"
            fi
        done
    fi
    python3 "$ICI/reglages.py" "$d" native
    echo "$version : barre de titre native activée."
done

if [[ "$trouve" -eq 0 ]]; then
    echo "Aucune configuration Rider trouvée dans $CONFIG (lance Rider une fois)." >&2
    exit 1
fi
echo "Relance Rider."
