#!/usr/bin/env bash
# Prépare les fichiers de l'écran de connexion Entraille, sans droits et sans toucher au système.
# Usage : construire.sh <dossier de sortie>
#   maison/          contenu à poser dans /var/lib/plasmalogin (dossier personnel de l'écran de connexion)
#   module/          interface, à poser dans /usr/share/entraille-connexion
#   fond.conf        réglage du fond, à ajouter à /etc/plasmalogin.conf
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GUI="$ICI/.."
SORTIE="$1"
MAISON="$SORTIE/maison"
CIBLE="/var/lib/plasmalogin"
THEME="$GUI/entraille-variables/theme.py"

rm -rf "${SORTIE:?}/maison" "$SORTIE/module" "$SORTIE/fond.conf"
mkdir -p "$MAISON/.config" "$MAISON/.local/share/plasma/desktoptheme" "$MAISON/.local/share/icons" "$MAISON/entraille"

regler() { kwriteconfig6 --file "$MAISON/.config/$1" --group "$2" --key "$3" "$4"; }
lire() { kreadconfig6 --file "$1" --group "$2" --key "$3"; }

# 1. Couleurs, police et icônes. Police : celle du bureau.
cp "$GUI/entraille-couleurs/Entraille.colors" "$MAISON/.config/kdeglobals"
python3 "$THEME" rendre "$MAISON/.config/kdeglobals"
regler kdeglobals General ColorScheme Entraille
for cle in font fixed smallestReadableFont toolBarFont menuFont; do
    valeur="$(lire kdeglobals General "$cle")"
    [[ -z "$valeur" ]] || regler kdeglobals General "$cle" "$valeur"
done
regler kdeglobals Icons Theme breeze-dark   # livré avec KDE : lisible par l'écran de connexion

# 2. Thème Plasma (champ, boutons, menus) : mêmes fichiers que entraille-plasma.
PLASMA="$MAISON/.local/share/plasma/desktoptheme/Entraille"
cp -r "$GUI/entraille-plasma/Entraille" "$PLASMA"
python3 "$GUI/entraille-plasma/generer.py" "$PLASMA" >/dev/null
python3 "$THEME" rendre "$PLASMA/plasmarc"
regler plasmarc Theme name Entraille

# 3. Curseur du bureau, copié : l'écran de connexion ne peut pas lire le dossier personnel.
curseur="$(lire kcminputrc Mouse cursorTheme)"
if [[ -n "$curseur" ]]; then
    regler kcminputrc Mouse cursorTheme "$curseur"
    taille="$(lire kcminputrc Mouse cursorSize)"
    [[ -z "$taille" ]] || regler kcminputrc Mouse cursorSize "$taille"
    source="${XDG_DATA_HOME:-$HOME/.local/share}/icons/$curseur"
    [[ ! -d "$source" ]] || cp -rL "$source" "$MAISON/.local/share/icons/$curseur"
fi

# 4. Fond d'écran du bureau, copié pour la même raison. Aucun trouvé : celui de l'écran de connexion est gardé.
: > "$SORTIE/fond.conf"
copie=""
fond="$(bash "$GUI/entraille-variables/qml/fond-ecran.sh")"
if [[ -f "$fond" ]]; then
    copie="entraille/fond.${fond##*.}"
    cp -L "$fond" "$MAISON/$copie"
    cat > "$SORTIE/fond.conf" <<CONF
[Greeter]
WallpaperPlugin=org.kde.image

[Greeter][Wallpaper][org.kde.image][General]
Image=file://$CIBLE/$copie
PreviewImage=file://$CIBLE/$copie
CONF
fi

# 5. Interface : l'écran de verrouillage Entraille, chargé par le programme de connexion de KDE à la place de son horloge.
#    Les autres composants sont des liens vers ceux de KDE.
SYSTEME="/usr/lib64/qt6/qml/org/kde/breeze/components"
MODULE="$SORTIE/module"
COMPOSANTS="$MODULE/qml/org/kde/breeze/components"
mkdir -p "$COMPOSANTS/entraille"
for f in "$SYSTEME"/*; do
    case "${f##*/}" in
        qmldir) grep -v '^prefer ' "$f" > "$COMPOSANTS/qmldir" ;;   # sinon les versions intégrées passent avant
        Clock.qml) ln -s "$f" "$COMPOSANTS/ClockKDE.qml" ;;
        *) ln -s "$f" "$COMPOSANTS/${f##*/}" ;;
    esac
done
cp "$ICI/qml/Clock.qml" "$COMPOSANTS/Clock.qml"
E="$COMPOSANTS/entraille"
cp "$GUI/entraille-verrouillage/lockscreen/LockScreenUi.qml" "$GUI/entraille-variables/qml/Ressort.qml" "$ICI/qml/Connexion.qml" "$E/"
VERROU="/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen"
cp "$VERROU/PasswordSync.qml" "$VERROU/qmldir" "$E/"
python3 "$ICI/adapter.py" "$E/LockScreenUi.qml"
python3 "$THEME" rendre "$E/LockScreenUi.qml"
sed -i "s|@FOND@|${copie:+file://$CIBLE/$copie}|" "$E/Connexion.qml"
cat /usr/libexec/plasma-login-greeter "$SYSTEME/qmldir" | sha256sum > "$MODULE/empreinte"
chmod -R u=rwX,go=rX "$MAISON" "$MODULE"
