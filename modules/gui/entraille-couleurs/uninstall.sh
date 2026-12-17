#!/usr/bin/env bash
# Retire le schéma Entraille et restaure les réglages d'avant l'installation.
set -euo pipefail

NOM="Entraille"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/color-schemes"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-couleurs"

ancien_schema="BreezeDark"
ancien_accent=""
ancien_fond_ecran=""

if [[ -f "$ETAT/sauvegarde" ]]; then
    while IFS='=' read -r cle valeur; do
        case "$cle" in
            ColorScheme)              if [[ -n "$valeur" ]]; then ancien_schema="$valeur"; fi ;;
            AccentColor)              ancien_accent="$valeur" ;;
            accentColorFromWallpaper) ancien_fond_ecran="$valeur" ;;
        esac
    done < "$ETAT/sauvegarde"
else
    echo "Aucune sauvegarde trouvée : retour à BreezeDark."
fi

if [[ "$ancien_schema" == "$NOM" ]]; then ancien_schema="BreezeDark"; fi

# Restaure le schéma, avec l'ancienne couleur d'accentuation si elle existait ("r,g,b" -> "#rrggbb").
if [[ -n "$ancien_accent" ]]; then
    IFS=',' read -r r g b _ <<< "$ancien_accent"
    plasma-apply-colorscheme --accent-color "$(printf '#%02x%02x%02x' "$r" "$g" "$b")" "$ancien_schema"
else
    plasma-apply-colorscheme "$ancien_schema"
fi

if [[ -n "$ancien_fond_ecran" ]]; then
    kwriteconfig6 --file kdeglobals --group General --key accentColorFromWallpaper "$ancien_fond_ecran"
fi

rm -f "$DEST/$NOM.colors"
rm -rf "$ETAT"
echo "Entraille retiré, schéma restauré : $ancien_schema"
