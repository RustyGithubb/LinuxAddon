#!/usr/bin/env bash
# Flou de KWin renforcé tant que l'écran de déconnexion est ouvert (matières « verre »). L'intensité est un
# réglage global de KWin, lu dans kwinrc : elle y est écrite, KWin la relit, puis le fichier reprend aussitôt sa
# valeur. À la fermeture de l'écran, KWin relit la valeur normale ; si la session se termine, rien n'est à rendre.
# Usage : flou-fond.sh INTENSITE (1 à 15)
set -euo pipefail

FORT="${1:?intensité}"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || exit 0
relire() { "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect blur; }

# Processus de l'écran de déconnexion, parmi les parents de ce script.
ecran=$PPID
while [[ "$ecran" -gt 1 && "$(cat "/proc/$ecran/comm")" != ksmserver-logou* ]]; do
    ecran="$(awk '/^PPid:/ { print $2 }' "/proc/$ecran/status")"
done
[[ "$ecran" -gt 1 ]] || exit 0

# Un écran de déconnexion par moniteur : un seul s'en charge.
marque="${XDG_RUNTIME_DIR:-/tmp}/entraille-deconnexion-$ecran"
mkdir "$marque" 2>/dev/null || exit 0

normal="$(kreadconfig6 --file kwinrc --group Effect-blur --key BlurStrength)"
rendre() {
    if [[ -n "$normal" ]]; then
        kwriteconfig6 --file kwinrc --group Effect-blur --key BlurStrength "$normal"
    else
        kwriteconfig6 --file kwinrc --group Effect-blur --key BlurStrength --delete
    fi
}
trap rendre EXIT
kwriteconfig6 --file kwinrc --group Effect-blur --key BlurStrength "$FORT"
relire
rendre
trap - EXIT

# Attente de la fermeture, hors du service de l'écran (systemd arrêterait ses processus avec lui).
attente="tail --pid=$ecran -f /dev/null; rmdir '$marque'; '$QDBUS' org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect blur"
systemd-run --user --quiet --collect bash -c "$attente" 2>/dev/null \
    || setsid -f bash -c "$attente" >/dev/null 2>&1 </dev/null
