#!/usr/bin/env bash
# Retire la décoration Entraille et restaure les réglages d'avant l'installation.
set -euo pipefail

NOM="Entraille"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/aurorae/themes/$NOM"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-fenetres"
GROUPE="org.kde.kdecoration2"

if [[ -f "$ETAT/sauvegarde" ]]; then
    while IFS='=' read -r cle valeur; do
        if [[ -n "$valeur" ]]; then
            kwriteconfig6 --file kwinrc --group "$GROUPE" --key "$cle" "$valeur"
        else
            kwriteconfig6 --file kwinrc --group "$GROUPE" --key "$cle" --delete
        fi
    done < "$ETAT/sauvegarde"
else
    echo "Aucune sauvegarde trouvée : retour à Breeze."
    for cle in library theme ButtonsOnLeft ButtonsOnRight; do
        kwriteconfig6 --file kwinrc --group "$GROUPE" --key "$cle" --delete
    done
fi

QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }
"$QDBUS" org.kde.KWin /KWin reconfigure

rm -rf "$DEST" "$ETAT"
echo "Décoration $NOM retirée, réglages restaurés."
