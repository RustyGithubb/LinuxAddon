#!/usr/bin/env bash
# Applique Entraille aux applis GTK 3, GTK 4 / libadwaita et Flatpak.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VARS="$ICI/../entraille-variables/theme.py"   # variables du thème (module entraille-variables)
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-gtk"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
OVERRIDES="${XDG_DATA_HOME:-$HOME/.local/share}/flatpak/overrides/global"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }
UNITES="$HOME/.config/systemd/user"
IMPORT="@import 'entraille.css';"

mkdir -p "$ETAT"

# 1. Thème GTK : Breeze-Dark (reprend la palette Entraille via colors.css, écrit par KDE).
#    Thème d'origine sauvegardé une seule fois.
if [[ ! -f "$ETAT/theme-gtk" ]]; then
    theme="$("$QDBUS" org.kde.kded6 /modules/gtkconfig org.kde.GtkConfig.gtkTheme)"
    echo "$theme" > "$ETAT/theme-gtk"
fi
"$QDBUS" org.kde.kded6 /modules/gtkconfig org.kde.GtkConfig.setGtkTheme "Breeze-Dark"

# 2. Feuilles Entraille, importées à la fin de gtk.css (après colors.css de KDE).
for v in 3 4; do
    dossier="$CONF/gtk-$v.0"
    mkdir -p "$dossier"
    cp "$ICI/entraille-gtk$v.css" "$dossier/entraille.css"
    python3 "$VARS" rendre "$dossier/entraille.css"
    # gtk.css absent avant l'installation : noté, pour le supprimer à la désinstallation.
    if [[ ! -e "$dossier/gtk.css" && ! -e "$ETAT/gtk$v.css.absent" ]]; then
        touch "$ETAT/gtk$v.css.absent"
    fi
    if ! grep -qxF "$IMPORT" "$dossier/gtk.css" 2>/dev/null; then
        [[ -s "$dossier/gtk.css" && -n "$(tail -c1 "$dossier/gtk.css")" ]] && echo >> "$dossier/gtk.css"
        echo "$IMPORT" >> "$dossier/gtk.css"
    fi
done

# 3. Flatpak : lecture des réglages GTK de l'utilisateur. Fichier d'origine sauvegardé une seule fois.
if command -v flatpak >/dev/null; then
    if [[ ! -e "$ETAT/flatpak-global" && ! -e "$ETAT/flatpak-global.absent" ]]; then
        if [[ -f "$OVERRIDES" ]]; then
            cp "$OVERRIDES" "$ETAT/flatpak-global"
        else
            touch "$ETAT/flatpak-global.absent"
        fi
    fi
    flatpak override --user --filesystem=xdg-config/gtk-3.0:ro --filesystem=xdg-config/gtk-4.0:ro
fi

# 4. Service utilisateur : KDE réécrit gtk.css à l'ouverture de session et enlève l'import.
install -D -m 755 "$ICI/garder-import.sh" "$HOME/.local/share/linuxaddon/entraille-gtk/garder-import.sh"
install -D -m 644 -t "$UNITES" "$ICI/entraille-gtk.service" "$ICI/entraille-gtk.path"
systemctl --user daemon-reload
systemctl --user enable --quiet entraille-gtk.service entraille-gtk.path
systemctl --user restart entraille-gtk.path

echo "Entraille GTK installé. Relance les applis GTK ouvertes pour voir le changement."
