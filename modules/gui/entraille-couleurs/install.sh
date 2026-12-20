#!/usr/bin/env bash
# Installe et applique le schéma de couleurs Entraille (sombre).
set -euo pipefail

NOM="Entraille"
ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VARS="$ICI/../entraille-variables/theme.py"   # variables du thème (module entraille-variables)
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/color-schemes"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-couleurs"

lire() { kreadconfig6 --file kdeglobals --group General --key "$1" 2>/dev/null || true; }

# 1. Sauvegarde des réglages actuels (une seule fois, pour ne pas écraser l'état d'origine).
if [[ ! -f "$ETAT/sauvegarde" ]]; then
    mkdir -p "$ETAT"
    {
        echo "ColorScheme=$(lire ColorScheme)"
        echo "AccentColor=$(lire AccentColor)"
        echo "accentColorFromWallpaper=$(lire accentColorFromWallpaper)"
    } > "$ETAT/sauvegarde"
    echo "Réglages actuels sauvegardés dans $ETAT/sauvegarde"
fi

# 2. Copie du schéma.
mkdir -p "$DEST"
install -m 644 "$ICI/$NOM.colors" "$DEST/$NOM.colors"
python3 "$VARS" rendre "$DEST/$NOM.colors"

# 3. Désactive la couleur d'accentuation, sinon elle recolore la sélection grise.
kwriteconfig6 --file kdeglobals --group General --key AccentColor --delete
kwriteconfig6 --file kdeglobals --group General --key accentColorFromWallpaper --delete

# 4. Application. Si Entraille est déjà actif, on passe par BreezeDark pour forcer le rechargement.
if [[ "$(lire ColorScheme)" == "$NOM" ]]; then
    plasma-apply-colorscheme BreezeDark >/dev/null
fi
plasma-apply-colorscheme "$NOM"
