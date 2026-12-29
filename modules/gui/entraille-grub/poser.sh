#!/usr/bin/env bash
# Partie root de install.sh / uninstall.sh. Usage : poser.sh installer | retirer
# RACINE : préfixe des chemins, pour les essais.
set -euo pipefail

RACINE="${RACINE:-}"
CFG="$RACINE/boot/grub2/grub.cfg"
ENVIRONNEMENT="$RACINE/boot/grub2/grubenv"
ETAT="$RACINE/var/lib/linuxaddon/entraille-grub"

valeur() { grub2-editenv "$ENVIRONNEMENT" list | sed -n 's/^menu_auto_hide=//p'; }

case "${1:-}" in
installer)
    # Le masquage et le retour du menu après un échec viennent de grub.cfg : sans eux, ne rien régler.
    if ! grep -q 'menu_auto_hide' "$CFG" || ! grep -q 'boot_success' "$CFG"; then
        echo "$CFG ne gère pas le masquage du menu : rien n'est modifié." >&2
        exit 1
    fi
    mkdir -p "$ETAT"
    [[ -e "$ETAT/origine" ]] || valeur > "$ETAT/origine"
    grub2-editenv "$ENVIRONNEMENT" set menu_auto_hide=1
    [[ "$(valeur)" == 1 ]]
    ;;
retirer)
    [[ -e "$ETAT/origine" ]] || { echo "Rien à retirer."; exit 0; }
    origine="$(cat "$ETAT/origine")"
    if [[ -n "$origine" ]]; then
        grub2-editenv "$ENVIRONNEMENT" set "menu_auto_hide=$origine"
    else
        grub2-editenv "$ENVIRONNEMENT" unset menu_auto_hide
    fi
    rm -rf "$ETAT"
    ;;
*)
    echo "Usage : poser.sh installer | retirer" >&2
    exit 2
    ;;
esac
