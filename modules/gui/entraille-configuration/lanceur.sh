#!/usr/bin/env bash
# entraille-configuration : lance la Configuration du système ou Infos sur le système avec les composants Entraille.
# Copié dans ~/.local/bin/systemsettings et ~/.local/bin/kinfocenter (même programme de KDE), qui passe avant /usr/bin (menu, KRunner, boutons « Configurer » de Plasma).
# Si KDE ou Qt a changé depuis l'installation, l'appli s'ouvre avec son aspect d'origine : relancer install.sh.
DOSSIER="${XDG_DATA_HOME:-$HOME/.local/share}/linuxaddon/entraille-configuration"
KDE="/usr/lib64/qt6/qml/org/kde"

empreinte() {   # nom, taille et date des composants de KDE, version de Qt, programme
    {
        find "$KDE/desktop" "$KDE/kirigami" "$KDE/kcmutils" -type f -printf '%p %s %T@\n' | LC_ALL=C sort
        readlink -f /usr/lib64/libQt6Quick.so.6
        stat -c '%s %Y' /usr/bin/systemsettings
    } 2>/dev/null | sha256sum | cut -d' ' -f1
}

if [[ "${1:-}" == "--empreinte-entraille" ]]; then
    empreinte
    exit
fi
if [[ -f "$DOSSIER/empreinte" && "$(empreinte)" == "$(< "$DOSSIER/empreinte")" ]]; then
    export QML_IMPORT_PATH="$DOSSIER/qml"   # retiré par le greffon une fois lu : les applis lancées d'ici n'en héritent pas
else
    echo "entraille-configuration : KDE a changé, aspect d'origine. Relancer install.sh du module." >&2
fi
case "${0##*/}" in
    kinfocenter) exec /usr/bin/kinfocenter "$@" ;;
    *) exec /usr/bin/systemsettings "$@" ;;
esac
