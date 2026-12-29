#!/usr/bin/env bash
# Partie administrateur (lancée avec sudo par install.sh et uninstall.sh).
# Usage : poser.sh installer <dossier préparé par construire.sh>  |  poser.sh retirer
# RACINE : autre racine que « / », pour les essais.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RACINE="${RACINE:-}"
MAISON="$RACINE/var/lib/plasmalogin"
CONF="$RACINE/etc/plasmalogin.conf"
ETAT="$RACINE/var/lib/linuxaddon/entraille-connexion"
MODULE="$RACINE/usr/share/entraille-connexion"
VERIFIER="$RACINE/usr/libexec/entraille-connexion"
SERVICE="$RACINE/etc/systemd/user/plasma-login.service.d/entraille.conf"
REGLAGES=(kdeglobals plasmarc kcminputrc)
DEBUT="# >>> entraille-connexion"
FIN="# <<< entraille-connexion"

[[ -d "$MAISON" ]] || { echo "Écran de connexion Plasma introuvable ($MAISON)." >&2; exit 1; }

# Retire du dossier de l'écran de connexion ce que le module y a posé (liste écrite à l'installation).
vider() {
    [[ -f "$ETAT/poses" ]] || return 0
    while IFS= read -r chemin; do
        [[ -z "$chemin" || "$chemin" == *..* ]] || rm -rf "${MAISON:?}/$chemin"
    done < "$ETAT/poses"
    rm -f "$ETAT/poses"
}

sans_bloc() { sed "/^$DEBUT\$/,/^$FIN\$/d" "$CONF"; }

ecrire_conf() {   # contenu sur l'entrée standard ; remplacé d'un coup
    cat > "$CONF.neuf"
    chmod 644 "$CONF.neuf"
    mv "$CONF.neuf" "$CONF"
}

etiqueter() {
    if [[ -z "$RACINE" ]]; then
        chown -R plasmalogin:plasmalogin "$MAISON"
        restorecon -R "$MAISON" "$CONF" "$MODULE" "$VERIFIER" "$(dirname "$SERVICE")" 2>/dev/null || true
    fi
}

case "${1:-}" in
installer)
    PRET="$2"
    # Réglages d'origine : sauvegardés une seule fois.
    if [[ ! -d "$ETAT/origine" ]]; then
        mkdir -p "$ETAT/origine"
        for f in "${REGLAGES[@]}"; do
            [[ ! -f "$MAISON/.config/$f" ]] || cp -p "$MAISON/.config/$f" "$ETAT/origine/$f"
        done
        [[ ! -f "$CONF" ]] || cp -p "$CONF" "$CONF.bak"
    fi
    vider
    # Un thème ou un curseur du même nom, posé par autre chose : remplacé, il n'y a pas d'autre copie à garder.
    (cd "$PRET/maison" && for d in .config/* .local/share/plasma/desktoptheme/* .local/share/icons/* entraille; do
        [[ ! -e "$d" ]] || echo "$d"; done) > "$ETAT/poses"
    while IFS= read -r chemin; do
        mkdir -p "$(dirname "$MAISON/$chemin")"
        rm -rf "${MAISON:?}/$chemin"
        cp -r "$PRET/maison/$chemin" "$MAISON/$chemin"
    done < "$ETAT/poses"
    [[ -f "$CONF" ]] || : > "$CONF"
    {
        sans_bloc
        if [[ -s "$PRET/fond.conf" ]]; then
            echo "$DEBUT"
            cat "$PRET/fond.conf"
            echo "$FIN"
        fi
    } | ecrire_conf
    # Interface : posée en entier avant le réglage du service qui la fait charger.
    rm -rf "$MODULE"
    mkdir -p "$(dirname "$MODULE")"
    cp -r "$PRET/module" "$MODULE"
    if [[ -z "$RACINE" ]]; then chown -hR root:root "$MODULE"; fi
    install -D -m 755 "$ICI/verifier.sh" "$VERIFIER"
    install -D -m 644 "$ICI/service.conf" "$SERVICE"
    rm -rf "$MAISON/.cache"/plasma_theme_Entraille* "$MAISON/.cache"/plasma-svgelements-Entraille*
    etiqueter
    ;;
retirer)
    rm -f "$SERVICE" "$VERIFIER"
    rmdir "$(dirname "$SERVICE")" 2>/dev/null || true
    rm -rf "$MODULE"
    vider
    for f in "${REGLAGES[@]}"; do
        [[ ! -f "$ETAT/origine/$f" ]] || cp -p "$ETAT/origine/$f" "$MAISON/.config/$f"
    done
    if [[ -f "$CONF" ]]; then
        # Fichier réécrit depuis par les Paramètres de KDE (repères perdus) : lignes du fond Entraille retirées.
        sans_bloc | sed '\#^\(Preview\)\{0,1\}Image=.*/var/lib/plasmalogin/entraille/#d' | ecrire_conf
    fi
    etiqueter
    rm -rf "$ETAT" "$CONF.bak"
    ;;
*)
    echo "Usage : poser.sh installer <dossier> | retirer" >&2
    exit 1
    ;;
esac
