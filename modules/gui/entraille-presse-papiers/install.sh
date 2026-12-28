#!/usr/bin/env bash
# Installe le presse-papiers Entraille (Windows+V) : widget sans icône dans la barre du haut.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ID="org.entraille.pressepapiers"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-presse-papiers"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }
raccourci() { gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel --method "org.kde.KGlobalAccel.$1" "${@:2}"; }
KLIPPER="['plasmashell','show-on-mouse-pos','','']"

# 1. Widget, aux valeurs du thème, avec les fichiers partagés (matière, ombre, fond d'écran, ressort).
RENDU="$(mktemp -d)"
trap 'rm -rf "$RENDU"' EXIT
cp -r "$ICI/$ID" "$RENDU/$ID"
cp "$ICI/../entraille-variables/qml/"{Matiere.qml,Texte.qml,fond-ecran.sh,Ressort.qml,ombre.frag.qsb} "$RENDU/$ID/contents/ui/"
python3 "$ICI/../entraille-variables/theme.py" rendre "$RENDU"
if [[ -d "${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/$ID" ]]; then
    kpackagetool6 --type Plasma/Applet --upgrade "$RENDU/$ID"
else
    kpackagetool6 --type Plasma/Applet --install "$RENDU/$ID"
fi

# 2. Libère Windows+V, pris par la fenêtre de KDE ; codes des touches d'origine sauvegardés une seule fois.
if [[ ! -f "$ETAT/raccourci" ]]; then
    mkdir -p "$ETAT"
    raccourci shortcut "$KLIPPER" | grep -oE '\[[0-9, ]*\]' > "$ETAT/raccourci" || echo "[]" > "$ETAT/raccourci"
fi
raccourci setForeignShortcut "$KLIPPER" "@ai []" >/dev/null

# 3. Widget dans la barre du haut, avec son raccourci.
sortie="$("$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat "$ICI/ajouter.js")")"
if [[ "$sortie" == ERREUR* ]]; then
    echo "$sortie" >&2
    exit 1
fi

echo "Presse-papiers Entraille installé (Windows+V). Redémarre Plasma : systemctl --user restart plasma-plasmashell"
