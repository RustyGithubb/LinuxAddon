#!/usr/bin/env bash
# Installe l'écran de verrouillage Entraille (sans sudo) : copie du bureau Plasma dans
# ~/.local/share (prioritaire sur /usr/share), seul lockscreen/LockScreenUi.qml change ; service de
# connexion qui refait la copie après une mise à jour de KDE.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/shells/org.kde.plasma.desktop"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-verrouillage"
UNITE="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/entraille-verrouillage.service"

# Une copie du bureau Plasma qui n'est pas la nôtre : sauvegardée une seule fois.
if [[ -d "$DEST" && ! -f "$DEST/.entraille-verrouillage" && ! -d "$ETAT/bureau-origine" ]]; then
    mkdir -p "$ETAT"
    mv "$DEST" "$ETAT/bureau-origine"
fi

bash "$ICI/construire.sh" "$DEST"

mkdir -p "$(dirname "$UNITE")"
cat > "$UNITE" <<UNIT
[Unit]
Description=Écran de verrouillage Entraille : copie du bureau Plasma à jour
Before=plasma-plasmashell.service

[Service]
Type=oneshot
ExecStart=/bin/bash "$ICI/synchro.sh"

[Install]
WantedBy=plasma-workspace.target
UNIT
systemctl --user daemon-reload
systemctl --user enable entraille-verrouillage.service >/dev/null 2>&1

# Effet KWin « entraille_deverrouillage » : au déverrouillage, l'écran de verrouillage se fond dans le bureau.
EFFET=entraille_deverrouillage
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
if kpackagetool6 --type KWin/Effect --show "$EFFET" >/dev/null 2>&1; then
    kpackagetool6 --type KWin/Effect --upgrade "$ICI/effet/$EFFET" >/dev/null
else
    kpackagetool6 --type KWin/Effect --install "$ICI/effet/$EFFET" >/dev/null
fi
mkdir -p "$ETAT"
[[ -f "$ETAT/kwinrc" ]] || kreadconfig6 --file kwinrc --group Plugins --key "${EFFET}Enabled" --default "-" > "$ETAT/kwinrc"
kwriteconfig6 --file kwinrc --group Plugins --key "${EFFET}Enabled" true
if [[ -n "$QDBUS" ]]; then
    "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect "$EFFET" >/dev/null 2>&1 || true
    "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect "$EFFET" >/dev/null 2>&1 || true
fi

echo "Écran de verrouillage Entraille installé (pris en compte au prochain verrouillage)."
