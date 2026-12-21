#!/usr/bin/env bash
# Remet la décoration d'origine et retire le greffon Entraille. Nécessite sudo.
set -euo pipefail

ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-decoration"
CONSTRUCTION="${XDG_CACHE_HOME:-$HOME/.cache}/linuxaddon/entraille-decoration"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }
GROUPE="org.kde.kdecoration2"
GREFFON="/usr/lib64/qt6/plugins/org.kde.kdecoration3/org.entraille.decoration.so"

# 1. Décoration d'origine (avant de retirer le greffon, pour que KWin n'en manque jamais).
if [[ -f "$ETAT/kwin" ]]; then
    library="$(sed -n 1p "$ETAT/kwin")"
    theme="$(sed -n 2p "$ETAT/kwin")"
    for cle in library theme; do
        valeur="${!cle}"
        if [[ -n "$valeur" ]]; then
            kwriteconfig6 --file kwinrc --group "$GROUPE" --key "$cle" "$valeur"
        else
            kwriteconfig6 --file kwinrc --group "$GROUPE" --key "$cle" --delete
        fi
    done
else
    echo "Aucune sauvegarde : retour à Breeze."
    kwriteconfig6 --file kwinrc --group "$GROUPE" --key library "org.kde.breeze"
    kwriteconfig6 --file kwinrc --group "$GROUPE" --key theme "Breeze"
fi
"$QDBUS" org.kde.KWin /KWin reconfigure

# 2. Greffon et dossier de construction.
if [[ -f "$GREFFON" ]]; then
    sudo rm -f "$GREFFON"
fi
rm -f "${XDG_CONFIG_HOME:-$HOME/.config}/entraille/decoration.conf"
rm -rf "$CONSTRUCTION" "$ETAT"
echo "Décoration Entraille native désinstallée."
