#!/usr/bin/env bash
# Partie root de install.sh / uninstall.sh. Usage : poser.sh installer <dossier de construire.sh> | retirer
# RACINE : préfixe des chemins, pour les essais.
set -euo pipefail

RACINE="${RACINE:-}"
NOYAU="${NOYAU:-$(uname -r)}"
BOOT="$RACINE/boot"
THEME="$RACINE/usr/share/plymouth/themes/entraille"
CONF="$RACINE/etc/plymouth/plymouthd.conf"
ETAT="$RACINE/var/lib/linuxaddon/entraille-demarrage"
PAQUETS=(plymouth-plugin-script plymouth-plugin-label)   # thème scripté ; texte (non déclaré par le premier)
SECOURS=avant-entraille

contient_theme() { lsinitrd "$1" 2>/dev/null | grep -c "themes/entraille/entraille.script" >/dev/null; }

# Image de démarrage d'un noyau : construite à côté, contrôlée, puis échangée. L'actuelle reste en place en cas d'échec.
refaire() {   # noyau, « avec » ou « sans » le thème
    local image="$BOOT/initramfs-$1.img" neuve="$BOOT/initramfs-$1.img.entraille-nouvelle" listes manque
    echo "Image de démarrage du noyau $1 (environ une minute)…"
    listes="$(mktemp -d)"
    if ! dracut --force --quiet "$neuve" "$1" \
        || ! lsinitrd "$image" > "$listes/avant" || ! lsinitrd "$neuve" > "$listes/apres"; then
        rm -rf "$neuve" "$listes"
        echo "Échec de la construction : image actuelle gardée." >&2
        return 1
    fi
    # Tous les pilotes et modules dracut de l'image actuelle doivent être dans la nouvelle.
    sed -n '/^dracut modules:/,/^=/p' "$listes/avant" | grep -v "^=" | sort -u > "$listes/m1"
    sed -n '/^dracut modules:/,/^=/p' "$listes/apres" | grep -v "^=" | sort -u > "$listes/m2"
    grep -oE "[^/ ]+\.ko(\.[a-z]+)?$" "$listes/avant" | sort -u >> "$listes/m1"
    grep -oE "[^/ ]+\.ko(\.[a-z]+)?$" "$listes/apres" | sort -u >> "$listes/m2"
    manque="$(comm -23 <(sort -u "$listes/m1") <(sort -u "$listes/m2") | head -5)"
    if [[ "$2" == avec ]]; then
        for f in themes/entraille/entraille.script plymouth/script.so plymouth/label-freetype.so plymouth/renderers/drm.so bin/plymouthd; do
            grep -q "$f" "$listes/apres" || manque+=" $f"
        done
    fi
    rm -rf "$listes"
    if [[ -n "$manque" ]]; then
        rm -f "$neuve"
        echo "Nouvelle image incomplète (manque : $manque) : image actuelle gardée." >&2
        return 1
    fi
    if [[ "$2" == avec ]] && ! contient_theme "$image"; then
        cp -p "$image" "$image.$SECOURS"
    fi
    chmod 600 "$neuve"
    restorecon "$neuve" 2>/dev/null || true
    sync "$neuve"
    mv -f "$neuve" "$image"
    sync "$BOOT"
}

case "${1:-}" in
installer)
    if [[ ! -e "$ETAT/plymouthd.conf" ]] && grep -qE "^\s*\[" "$CONF"; then
        echo "$CONF contient déjà des réglages : rien n'est modifié." >&2
        exit 1
    fi
    [[ -s "$BOOT/initramfs-$NOYAU.img" ]] || { echo "Image de démarrage introuvable : rien n'est modifié." >&2; exit 1; }
    mkdir -p "$ETAT"
    if ! rpm -q "${PAQUETS[@]}" >/dev/null 2>&1; then
        rpm -qa --qf '%{NAME}\n' | sort > "$ETAT/avant"
        dnf -y -q install "${PAQUETS[@]}"
        rpm -qa --qf '%{NAME}\n' | sort | comm -13 "$ETAT/avant" - >> "$ETAT/paquets"
        rm -f "$ETAT/avant"
    fi
    [[ -e "$ETAT/plymouthd.conf" ]] || cp -p "$CONF" "$ETAT/plymouthd.conf"
    cp -p "$ETAT/plymouthd.conf" "$CONF.bak"
    rm -rf "$THEME"
    mkdir -p "$(dirname "$THEME")"
    cp -r "$2/entraille" "$THEME"
    chmod -R u=rwX,go=rX "$THEME"
    [[ -n "$RACINE" ]] || chown -R root:root "$THEME"
    { cat "$ETAT/plymouthd.conf"; printf '\n[Daemon]\nTheme=entraille\n'; } > "$CONF"
    restorecon -R "$THEME" "$CONF" 2>/dev/null || true
    if ! refaire "$NOYAU" avec; then
        # Pas de demi-installation : le prochain noyau reprendrait ce thème.
        contient_theme "$BOOT/initramfs-$NOYAU.img" || cp -p "$ETAT/plymouthd.conf" "$CONF"
        exit 1
    fi
    ;;
retirer)
    [[ -e "$ETAT/plymouthd.conf" ]] || { echo "Rien à retirer."; exit 0; }
    cp -p "$ETAT/plymouthd.conf" "$CONF"
    # Noyaux installés depuis compris : leur image a pris le thème toute seule.
    for image in "$BOOT"/initramfs-*.img; do
        noyau="${image##*/initramfs-}"
        noyau="${noyau%.img}"
        if [[ -d "$RACINE/usr/lib/modules/$noyau" ]] && contient_theme "$image"; then
            refaire "$noyau" sans
        fi
    done
    rm -f "$BOOT"/initramfs-*.img."$SECOURS" "$CONF.bak"
    rm -rf "$THEME"
    if [[ -s "$ETAT/paquets" ]]; then
        xargs -a "$ETAT/paquets" dnf -y -q remove --noautoremove
    fi
    rm -rf "$ETAT"
    ;;
*)
    echo "Usage : poser.sh installer <dossier> | retirer" >&2
    exit 2
    ;;
esac
