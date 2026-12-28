#!/usr/bin/env bash
# Retire le greffon QML org.entraille.verre. Nécessite sudo.
# Les modules qui l'utilisent retombent sur une teinte translucide sans flou.
set -euo pipefail

CONSTRUCTION="${XDG_CACHE_HOME:-$HOME/.cache}/linuxaddon/entraille-verre"
DOSSIER="/usr/lib64/qt6/qml/org/entraille/verre"

ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-verre"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"

# Intensité du flou de KWin d'origine.
if [[ -f "$ETAT/flou-kwin" ]]; then
    origine="$(cat "$ETAT/flou-kwin")"
    if [[ "$origine" == absente ]]; then
        kwriteconfig6 --file kwinrc --group Effect-blur --key BlurStrength --delete
    else
        kwriteconfig6 --file kwinrc --group Effect-blur --key BlurStrength "$origine"
    fi
    [[ -n "$QDBUS" ]] && "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect blur || true
fi
# Effet Flou de KWin : état d'origine (coupé seulement s'il l'était avant l'installation).
if [[ -f "$ETAT/effet-flou" ]]; then
    origine="$(cat "$ETAT/effet-flou")"
    if [[ "$origine" == absente ]]; then
        kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled --delete
    else
        kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled "$origine"
    fi
    if [[ "$origine" == false && -n "$QDBUS" ]]; then
        "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect blur || true
    fi
fi
rm -rf "$ETAT"

if [[ -d "$DOSSIER" ]]; then
    sudo ${SUDO_ASKPASS:+-A} rm -rf "$DOSSIER"
    sudo ${SUDO_ASKPASS:+-A} rmdir --ignore-fail-on-non-empty /usr/lib64/qt6/qml/org/entraille
fi
rm -rf "$CONSTRUCTION"
echo "Greffon Entraille verre désinstallé (effet au prochain démarrage de Plasma)."
