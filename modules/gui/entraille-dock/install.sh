#!/usr/bin/env bash
# Installe Entraille Dock et le met à la place du gestionnaire de tâches du panneau du bas.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ID="org.entraille.dock"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-dock"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }
script() { "$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }

# 1. Installe ou met à jour le widget.
# Copie aux valeurs du thème (module entraille-variables), installée à la place des sources.
RENDU="$(mktemp -d)"
trap 'rm -rf "$RENDU"' EXIT
cp -r "$ICI/$ID" "$RENDU/$ID"
cp -r "$ICI/entraille_dock_glisse" "$RENDU/entraille_dock_glisse"
# Fichiers partagés du thème (entraille-variables) : matière du fond (Matiere.qml), son ombre (ombre.frag.qsb), fond d'écran et ressort (Ressort.qml).
cp "$ICI/../entraille-variables/qml/Matiere.qml" "$ICI/../entraille-variables/qml/fond-ecran.sh" "$ICI/../entraille-variables/qml/Ressort.qml" \
    "$ICI/../entraille-variables/qml/ombre.frag.qsb" "$RENDU/$ID/contents/ui/"
python3 "$ICI/../entraille-variables/theme.py" rendre "$RENDU"
if kpackagetool6 --type Plasma/Applet --show "$ID" >/dev/null 2>&1; then
    kpackagetool6 --type Plasma/Applet --upgrade "$RENDU/$ID"
else
    kpackagetool6 --type Plasma/Applet --install "$RENDU/$ID"
fi

# 2. Sauvegarde l'état du panneau du bas (une seule fois).
if [[ ! -f "$ETAT/panneau.json" ]]; then
    mkdir -p "$ETAT"
    etat="$(script "$(cat "$ICI/lire.js")")"
    if [[ -z "$etat" ]]; then
        echo "Aucun panneau en bas de l'écran : installe d'abord entraille-disposition." >&2
        exit 1
    fi
    echo "$etat" > "$ETAT/panneau.json"
    echo "État du panneau sauvegardé dans $ETAT/panneau.json"
fi

# 3. Bords d'écran actifs en plein écran (KWin) : le dock masqué peut réapparaître au-dessus
#    d'une fenêtre en plein écran. Valeur d'origine sauvegardée une seule fois.
if [[ ! -f "$ETAT/kwin-plein-ecran" ]]; then
    mkdir -p "$ETAT"
    kreadconfig6 --file kwinrc --group ScreenEdges --key RemainActiveOnFullscreen > "$ETAT/kwin-plein-ecran" || true
fi
kwriteconfig6 --file kwinrc --group ScreenEdges --key RemainActiveOnFullscreen true
"$QDBUS" org.kde.KWin /KWin reconfigure

# 3 bis. Effet KWin : apparition et rangement du dock sur le ressort du thème (à la place du glissement de KWin).
GLISSE="entraille_dock_glisse"
if [[ -d "${XDG_DATA_HOME:-$HOME/.local/share}/kwin/effects/$GLISSE" ]]; then
    kpackagetool6 --type KWin/Effect --upgrade "$RENDU/$GLISSE"
else
    kpackagetool6 --type KWin/Effect --install "$RENDU/$GLISSE"
fi
kwriteconfig6 --file kwinrc --group Plugins --key "${GLISSE}Enabled" true
# Un effet déjà chargé ne relit pas son code : on le recharge.
"$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect "$GLISSE" >/dev/null 2>&1 || true
"$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect "$GLISSE" >/dev/null

# 3 ter. Lueur de KWin à l'approche d'un bord actif (effet « screenedge ») coupée : elle s'allumait en bas de
#        l'écran avant l'apparition du dock. Valeur d'origine sauvegardée une seule fois (vide = clé absente).
if [[ ! -f "$ETAT/kwin-lueur-bord" ]]; then
    mkdir -p "$ETAT"
    kreadconfig6 --file kwinrc --group Plugins --key screenedgeEnabled > "$ETAT/kwin-lueur-bord" || true
fi
kwriteconfig6 --file kwinrc --group Plugins --key screenedgeEnabled false
"$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect screenedge >/dev/null 2>&1 || true

# 4. Remplacement et réglage du panneau.
#    Zoom au survol : valeur de theme.json écrite dans la configuration du dock.
ZOOM="$(python3 "$ICI/../entraille-variables/theme.py" valeur zoom_dock)"
#    Hauteur du panneau : 7 × gridUnit à 100 %. Seule la part des icônes suit taille_dock (en %), pas la marge
#    basse ni la place du nom : les icônes changent ainsi exactement de ce pourcentage.
valeur() { python3 "$ICI/../entraille-variables/theme.py" valeur "$1"; }
TAILLE="$(valeur taille_dock)"
FIXE="($(valeur marge_dock) + $(valeur etiquette_dock))"
HAUTEUR="Math.round($FIXE + (gridUnit * 7 - $FIXE) * $TAILLE \/ 100)"
resultat="$(script "$(sed -e "s/ZOOM_DOCK/$ZOOM/" -e "s/HAUTEUR_DOCK/$HAUTEUR/" "$ICI/remplacer.js")")"
echo "$resultat"
[[ "$resultat" == OK* ]] || exit 1

# 5. Dock sur les autres écrans (dock_ecrans : principal, tous) : panneaux du bas ajoutés ou retirés.
MODE_ECRANS="$(python3 "$ICI/../entraille-variables/theme.py" valeur dock_ecrans)"
script "$(sed -e "s/MODE/\"$MODE_ECRANS\"/" -e "s/ZOOM_DOCK/$ZOOM/" -e "s/HAUTEUR_DOCK/$HAUTEUR/" "$ICI/ecrans.js")"

# Une mise à jour du widget n'est prise en compte qu'au redémarrage de plasmashell.
echo "Si le dock n'a pas changé après une mise à jour : systemctl --user restart plasma-plasmashell"
