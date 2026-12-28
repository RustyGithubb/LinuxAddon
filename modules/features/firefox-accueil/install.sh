#!/usr/bin/env bash
# Firefox : page d'accueil fixe, réappliquée à chaque lancement et exclue de Firefox Sync.
# Usage : ./install.sh [URL]   (sans URL : garde la dernière choisie, sinon about:home)
set -euo pipefail

ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/firefox-accueil"
MARQUE='// firefox-accueil'

# Profil ouvert par défaut par Firefox : section [Install…] de profiles.ini.
profil() {
    local base chemin
    for base in "${XDG_CONFIG_HOME:-$HOME/.config}/mozilla/firefox" "$HOME/.mozilla/firefox"; do
        [[ -f "$base/profiles.ini" ]] || continue
        chemin="$(awk -F= '/^\[/{i=/^\[Install/} i&&$1=="Default"{print $2; exit}' "$base/profiles.ini")"
        [[ -n "$chemin" ]] || continue
        [[ "$chemin" = /* ]] || chemin="$base/$chemin"
        [[ -d "$chemin" ]] && { echo "$chemin"; return; }
    done
    return 1
}

if ! p="$(profil)"; then
    echo "Aucun profil Firefox trouvé (lance Firefox une fois)." >&2
    exit 1
fi

mkdir -p "$ETAT"
url="${1:-$(cat "$ETAT/url" 2>/dev/null || echo about:home)}"
if [[ "$url" == *[\"\\]* || "$url" == *$'\n'* ]]; then
    echo "URL invalide." >&2
    exit 1
fi

# Mémorise l'état d'origine (une seule fois).
if [[ ! -f "$ETAT/profil" ]]; then
    if [[ -f "$p/user.js" ]]; then cp "$p/user.js" "$ETAT/user.js.bak"; fi
    grep -E '^user_pref\("(services\.sync\.prefs\.sync\.)?browser\.startup\.homepage",' "$p/prefs.js" \
        > "$ETAT/prefs.origine" 2>/dev/null || true
    echo "$p" > "$ETAT/profil"
fi
echo "$url" > "$ETAT/url"

# Remplace nos lignes, garde celles des autres modules.
{
    if [[ -f "$p/user.js" ]]; then grep -vF "$MARQUE" "$p/user.js" || true; fi
    echo "user_pref(\"browser.startup.homepage\", \"$url\"); $MARQUE"
    echo "user_pref(\"services.sync.prefs.sync.browser.startup.homepage\", false); $MARQUE"
} > "$p/user.js.tmp"
mv "$p/user.js.tmp" "$p/user.js"

echo "Page d'accueil de $(basename "$p") : $url"
echo "Redémarre Firefox."
