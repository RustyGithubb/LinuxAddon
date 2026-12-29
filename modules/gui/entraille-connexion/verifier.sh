#!/bin/sh
# Lancé avant l'écran de connexion de KDE : écrit dans le fichier donné la variable qui lui fait charger l'interface
# Entraille. KDE mis à jour depuis l'installation (programme ou composants différents) : rien n'est écrit, écran de KDE
# tel quel jusqu'à ce que install.sh soit relancé. Un échec de ce script n'empêche pas l'écran de connexion de démarrer.
MODULE=/usr/share/entraille-connexion
PROGRAMME=/usr/libexec/plasma-login-greeter
COMPOSANTS=/usr/lib64/qt6/qml/org/kde/breeze/components/qmldir
rm -f "$1"
if [ "$(cat "$PROGRAMME" "$COMPOSANTS" | sha256sum)" = "$(cat "$MODULE/empreinte")" ]; then
    echo "QML_IMPORT_PATH=$MODULE/qml" > "$1"
fi
