#!/usr/bin/env bash
# entraille-gtk : remet la ligne qui charge les retouches Entraille quand KDE réécrit gtk.css (ouverture de session, palette).
# Lancé par entraille-gtk.path ; ne change rien si la ligne est là ou si les retouches sont désinstallées.
set -euo pipefail

CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
IMPORT="@import 'entraille.css';"

sleep 1   # KDE écrit plusieurs fichiers à la suite : attendre qu'il ait fini
for v in 3 4; do
    dossier="$CONF/gtk-$v.0"
    if [[ -f "$dossier/entraille.css" ]] && ! grep -qxF "$IMPORT" "$dossier/gtk.css" 2>/dev/null; then
        [[ -s "$dossier/gtk.css" && -n "$(tail -c1 "$dossier/gtk.css")" ]] && echo >> "$dossier/gtk.css"
        echo "$IMPORT" >> "$dossier/gtk.css"
    fi
done
