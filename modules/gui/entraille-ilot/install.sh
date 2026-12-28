#!/usr/bin/env bash
# Installe l'îlot Entraille et remplace la barre du haut par lui.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ID="org.entraille.ilot"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-ilot"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] || { echo "qdbus introuvable (paquet qt6-qttools)." >&2; exit 1; }
script() { "$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }

# 1. Installe ou met à jour le widget (« --show » ne signale pas un widget absent : on teste son dossier).
# Copie aux valeurs du thème (module entraille-variables), installée à la place des sources.
RENDU="$(mktemp -d)"
trap 'rm -rf "$RENDU"' EXIT
cp -r "$ICI/$ID" "$RENDU/$ID"
# Fichiers partagés du thème (entraille-variables) : recherche du fond d'écran (matière « aquarelle »).
mkdir -p "$RENDU/$ID/contents/code"
cp "$ICI/../entraille-variables/qml/fond-ecran.sh" "$RENDU/$ID/contents/code/"
# Ressort commun du thème (hauteur et arrondi de l'îlot).
cp "$ICI/../entraille-variables/qml/"{Ressort,Texte}.qml "$RENDU/$ID/contents/ui/"
python3 "$ICI/../entraille-variables/theme.py" rendre "$RENDU"
if [[ -d "${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/$ID" ]]; then
    kpackagetool6 --type Plasma/Applet --upgrade "$RENDU/$ID"
else
    kpackagetool6 --type Plasma/Applet --install "$RENDU/$ID"
fi

# 2. Barre du haut → îlot ; état d'origine sauvegardé une seule fois.
etat="$(script "$(cat "$ICI/remplacer.js")")"
if [[ "$etat" == ERREUR* ]]; then
    echo "$etat" >&2
    exit 1
fi
if [[ "$etat" != \{* ]]; then
    echo "Réponse inattendue de Plasma, état de la barre non sauvegardé : $etat" >&2
    exit 1
fi
if [[ ! -f "$ETAT/barre.json" ]]; then
    mkdir -p "$ETAT"
    echo "$etat" > "$ETAT/barre.json"
fi

# 2 bis. Pilule sur les autres écrans (ilot_ecrans : principal, tous, curseur) : barres du haut ajoutées
#        ou retirées (ecrans.js) ; script KWin de l'écran du curseur actif hors « principal ».
MODE_ECRANS="$(python3 "$ICI/../entraille-variables/theme.py" valeur ilot_ecrans)"
script "$(sed "s/MODE/\"$MODE_ECRANS\"/" "$ICI/ecrans.js")"
ECRAN="entraille_ilot_ecran"
if [[ -d "${XDG_DATA_HOME:-$HOME/.local/share}/kwin/scripts/$ECRAN" ]]; then
    kpackagetool6 --type KWin/Script --upgrade "$ICI/$ECRAN" >/dev/null
else
    kpackagetool6 --type KWin/Script --install "$ICI/$ECRAN" >/dev/null
fi
"$QDBUS" org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript "$ECRAN" >/dev/null 2>&1 || true
if [[ "$MODE_ECRANS" == principal ]]; then
    kwriteconfig6 --file kwinrc --group Plugins --key "${ECRAN}Enabled" false
else
    kwriteconfig6 --file kwinrc --group Plugins --key "${ECRAN}Enabled" true
fi

# 2 ter. Fenêtres agrandies posées sous la barre, qui ne réserve plus de place (les flottantes passent derrière).
HAUT="entraille_ilot_haut"
if [[ -d "${XDG_DATA_HOME:-$HOME/.local/share}/kwin/scripts/$HAUT" ]]; then
    kpackagetool6 --type KWin/Script --upgrade "$ICI/$HAUT" >/dev/null
else
    kpackagetool6 --type KWin/Script --install "$ICI/$HAUT" >/dev/null
fi
kwriteconfig6 --file kwinrc --group Plugins --key "${HAUT}Enabled" true
"$QDBUS" org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript "$HAUT" >/dev/null 2>&1 || true

# 3. Script KWin qui masque les bulles de KDE (volume, luminosité…), remplacées par l'îlot.
OSD="entraille_ilot_osd"
if [[ -d "${XDG_DATA_HOME:-$HOME/.local/share}/kwin/scripts/$OSD" ]]; then
    kpackagetool6 --type KWin/Script --upgrade "$ICI/$OSD"
else
    kpackagetool6 --type KWin/Script --install "$ICI/$OSD"
fi
kwriteconfig6 --file kwinrc --group Plugins --key "${OSD}Enabled" true
# Un script déjà chargé ne relit pas son code : déchargé, puis rechargé par « reconfigure ».
"$QDBUS" org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript "$OSD" >/dev/null 2>&1 || true
"$QDBUS" org.kde.KWin /KWin reconfigure

# 4. Bulles de notification de KDE (invisibles), position de theme.json (en haut au centre) ; valeur
#    d'origine sauvegardée.
mkdir -p "$ETAT"
if [[ ! -f "$ETAT/popupposition" ]]; then
    kreadconfig6 --file plasmanotifyrc --group Notifications --key PopupPosition > "$ETAT/popupposition"
fi
kwriteconfig6 --file plasmanotifyrc --group Notifications --key PopupPosition "$(python3 "$ICI/../entraille-variables/theme.py" valeur position_notifs)"
# Compte à rebours de ces bulles coupé : animé même invisible, il faisait redessiner l'écran pendant toute
# la notification. L'expiration elle-même ne change pas.
if [[ ! -f "$ETAT/showpopuptimeout" ]]; then
    kreadconfig6 --file plasmanotifyrc --group Notifications --key ShowPopupTimeout > "$ETAT/showpopuptimeout"
fi
kwriteconfig6 --notify --file plasmanotifyrc --group Notifications --key ShowPopupTimeout --type bool false

echo "Îlot Entraille installé. Redémarre Plasma : systemctl --user restart plasma-plasmashell"
