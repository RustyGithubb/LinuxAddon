#!/usr/bin/env bash
# Installe le thème Kvantum Entraille et l'applique comme style des applications Qt/KDE.
set -euo pipefail

NOM="Entraille"
ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VARS="$ICI/../entraille-variables/theme.py"   # variables du thème (module entraille-variables)
KV="${XDG_CONFIG_HOME:-$HOME/.config}/Kvantum"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-kvantum"

lire_kv()    { kreadconfig6 --file "$KV/kvantum.kvconfig" --group General --key theme 2>/dev/null || true; }
lire_style() { kreadconfig6 --file kdeglobals --group KDE --key widgetStyle 2>/dev/null || true; }

if ! ls /usr/lib64/qt6/plugins/styles/libkvantum.so >/dev/null 2>&1; then
    echo "Kvantum (Qt6) introuvable : sudo dnf install kvantum" >&2
    exit 1
fi

# 1. Sauvegarde (une seule fois).
if [[ ! -f "$ETAT/sauvegarde" ]]; then
    mkdir -p "$ETAT"
    { echo "theme=$(lire_kv)"; echo "widgetStyle=$(lire_style)"; } > "$ETAT/sauvegarde"
    echo "Réglages actuels sauvegardés dans $ETAT/sauvegarde"
fi

# 2. Copie (remplace une version précédente).
rm -rf "${KV:?}/$NOM"
mkdir -p "$KV"
cp -r "$ICI/$NOM" "$KV/$NOM"
python3 "$ICI/generer.py" "$KV/$NOM/$NOM.svg" >/dev/null   # SVG aux valeurs du thème
python3 "$VARS" rendre "$KV/$NOM"

# 3. Application.
kwriteconfig6 --file "$KV/kvantum.kvconfig" --group General --key theme "$NOM"
kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle kvantum
echo "Style Entraille appliqué. Relance les applications ouvertes pour le voir."
