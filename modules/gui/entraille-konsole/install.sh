#!/usr/bin/env bash
# Installe Konsole « Entraille » : profil et palette par défaut, et greffon qui fusionne la barre d'outils et les boutons
# de fenêtre. Nécessite sudo (copie du greffon dans /usr/lib64/qt6/plugins).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/konsole"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-konsole"
CONSTRUCTION="${XDG_CACHE_HOME:-$HOME/.cache}/linuxaddon/entraille-konsole"
GREFFON="/usr/lib64/qt6/plugins/konsoleplugins/entraille_konsole.so"

# 1. Greffon : compilé avant tout changement, recopié (sudo) seulement s'il diffère de celui installé. Lancé par Visceral
#    Settings : SUDO_ASKPASS posé, mot de passe demandé par la fenêtre de KDE.
compile="$(bash "$ICI/construire.sh" "$CONSTRUCTION")"
if cmp -s "$compile" "$GREFFON"; then
    echo "Greffon déjà à jour."
else
    sudo ${SUDO_ASKPASS:+-A} install -D -m 755 "$compile" "$GREFFON"
fi

# 2. Profil et palette.
# Profil par défaut d'origine : sauvegardé une seule fois (vide : profil intégré de Konsole).
if [[ ! -f "$ETAT/profil" ]]; then
    mkdir -p "$ETAT"
    kreadconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile > "$ETAT/profil"
fi
python3 "$ICI/generer.py" "$DEST" >/dev/null
kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile Entraille.profile

echo "Konsole Entraille installé (visible au prochain lancement de Konsole)."
