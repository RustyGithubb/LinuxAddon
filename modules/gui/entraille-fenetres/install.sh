#!/usr/bin/env bash
# Installe et applique la décoration de fenêtres Entraille (Aurorae).
set -euo pipefail

NOM="Entraille"
ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VARS="$ICI/../entraille-variables/theme.py"   # variables du thème (module entraille-variables)
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/aurorae/themes/$NOM"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-fenetres"
GROUPE="org.kde.kdecoration2"
CLES=(library theme ButtonsOnLeft ButtonsOnRight)

lire()   { kreadconfig6 --file kwinrc --group "$GROUPE" --key "$1" 2>/dev/null || true; }
ecrire() { kwriteconfig6 --file kwinrc --group "$GROUPE" --key "$1" "$2"; }

# 1. Sauvegarde des réglages actuels (une seule fois).
if [[ ! -f "$ETAT/sauvegarde" ]]; then
    mkdir -p "$ETAT"
    for cle in "${CLES[@]}"; do echo "$cle=$(lire "$cle")"; done > "$ETAT/sauvegarde"
    echo "Réglages actuels sauvegardés dans $ETAT/sauvegarde"
fi

# 2. Copie du thème (remplace une version précédente).
rm -rf "$DEST"
mkdir -p "$(dirname "$DEST")"
cp -r "$ICI/$NOM" "$DEST"
python3 "$ICI/generer.py" "$DEST" >/dev/null   # SVG aux valeurs du thème
python3 "$VARS" rendre "$DEST"

# 3. Application : Aurorae + boutons réduire / agrandir / fermer à droite, rien à gauche.
ecrire library "org.kde.kwin.aurorae.v2"
ecrire theme "__aurorae__svg__$NOM"
ecrire ButtonsOnLeft ""
ecrire ButtonsOnRight "IAX"

# 4. Recharge KWin.
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }
"$QDBUS" org.kde.KWin /KWin reconfigure
echo "Décoration $NOM appliquée."
