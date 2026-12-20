#!/usr/bin/env bash
# Installe et applique le thème Plasma Entraille (panneaux, popups, infobulles).
set -euo pipefail

NOM="Entraille"
ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/desktoptheme/$NOM"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-plasma"

lire() { kreadconfig6 --file plasmarc --group Theme --key name 2>/dev/null || true; }

# 1. Sauvegarde du thème actuel (une seule fois).
if [[ ! -f "$ETAT/sauvegarde" ]]; then
    mkdir -p "$ETAT"
    echo "name=$(lire)" > "$ETAT/sauvegarde"
    echo "Thème actuel sauvegardé dans $ETAT/sauvegarde"
fi

# 2. Copie (remplace une version précédente) et vidage du cache Plasma.
rm -rf "$DEST"
mkdir -p "$(dirname "$DEST")"
cp -r "$ICI/$NOM" "$DEST"
python3 "$ICI/generer.py" "$DEST" >/dev/null   # SVG aux valeurs du thème (module entraille-variables)
python3 "$ICI/../entraille-variables/theme.py" rendre "$DEST/plasmarc"   # flou des popups
rm -f "${XDG_CACHE_HOME:-$HOME/.cache}"/plasma_theme_"$NOM"*.kcache \
      "${XDG_CACHE_HOME:-$HOME/.cache}"/plasma-svgelements-"$NOM"*

# 3. Application. Si déjà actif, on passe par le thème par défaut pour forcer le rechargement.
if [[ "$(lire)" == "$NOM" ]]; then
    plasma-apply-desktoptheme default >/dev/null
fi
plasma-apply-desktoptheme "$NOM"
