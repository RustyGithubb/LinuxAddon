#!/usr/bin/env bash
# Applique le curseur macOS noir (theme_curseur de theme.json, MacTahoe-cursors par défaut) à KDE, aux applis GTK / XWayland et aux Flatpak.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
THEME="$(python3 "$ICI/../entraille-variables/theme.py" valeur theme_curseur)"   # theme.json
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-curseur"
DEFAUT="${XDG_DATA_HOME:-$HOME/.local/share}/icons/default"

# Le thème n'est pas fourni par ce module : il doit être présent.
if [[ ! -d "${XDG_DATA_HOME:-$HOME/.local/share}/icons/$THEME" && ! -d "/usr/share/icons/$THEME" && ! -d "$HOME/.icons/$THEME" ]]; then
    echo "Thème de curseur $THEME introuvable (installe MacTahoe : https://github.com/vinceliuice/MacTahoe-icon-theme)." >&2
    exit 1
fi

# 1. Sauvegarde du curseur d'origine (une seule fois).
mkdir -p "$ETAT"
if [[ ! -f "$ETAT/curseur" ]]; then
    kreadconfig6 --file kcminputrc --group Mouse --key cursorTheme > "$ETAT/curseur"
    if [[ -f "$DEFAUT/index.theme" ]]; then
        cp "$DEFAUT/index.theme" "$ETAT/default-index.theme"
    fi
fi

# 2. KDE (le service GTK de KDE recopie le réglage pour les applis GTK et gsettings).
plasma-apply-cursortheme "$THEME"

# 3. Curseur par défaut, pour les applis qui ne lisent pas les réglages KDE (XWayland…).
mkdir -p "$DEFAUT"
printf '[Icon Theme]\nInherits=%s\n' "$THEME" > "$DEFAUT/index.theme"

echo "Curseur $THEME appliqué. Les applis déjà ouvertes le prennent à leur relance."
