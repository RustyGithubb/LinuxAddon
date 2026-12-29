#!/usr/bin/env bash
# Installe l'écran de déconnexion Entraille (sans sudo) : thème global « Entraille » dans ~/.local/share, choisi
# par la seule clé LookAndFeelPackage (aucun thème complet réappliqué, disposition des panneaux intacte).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ID=org.entraille.deconnexion
THEMES="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/look-and-feel"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-deconnexion"

# Thème global d'origine : sauvegardé une seule fois.
if [[ ! -f "$ETAT/theme-global" ]]; then
    mkdir -p "$ETAT"
    kreadconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage > "$ETAT/theme-global"
fi
bash "$ICI/construire.sh" "$THEMES/$ID"

# Fond d'écran par défaut (nouvel écran, nouveau bureau) : celui du thème global d'origine.
ORIGINE="$(cat "$ETAT/theme-global")"
for d in "$THEMES/$ORIGINE" "/usr/share/plasma/look-and-feel/$ORIGINE"; do
    if [[ -n "$ORIGINE" && -f "$d/contents/defaults" ]]; then
        FOND="$(kreadconfig6 --file "$d/contents/defaults" --group Wallpaper --key Image)"
        [[ -n "$FOND" ]] && printf '\n[Wallpaper]\nImage=%s\n' "$FOND" >> "$THEMES/$ID/contents/defaults"
        break
    fi
done
kwriteconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage "$ID"

echo "Écran de déconnexion Entraille installé (pris en compte à la prochaine demande de déconnexion)."
