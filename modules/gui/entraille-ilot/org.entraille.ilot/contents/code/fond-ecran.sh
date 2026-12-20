#!/bin/bash
# Chemin de l'image du fond d'écran Plasma en cours (pour le fond flouté de la barre longue de l'îlot).
# Fond d'écran choisi (Image= du bureau), sinon celui du thème global ; un paquet de fond d'écran
# (dossier) donne sa plus grande image.
f="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
i=$(grep -m1 "^Image=" "$f" 2>/dev/null | cut -d= -f2-)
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
