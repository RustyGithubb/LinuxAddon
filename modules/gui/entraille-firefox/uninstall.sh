#!/usr/bin/env bash
# Firefox : retire les boutons Entraille et remet les profils comme avant.
set -euo pipefail

ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-firefox"
IMPORT='@import url("entraille.css");'
PREF='user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true); // entraille-firefox'

if [[ ! -d "$ETAT" ]]; then
    echo "Aucune sauvegarde : rien à restaurer."
    exit 0
fi

for f in "$ETAT"/*; do
    [[ -f "$f" ]] || continue
    p="$(sed -n 1p "$f")"
    avait_userjs="$(sed -n 2p "$f")"
    avait_chrome="$(sed -n 3p "$f")"
    avait_pref="$(sed -n 4p "$f")"
    [[ -d "$p" ]] || continue

    # user.js : retire notre ligne ; supprime le fichier s'il n'existait pas.
    if [[ -f "$p/user.js" ]]; then
        grep -vxF "$PREF" "$p/user.js" > "$p/user.js.tmp" || true
        mv "$p/user.js.tmp" "$p/user.js"
        if [[ "$avait_userjs" == "-" && ! -s "$p/user.js" ]]; then
            rm -f "$p/user.js"
        fi
    fi
    # Firefox recopie user.js dans prefs.js : on y retire aussi la préférence.
    if [[ "$avait_pref" != "pref" && -f "$p/prefs.js" ]]; then
        grep -v '"toolkit.legacyUserProfileCustomizations.stylesheets"' "$p/prefs.js" > "$p/prefs.js.tmp" || true
        mv "$p/prefs.js.tmp" "$p/prefs.js"
    fi

    # userChrome.css : retire l'import et notre feuille.
    rm -f "$p/chrome/entraille.css"
    if [[ -f "$p/chrome/userChrome.css" ]]; then
        grep -vxF "$IMPORT" "$p/chrome/userChrome.css" > "$p/chrome/userChrome.css.tmp" || true
        mv "$p/chrome/userChrome.css.tmp" "$p/chrome/userChrome.css"
        if [[ "$avait_chrome" == "-" && ! -s "$p/chrome/userChrome.css" ]]; then
            rm -f "$p/chrome/userChrome.css"
            rmdir "$p/chrome" 2>/dev/null || true
        fi
    fi
    echo "Profil $(basename "$p") : restauré."
done

rm -rf "$ETAT"
echo "Redémarre Firefox (fermé de préférence pendant la désinstallation)."
