#!/usr/bin/env bash
# Retire le profil et le greffon Konsole « Entraille », rend le profil par défaut d'origine. Nécessite sudo.
set -euo pipefail

DEST="${XDG_DATA_HOME:-$HOME/.local/share}/konsole"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-konsole"
GREFFON="/usr/lib64/qt6/plugins/konsoleplugins/entraille_konsole.so"

if [[ -f "$GREFFON" ]]; then
    sudo ${SUDO_ASKPASS:+-A} rm -f "$GREFFON"
fi
# Barres sans texte : enregistré par Konsole lui-même en se fermant.
for barre in mainToolBar sessionToolbar; do
    kwriteconfig6 --file konsolerc --group MainWindow --group "Toolbar $barre" --key ToolButtonStyle --delete
done

# Un autre profil choisi depuis : gardé.
if [[ "$(kreadconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile)" == Entraille.profile ]]; then
    ORIGINE="$(cat "$ETAT/profil" 2>/dev/null || true)"
    if [[ -n "$ORIGINE" ]]; then
        kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile "$ORIGINE"
    else
        kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile --delete
    fi
fi
rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/linuxaddon/entraille-konsole"
rm -f "$DEST/Entraille.profile" "$DEST/Entraille.colorscheme" "$ETAT/profil"
echo "Konsole Entraille retiré."
