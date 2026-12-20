#!/usr/bin/env bash
# Remet les effets d'animation d'origine et retire l'effet Entraille.
set -euo pipefail

ID="entraille_ouverture"
AGRANDIR="entraille_agrandir"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-animations"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }

if [[ -f "$ETAT/kwinrc" ]]; then
    while IFS='|' read -r groupe cle valeur; do
        if [[ "$valeur" == "-" ]]; then
            kwriteconfig6 --file kwinrc --group "$groupe" --key "$cle" --delete
        else
            kwriteconfig6 --file kwinrc --group "$groupe" --key "$cle" "$valeur"
        fi
    done < "$ETAT/kwinrc"
else
    echo "Aucune sauvegarde : retour aux effets par défaut de KDE."
    for cle in "${ID}Enabled" "${AGRANDIR}Enabled" maximizeEnabled scaleEnabled glideEnabled fadeEnabled squashEnabled magiclampEnabled; do
        kwriteconfig6 --file kwinrc --group Plugins --key "$cle" --delete
    done
    kwriteconfig6 --file kwinrc --group Effect-magiclamp --key AnimationDuration --delete
    kwriteconfig6 --file kwinrc --group "Effect-$AGRANDIR" --key Duree --delete
    kwriteconfig6 --file kwinrc --group "Effect-$AGRANDIR" --key Courbe --delete
fi

for e in "$ID" "$AGRANDIR"; do
    "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect "$e" >/dev/null 2>&1 || true
done
"$QDBUS" org.kde.KWin /KWin reconfigure
for e in "$ID" "$AGRANDIR"; do
    kpackagetool6 --type KWin/Effect --remove "$e" || true
done

rm -rf "$ETAT"
echo "Animations d'origine remises."
