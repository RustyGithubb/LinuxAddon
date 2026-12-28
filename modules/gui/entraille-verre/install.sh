#!/usr/bin/env bash
# Compile et installe le greffon QML org.entraille.verre (élément ZoneVerre : flou de KWin derrière une
# forme arrondie), utilisé par la matière « verre » du thème Entraille.
# Nécessite sudo (copie du greffon dans /usr/lib64/qt6/qml).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONSTRUCTION="${XDG_CACHE_HOME:-$HOME/.cache}/linuxaddon/entraille-verre"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-verre"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }

# 1. Compilation (dossier de construction hors du dépôt).
cmake -S "$ICI/src" -B "$CONSTRUCTION" -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
cmake --build "$CONSTRUCTION" -j"$(nproc)"

# 2. Installation du greffon, seulement s'il a changé (un simple changement d'intensité ne demande pas sudo) :
#    empreinte du greffon compilé comparée à celle de la dernière installation (cmake réécrit le fichier
#    installé, une comparaison directe échouerait toujours).
# Lancé par Visceral Settings : SUDO_ASKPASS posé, mot de passe demandé par la fenêtre de KDE.
DOSSIER="/usr/lib64/qt6/qml/org/entraille/verre"
empreinte="$(cat "$CONSTRUCTION"/org/entraille/verre/{libentrailleverre.so,qmldir} | sha256sum | cut -d' ' -f1)"
if [[ -f "$DOSSIER/libentrailleverre.so" && "$(cat "$ETAT/empreinte" 2>/dev/null)" == "$empreinte" ]]; then
    echo "Greffon déjà à jour."
else
    sudo ${SUDO_ASKPASS:+-A} cmake --install "$CONSTRUCTION"
    mkdir -p "$ETAT"
    echo "$empreinte" > "$ETAT/empreinte"
    echo "Greffon Entraille verre installé (actif au prochain démarrage de Plasma)."
fi

# 3. Effet Flou de KWin activé (sans lui, la matière « verre » n'est qu'une teinte). Coupé par l'utilisateur
#    (blurEnabled=false) : activé, valeur d'origine sauvegardée une seule fois (« absente » = clé non écrite,
#    effet actif par défaut).
if [[ ! -f "$ETAT/effet-flou" ]]; then
    mkdir -p "$ETAT"
    origine="$(kreadconfig6 --file kwinrc --group Plugins --key blurEnabled)"
    echo "${origine:-absente}" > "$ETAT/effet-flou"
fi
if [[ "$(kreadconfig6 --file kwinrc --group Plugins --key blurEnabled)" == false ]]; then
    kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled true
    "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect blur >/dev/null
    echo "Effet Flou de KWin activé."
fi

# 4. Intensité du flou de KWin (réglage global de KDE, 1 à 15) = matiere_flou du thème.
#    Valeur d'origine sauvegardée une seule fois (« absente » si la clé n'existait pas).
if [[ ! -f "$ETAT/flou-kwin" ]]; then
    mkdir -p "$ETAT"
    origine="$(kreadconfig6 --file kwinrc --group Effect-blur --key BlurStrength)"
    echo "${origine:-absente}" > "$ETAT/flou-kwin"
fi
CLE_FLOU="matiere_flou"
kwriteconfig6 --file kwinrc --group Effect-blur --key BlurStrength "$(python3 "$ICI/../entraille-variables/theme.py" valeur "$CLE_FLOU")"
"$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect blur
echo "Intensité du flou de KWin : $(kreadconfig6 --file kwinrc --group Effect-blur --key BlurStrength)."
