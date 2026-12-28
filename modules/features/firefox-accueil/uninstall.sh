#!/usr/bin/env bash
# Firefox : retire la page d'accueil fixe et remet les préférences d'origine. À lancer Firefox fermé.
set -euo pipefail

ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/firefox-accueil"
MARQUE='// firefox-accueil'

if [[ ! -f "$ETAT/profil" ]]; then
    echo "Aucune sauvegarde : rien à restaurer."
    exit 0
fi
p="$(cat "$ETAT/profil")"

if [[ -f "$p/user.js" ]]; then
    grep -vF "$MARQUE" "$p/user.js" > "$p/user.js.tmp" || true
    mv "$p/user.js.tmp" "$p/user.js"
    if [[ ! -f "$ETAT/user.js.bak" && ! -s "$p/user.js" ]]; then rm -f "$p/user.js"; fi
fi
# Firefox recopie user.js dans prefs.js : on y remet les lignes d'origine.
if [[ -f "$p/prefs.js" ]]; then
    {
        grep -vE '^user_pref\("(services\.sync\.prefs\.sync\.)?browser\.startup\.homepage",' "$p/prefs.js" || true
        cat "$ETAT/prefs.origine"
    } > "$p/prefs.js.tmp"
    chmod 600 "$p/prefs.js.tmp"
    mv "$p/prefs.js.tmp" "$p/prefs.js"
fi

rm -rf "$ETAT"
echo "Préférences d'origine restaurées."
