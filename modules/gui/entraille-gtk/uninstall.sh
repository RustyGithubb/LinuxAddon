#!/usr/bin/env bash
# Retire Entraille des applis GTK et remet le thème GTK et les réglages Flatpak d'origine.
set -euo pipefail

ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-gtk"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
OVERRIDES="${XDG_DATA_HOME:-$HOME/.local/share}/flatpak/overrides/global"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }
UNITES="$HOME/.config/systemd/user"
IMPORT="@import 'entraille.css';"

# 0. Service qui remet l'import : retiré d'abord.
if [[ -f "$UNITES/entraille-gtk.path" ]]; then
    systemctl --user disable --quiet --now entraille-gtk.path entraille-gtk.service || true
    rm -f "$UNITES/entraille-gtk.path" "$UNITES/entraille-gtk.service"
    systemctl --user daemon-reload
fi
rm -rf "$HOME/.local/share/linuxaddon/entraille-gtk"

# 1. Feuilles Entraille et leur import.
for v in 3 4; do
    dossier="$CONF/gtk-$v.0"
    rm -f "$dossier/entraille.css"
    if [[ -f "$dossier/gtk.css" ]]; then
        grep -vxF "$IMPORT" "$dossier/gtk.css" > "$dossier/gtk.css.tmp" || true
        mv "$dossier/gtk.css.tmp" "$dossier/gtk.css"
        # Créé par l'installation et resté vide : supprimé.
        if [[ -f "$ETAT/gtk$v.css.absent" && ! -s "$dossier/gtk.css" ]]; then
            rm -f "$dossier/gtk.css"
        fi
    fi
done

# 2. Thème GTK d'origine.
if [[ -s "$ETAT/theme-gtk" ]]; then
    "$QDBUS" org.kde.kded6 /modules/gtkconfig org.kde.GtkConfig.setGtkTheme "$(cat "$ETAT/theme-gtk")"
else
    echo "Aucune sauvegarde du thème GTK : thème laissé tel quel."
fi

# 3. Réglages Flatpak d'origine.
if [[ -f "$ETAT/flatpak-global" ]]; then
    mkdir -p "$(dirname "$OVERRIDES")"
    cp "$ETAT/flatpak-global" "$OVERRIDES"
elif [[ -f "$ETAT/flatpak-global.absent" ]]; then
    rm -f "$OVERRIDES"
fi

rm -rf "$ETAT"
echo "Entraille GTK désinstallé. Relance les applis GTK ouvertes."
