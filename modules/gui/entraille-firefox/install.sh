#!/usr/bin/env bash
# Firefox : boutons de la barre de titre aux couleurs Entraille (userChrome.css), pour chaque profil.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VARS="$ICI/../entraille-variables/theme.py"   # variables du thème (module entraille-variables)
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-firefox"
IMPORT='@import url("entraille.css");'
PREF='user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true); // entraille-firefox'

# Dossiers de profils déclarés dans profiles.ini (emplacement XDG et ancien emplacement).
profils() {
    for base in "${XDG_CONFIG_HOME:-$HOME/.config}/mozilla/firefox" "$HOME/.mozilla/firefox"; do
        [[ -f "$base/profiles.ini" ]] || continue
        while IFS= read -r chemin; do
            if [[ "$chemin" = /* ]]; then
                [[ -d "$chemin" ]] && echo "$chemin"
            else
                [[ -d "$base/$chemin" ]] && echo "$base/$chemin"
            fi
        done < <(sed -n 's/^Path=//p' "$base/profiles.ini")
    done
}

mkdir -p "$ETAT"
n=0
while IFS= read -r p; do
    n=$((n + 1))
    # Mémorise ce qui existait avant (une seule fois par profil).
    cle="$(echo "$p" | md5sum | cut -c1-12)"
    if [[ ! -f "$ETAT/$cle" ]]; then
        {
            echo "$p"
            [[ -f "$p/user.js" ]] && echo "user.js" || echo "-"
            [[ -f "$p/chrome/userChrome.css" ]] && echo "userChrome.css" || echo "-"
            grep -q '"toolkit.legacyUserProfileCustomizations.stylesheets", true' "$p/prefs.js" 2>/dev/null && echo "pref" || echo "-"
        } > "$ETAT/$cle"
    fi
    # 1. Autorise userChrome.css.
    if ! grep -qxF "$PREF" "$p/user.js" 2>/dev/null; then
        echo "$PREF" >> "$p/user.js"
    fi
    # 2. Feuille Entraille, importée en tête de userChrome.css (@import doit être en premier).
    mkdir -p "$p/chrome"
    cp "$ICI/entraille.css" "$p/chrome/entraille.css"
    python3 "$VARS" rendre "$p/chrome/entraille.css"
    if ! grep -qxF "$IMPORT" "$p/chrome/userChrome.css" 2>/dev/null; then
        { echo "$IMPORT"; cat "$p/chrome/userChrome.css" 2>/dev/null || true; } > "$p/chrome/userChrome.css.tmp"
        mv "$p/chrome/userChrome.css.tmp" "$p/chrome/userChrome.css"
    fi
    echo "Profil $(basename "$p") : boutons Entraille installés."
done < <(profils)

if [[ "$n" -eq 0 ]]; then
    echo "Aucun profil Firefox trouvé (lance Firefox une fois)." >&2
    exit 1
fi
echo "Redémarre Firefox."
