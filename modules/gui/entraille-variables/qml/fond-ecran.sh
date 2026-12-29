#!/usr/bin/env bash
# Chemin de l'image du fond d'écran Plasma en cours (matière « aquarelle » : îlot, Matiere.qml).
# Argument facultatif : numéro d'écran de Plasma (`Plasmoid.containment.screen`) → fond du bureau de cet
# écran pour l'activité en cours. Sans argument, ou bureau sans image : premier fond trouvé, sinon celui du
# thème global ; un paquet de fond d'écran (dossier) donne sa plus grande image.
# Pas de « set -e » : chaque recherche peut échouer, la suivante prend le relais ; rien trouvé = rien affiché.
f="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
i=""
if [[ "${1:-}" =~ ^[0-9]+$ ]]; then
    activite=$(kreadconfig6 --file kactivitymanagerdrc --group activities-current --key current 2>/dev/null)
    [ -z "$activite" ] && activite=$(kreadconfig6 --file kactivitymanagerdrc --group main --key currentActivity 2>/dev/null)
    # Bureaux (location=0) de l'écran demandé ; celui de l'activité en cours d'abord.
    i=$(awk -v ecran="$1" -v activite="$activite" '
        /^\[Containments\]\[[0-9]+\]$/ { split($0, t, /[][]/); n = t[4]; sec = "c"; next }
        /^\[Containments\]\[[0-9]+\]\[Wallpaper\]\[org.kde.image\]\[General\]$/ { split($0, t, /[][]/); n = t[4]; sec = "w"; next }
        /^\[/ { sec = ""; next }
        sec == "c" && /^lastScreen=/ { ec[n] = substr($0, 12) }
        sec == "c" && /^location=/ { lo[n] = substr($0, 10) }
        sec == "c" && /^activityId=/ { ac[n] = substr($0, 12) }
        sec == "w" && /^Image=/ { im[n] = substr($0, 7) }
        END {
            for (k in ec) if (ec[k] == ecran && lo[k] == "0" && im[k] != "") {
                if (activite != "" && ac[k] == activite) { print im[k]; exit }
                if (secours == "") secours = im[k]
            }
            if (secours != "") print secours
        }' "$f" 2>/dev/null)
fi
[ -z "$i" ] && i=$(grep -m1 "^Image=" "$f" 2>/dev/null | cut -d= -f2-)
if [ -z "$i" ]; then
    l=$(kreadconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage)
    for d in "$HOME/.local/share/plasma/look-and-feel/$l" "/usr/share/plasma/look-and-feel/$l"; do
        if [ -f "$d/contents/defaults" ]; then
            i=$(kreadconfig6 --file "$d/contents/defaults" --group Wallpaper --key Image)
            break
        fi
    done
fi
i=${i#file://}
case "$i" in
    /*) ;;
    *) for d in "$HOME/.local/share/wallpapers/$i" "/usr/share/wallpapers/$i"; do
           if [ -e "$d" ]; then i=$d; break; fi
       done ;;
esac
if [ -d "$i" ]; then
    i="$i/contents/images/$(ls "$i/contents/images" | sort -t x -k1,1n | tail -1)"
fi
[ -f "$i" ] && echo "$i"
