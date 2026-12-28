#!/usr/bin/env bash
# Retire le presse-papiers Entraille et rend Windows+V à la fenêtre de KDE.
set -euo pipefail

ID="org.entraille.pressepapiers"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-presse-papiers"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }

"$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
    "panels().forEach(function (p) { p.widgets('$ID').forEach(function (w) { w.globalShortcut = ''; w.remove(); }); });"
if [[ -s "$ETAT/raccourci" ]]; then
    gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel \
        --method org.kde.KGlobalAccel.setForeignShortcut "['plasmashell','show-on-mouse-pos','','']" "@ai $(cat "$ETAT/raccourci")" >/dev/null
fi
kpackagetool6 --type Plasma/Applet --remove "$ID" || true
rm -rf "$ETAT"
echo "Presse-papiers de KDE remis sur Windows+V. Redémarre Plasma : systemctl --user restart plasma-plasmashell"
