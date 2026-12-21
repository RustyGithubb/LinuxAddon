#!/usr/bin/env bash
# Compile et installe la décoration native Entraille, puis la sélectionne dans KWin.
# Nécessite sudo (copie du greffon dans /usr/lib64/qt6/plugins).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-decoration"
CONSTRUCTION="${XDG_CACHE_HOME:-$HOME/.cache}/linuxaddon/entraille-decoration"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }
GROUPE="org.kde.kdecoration2"

# 1. Compilation (dossier de construction hors du dépôt).
cmake -S "$ICI/src" -B "$CONSTRUCTION" -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
# Variables du thème (module entraille-variables) → theme.h dans le dossier de construction.
cp "$ICI/src/theme.h.in" "$CONSTRUCTION/theme.h"
python3 "$ICI/../entraille-variables/theme.py" rendre "$CONSTRUCTION/theme.h"
cmake --build "$CONSTRUCTION" -j"$(nproc)"

# 2. Installation du greffon.
# Lancé par Visceral Settings : SUDO_ASKPASS posé, mot de passe demandé par la fenêtre de KDE
# (seulement si sudo ne l'a pas en mémoire). Dans un terminal : demandé dans le terminal.
sudo ${SUDO_ASKPASS:+-A} cmake --install "$CONSTRUCTION"

# 3. Décoration d'origine sauvegardée une seule fois, puis Entraille sélectionnée.
if [[ ! -f "$ETAT/kwin" ]]; then
    mkdir -p "$ETAT"
    {
        kreadconfig6 --file kwinrc --group "$GROUPE" --key library
        kreadconfig6 --file kwinrc --group "$GROUPE" --key theme
    } > "$ETAT/kwin"
fi
kwriteconfig6 --file kwinrc --group "$GROUPE" --key library "org.entraille.decoration"
kwriteconfig6 --file kwinrc --group "$GROUPE" --key theme "Entraille"
"$QDBUS" org.kde.KWin /KWin reconfigure

echo "Décoration Entraille native installée."
