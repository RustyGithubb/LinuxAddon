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

# 2. Installation du greffon, seulement s'il a changé : empreinte du greffon compilé comparée à celle de la
#    dernière installation (un simple changement d'ombre ne demande ni sudo ni rechargement du greffon).
# Lancé par Visceral Settings : SUDO_ASKPASS posé, mot de passe demandé par la fenêtre de KDE
# (seulement si sudo ne l'a pas en mémoire). Dans un terminal : demandé dans le terminal.
GREFFON="/usr/lib64/qt6/plugins/org.kde.kdecoration3/org.entraille.decoration.so"
empreinte="$(find "$CONSTRUCTION" -name org.entraille.decoration.so -exec sha256sum {} + | cut -d' ' -f1)"
if [[ -f "$GREFFON" && -n "$empreinte" && "$(cat "$ETAT/empreinte" 2>/dev/null)" == "$empreinte" ]]; then
    echo "Greffon déjà à jour."
else
    sudo ${SUDO_ASKPASS:+-A} cmake --install "$CONSTRUCTION"
    mkdir -p "$ETAT"
    echo "$empreinte" > "$ETAT/empreinte"
    echo "Greffon installé : KWin le charge à la prochaine ouverture de session (une décoration déjà chargée reste en mémoire)."
fi

# 2 bis. Ombre commune du thème, lue par la décoration pendant que KWin tourne (relue au « reconfigure » ci-dessous).
mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}/entraille"
PYTHONDONTWRITEBYTECODE=1 python3 - "$ICI/../entraille-variables" > "${XDG_CONFIG_HOME:-$HOME/.config}/entraille/decoration.conf" <<'PY'
import sys
sys.path.insert(0, sys.argv[1])
import theme
v = theme.charger()
print("# Ombre des fenêtres (décoration native Entraille), écrite par entraille-decoration/install.sh.")
print("[Ombre]")
print(f"Taille={v['ombre_taille']}")
print(f"Active={v['ombre_opacite']}")
print(f"Inactive={round(v['ombre_opacite'] * v['ombre_inactive'], 4)}")
print(f"Decalage={v['ombre_decalage']}")
PY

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
