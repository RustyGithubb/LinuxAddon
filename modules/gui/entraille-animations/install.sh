#!/usr/bin/env bash
# Animations des fenêtres façon macOS : effet d'ouverture/fermeture Entraille + génie (lampe magique) réglé.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ID="entraille_ouverture"
AGRANDIR="entraille_agrandir"   # étirement à l'agrandissement (remplace « maximize » de KWin)
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-animations"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }
VARS="$ICI/../entraille-variables/theme.py"   # variables du thème (module entraille-variables)
DUREE_GENIE="$(python3 "$VARS" valeur duree_genie)"     # ms : réduction / restauration (lampe magique)
# Mouvement d'agrandissement PARTAGÉ : étirement des fenêtres ET extension de la barre de entraille-ilot
# (qui lit les mêmes clés). Courbe = nom QEasingCurve (InOutCubic, OutCubic, InOutSine…).
DUREE_AGRANDIR="$(python3 "$VARS" valeur duree_agrandir)"
COURBE_AGRANDIR="$(python3 "$VARS" valeur courbe_agrandir)"

# Clés kwinrc touchées : "groupe|clé"
CLES=(
    "Plugins|scaleEnabled" "Plugins|glideEnabled" "Plugins|fadeEnabled"
    "Plugins|squashEnabled" "Plugins|magiclampEnabled" "Plugins|${ID}Enabled"
    "Effect-magiclamp|AnimationDuration"
    "Plugins|maximizeEnabled" "Plugins|${AGRANDIR}Enabled"
    "Effect-${AGRANDIR}|Duree" "Effect-${AGRANDIR}|Courbe"
)

# 1. Installe ou met à jour les effets.
# (« --show » ne signale pas un paquet absent : on teste son dossier.)
# Copie aux valeurs du thème (module entraille-variables), installée à la place des sources.
RENDU="$(mktemp -d)"
trap 'rm -rf "$RENDU"' EXIT
cp -r "$ICI/$ID" "$RENDU/$ID"
cp -r "$ICI/$AGRANDIR" "$RENDU/$AGRANDIR"
python3 "$ICI/../entraille-variables/theme.py" rendre "$RENDU"
for e in "$ID" "$AGRANDIR"; do
    if [[ -d "${XDG_DATA_HOME:-$HOME/.local/share}/kwin/effects/$e" ]]; then
        kpackagetool6 --type KWin/Effect --upgrade "$RENDU/$e"
    else
        kpackagetool6 --type KWin/Effect --install "$RENDU/$e"
    fi
done

# 2. Sauvegarde des réglages d'origine (une seule fois ; « - » = clé absente).
#    Écrite dans un fichier temporaire puis renommée : jamais de sauvegarde partielle.
if [[ ! -f "$ETAT/kwinrc" ]]; then
    mkdir -p "$ETAT"
    : > "$ETAT/kwinrc.tmp"
    for c in "${CLES[@]}"; do
        valeur="$(kreadconfig6 --file kwinrc --group "${c%%|*}" --key "${c#*|}" --default "-")"
        echo "$c|$valeur" >> "$ETAT/kwinrc.tmp"
    done
    mv "$ETAT/kwinrc.tmp" "$ETAT/kwinrc"
fi
# Clés ajoutées après une première installation : complétées dans la sauvegarde existante.
for c in "${CLES[@]}"; do
    if ! grep -q "^$c|" "$ETAT/kwinrc"; then
        echo "$c|$(kreadconfig6 --file kwinrc --group "${c%%|*}" --key "${c#*|}" --default "-")" >> "$ETAT/kwinrc"
    fi
done

# 3. Ouverture / fermeture : l'effet Entraille remplace Scale, Glide et Fade.
kwriteconfig6 --file kwinrc --group Plugins --key scaleEnabled false
kwriteconfig6 --file kwinrc --group Plugins --key glideEnabled false
kwriteconfig6 --file kwinrc --group Plugins --key fadeEnabled false
kwriteconfig6 --file kwinrc --group Plugins --key "${ID}Enabled" true

# 4. Réduction : génie (lampe magique) plutôt que Squash, durée proche de macOS.
kwriteconfig6 --file kwinrc --group Plugins --key squashEnabled false
kwriteconfig6 --file kwinrc --group Plugins --key magiclampEnabled true
kwriteconfig6 --file kwinrc --group Effect-magiclamp --key AnimationDuration "$DUREE_GENIE"

# 5. Agrandissement : étirement Entraille (durée et courbe partagées avec la barre de entraille-ilot)
#    à la place de « maximize » (250 ms, durée non réglable).
kwriteconfig6 --file kwinrc --group Plugins --key maximizeEnabled false
kwriteconfig6 --file kwinrc --group Plugins --key "${AGRANDIR}Enabled" true
kwriteconfig6 --file kwinrc --group "Effect-$AGRANDIR" --key Duree "$DUREE_AGRANDIR"
kwriteconfig6 --file kwinrc --group "Effect-$AGRANDIR" --key Courbe "$COURBE_AGRANDIR"

"$QDBUS" org.kde.KWin /KWin reconfigure
# Un effet déjà chargé ne relit pas son code : on le recharge.
for e in "$ID" "$AGRANDIR"; do
    "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect "$e" >/dev/null 2>&1 || true
    "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect "$e" >/dev/null
done
"$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect maximize >/dev/null 2>&1 || true
"$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect scale >/dev/null 2>&1 || true

echo "Animations Entraille installées."
