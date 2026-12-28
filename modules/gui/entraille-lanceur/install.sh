#!/usr/bin/env bash
# Installe le lanceur Entraille et le met à la place du menu des applications de la barre du haut.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ID="org.entraille.lanceur"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-lanceur"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }
script() { "$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }

# 1. Installe ou met à jour le widget.
# (« --show » répond sans erreur même si le widget est absent : on teste son dossier.)
# Copie aux valeurs du thème (module entraille-variables), installée à la place des sources.
RENDU="$(mktemp -d)"
trap 'rm -rf "$RENDU"' EXIT
cp -r "$ICI/$ID" "$RENDU/$ID"
# Fichiers partagés du thème (entraille-variables) : matière du fond (Matiere.qml), son ombre (ombre.frag.qsb), fond d'écran et ressort (Ressort.qml).
cp "$ICI/../entraille-variables/qml/Matiere.qml" "$ICI/../entraille-variables/qml/fond-ecran.sh" "$ICI/../entraille-variables/qml/Ressort.qml" "$ICI/../entraille-variables/qml/Texte.qml" \
    "$ICI/../entraille-variables/qml/ombre.frag.qsb" "$RENDU/$ID/contents/ui/"
python3 "$ICI/../entraille-variables/theme.py" rendre "$RENDU"
if [[ -d "${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/$ID" ]]; then
    kpackagetool6 --type Plasma/Applet --upgrade "$RENDU/$ID"
else
    kpackagetool6 --type Plasma/Applet --install "$RENDU/$ID"
fi

# 2. Remplacement dans la barre du haut ; lanceur d'origine sauvegardé une seule fois.
origine="$(script "$(cat "$ICI/remplacer.js")")"
if [[ "$origine" == ERREUR* ]]; then
    echo "$origine" >&2
    exit 1
fi
if [[ ! -f "$ETAT/origine" ]]; then
    mkdir -p "$ETAT"
    echo "$origine" > "$ETAT/origine"
fi

echo "Lanceur Entraille installé. Redémarre Plasma : systemctl --user restart plasma-plasmashell"
