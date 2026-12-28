#!/usr/bin/env bash
# Remet la barre du haut d'origine et retire l'îlot Entraille.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ID="org.entraille.ilot"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-ilot"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }

etat="null"
if [[ -f "$ETAT/barre.json" ]]; then
    etat="$(cat "$ETAT/barre.json")"
else
    echo "Aucune sauvegarde de la barre : barre minimale remise (zone de notification, horloge, 32 px)."
fi
# Barres ajoutées sur les autres écrans retirées, script KWin de l'écran du curseur retiré.
"$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(sed 's/MODE/"principal"/' "$ICI/ecrans.js")"
kwriteconfig6 --file kwinrc --group Plugins --key entraille_ilot_ecranEnabled --delete
kpackagetool6 --type KWin/Script --remove entraille_ilot_ecran >/dev/null 2>&1 || true

js="$(cat "$ICI/restaurer.js")"
"$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "${js//__ETAT__/$etat}"

kpackagetool6 --type Plasma/Applet --remove "$ID" || true

# Position des bulles de notification d'origine.
if [[ -f "$ETAT/popupposition" ]]; then
    position="$(cat "$ETAT/popupposition")"
    if [[ -n "$position" ]]; then
        kwriteconfig6 --file plasmanotifyrc --group Notifications --key PopupPosition "$position"
    else
        kwriteconfig6 --file plasmanotifyrc --group Notifications --key PopupPosition --delete
    fi
fi

# Compte à rebours des bulles d'origine.
if [[ -f "$ETAT/showpopuptimeout" ]]; then
    rebours="$(cat "$ETAT/showpopuptimeout")"
    if [[ -n "$rebours" ]]; then
        kwriteconfig6 --notify --file plasmanotifyrc --group Notifications --key ShowPopupTimeout --type bool "$rebours"
    else
        kwriteconfig6 --notify --file plasmanotifyrc --group Notifications --key ShowPopupTimeout --delete
    fi
fi

# Bulles de KDE de nouveau visibles.
kwriteconfig6 --file kwinrc --group Plugins --key entraille_ilot_osdEnabled --delete
kpackagetool6 --type KWin/Script --remove entraille_ilot_osd || true
# Barre qui réserve de nouveau sa place (restaurer.js) : script des fenêtres agrandies retiré.
kwriteconfig6 --file kwinrc --group Plugins --key entraille_ilot_hautEnabled --delete
kpackagetool6 --type KWin/Script --remove entraille_ilot_haut >/dev/null 2>&1 || true
"$QDBUS" org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript entraille_ilot_haut >/dev/null 2>&1 || true
"$QDBUS" org.kde.KWin /KWin reconfigure
rm -rf "$ETAT"
echo "Barre d'origine remise. Redémarre Plasma : systemctl --user restart plasma-plasmashell"
