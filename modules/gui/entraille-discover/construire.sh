#!/usr/bin/env bash
# Prépare les composants de Discover Entraille, sans droits et sans toucher au système. Usage : construire.sh <dossier de sortie>
# Part de ceux d'entraille-configuration (mêmes lignes, champs, titres, style Kvantum), puis ajoute ce qui est propre à Discover.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SORTIE="$1"
CIBLE="$SORTIE/qml/org/kde"
VARS="$ICI/../entraille-variables/theme.py"

bash "$ICI/../entraille-configuration/construire.sh" "$SORTIE"

mapfile -t adaptes < <(python3 "$ICI/adapter.py" --liste)
for f in "${adaptes[@]}"; do   # encore un lien vers KDE : copié ; déjà adapté : gardé
    if [[ -L "$CIBLE/$f" ]]; then
        cp --remove-destination "$(readlink -f "$CIBLE/$f")" "$CIBLE/$f"
    fi
done
python3 "$ICI/adapter.py" "$CIBLE"
cp "$ICI/ajouts/BoutonsFenetre.qml" "$CIBLE/kirigami/controls/private/"
for f in "${adaptes[@]}" kirigami/controls/private/BoutonsFenetre.qml; do
    python3 "$VARS" rendre "$CIBLE/$f"
done

CONSTRUCTION="$SORTIE/construction-fenetre"
MODULE="$SORTIE/qml/org/entraille/fenetre"
cmake -S "$ICI/greffon" -B "$CONSTRUCTION" -DCMAKE_BUILD_TYPE=Release >&2
cmake --build "$CONSTRUCTION" -j"$(nproc)" >&2
mkdir -p "$MODULE"
cp "$CONSTRUCTION/libentraille_fenetre.so" "$MODULE/"
printf 'module org.entraille.fenetre\nplugin entraille_fenetre\n' > "$MODULE/qmldir"
