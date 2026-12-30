#!/usr/bin/env bash
# Prépare les composants du Moniteur du système Entraille, sans droits et sans toucher au système. Usage : construire.sh <dossier de sortie>
# Part de ceux d'entraille-discover (même fenêtre, même colonne, mêmes cartes), puis ajoute graphiques et tableaux.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SORTIE="$1"
SYSTEME="/usr/lib64/qt6/qml/org/kde"
CIBLE="$SORTIE/qml/org/kde"
VARS="$ICI/../entraille-variables/theme.py"

bash "$ICI/../entraille-discover/construire.sh" "$SORTIE"

cp -rs "$SYSTEME/ksysguard" "$CIBLE/"
mapfile -t adaptes < <(python3 "$ICI/adapter.py" --liste)
for f in "${adaptes[@]}"; do   # encore un lien vers KDE : copié ; déjà adapté : gardé
    if [[ -L "$CIBLE/$f" ]]; then
        cp --remove-destination "$(readlink -f "$CIBLE/$f")" "$CIBLE/$f"
    fi
done
python3 "$ICI/adapter.py" "$CIBLE"
[[ -f "$SYSTEME/desktop/HorizontalHeaderView.qml" ]] || { echo "desktop/HorizontalHeaderView.qml n'existe plus dans KDE." >&2; exit 1; }
cp --remove-destination "$ICI/composants/desktop/HorizontalHeaderView.qml" "$CIBLE/desktop/HorizontalHeaderView.qml"
for f in "${adaptes[@]}" desktop/HorizontalHeaderView.qml; do
    python3 "$VARS" rendre "$CIBLE/$f"
done
for d in page table; do   # « prefer » : sinon les versions intégrées aux programmes passent avant
    grep -v '^prefer ' "$CIBLE/ksysguard/$d/qmldir" > "$CIBLE/ksysguard/$d/qmldir.neuf"
    mv -f "$CIBLE/ksysguard/$d/qmldir.neuf" "$CIBLE/ksysguard/$d/qmldir"
done
cp "$ICI/ajouts/Teintes.qml" "$CIBLE/ksysguard/page/"
python3 "$VARS" rendre "$CIBLE/ksysguard/page/Teintes.qml"
printf '\nTeintes 254.0 Teintes.qml\n' >> "$CIBLE/ksysguard/page/qmldir"
