#!/usr/bin/env bash
# Prépare les composants de la Configuration du système Entraille, sans droits et sans toucher au système.
# Usage : construire.sh <dossier de sortie>
#   qml/                      à donner à systemsettings par QML_IMPORT_PATH
#   EntrailleConfiguration/   style Kvantum de cette appli : celui d'entraille-kvantum, boutons plus petits
# Tout est lien vers les composants de KDE, sauf les fichiers remplacés (composants/) ou adaptés (adapter.py).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SORTIE="$1"
SYSTEME="/usr/lib64/qt6/qml/org/kde"
CIBLE="$SORTIE/qml/org/kde"

STYLE="$SORTIE/EntrailleConfiguration"

rm -rf "${SORTIE:?}/qml" "$STYLE"
mkdir -p "$CIBLE"
cp -rs "$SYSTEME/desktop" "$SYSTEME/kirigami" "$SYSTEME/kcmutils" "$CIBLE/"

mapfile -t adaptes < <(python3 "$ICI/adapter.py" --liste)
mapfile -t remplaces < <(cd "$ICI/composants" && find . -name '*.qml' -printf '%P\n')
for f in "${adaptes[@]}"; do cp --remove-destination "$SYSTEME/$f" "$CIBLE/$f"; done
for f in "${remplaces[@]}"; do
    [[ -f "$SYSTEME/$f" ]] || { echo "$f n'existe plus dans KDE." >&2; exit 1; }
    cp --remove-destination "$ICI/composants/$f" "$CIBLE/$f"
done
python3 "$ICI/adapter.py" "$CIBLE"
# Composants en plus, déclarés dans le module de KDE de leur dossier.
mapfile -t ajouts < <(cd "$ICI/ajouts" && find . -name '*.qml' -printf '%P\n')
for f in "${ajouts[@]}"; do
    cp "$ICI/ajouts/$f" "$CIBLE/$f"
    python3 "$ICI/../entraille-variables/theme.py" rendre "$CIBLE/$f"
done
for f in "${adaptes[@]}" "${remplaces[@]}"; do
    python3 "$ICI/../entraille-variables/theme.py" rendre "$CIBLE/$f"
    d="$(dirname "$f")"
    while [[ ! -f "$CIBLE/$d/qmldir" ]]; do d="$(dirname "$d")"; done   # dossier privé déclaré par son parent
    # « prefer » : sinon les versions intégrées aux programmes passent avant
    grep -v '^prefer ' "$CIBLE/$d/qmldir" > "$CIBLE/$d/qmldir.neuf"
    mv -f "$CIBLE/$d/qmldir.neuf" "$CIBLE/$d/qmldir"
done

for f in "${ajouts[@]}"; do
    n="$(basename "$f" .qml)"
    printf '\n%s 1.0 %s.qml\n' "$n" "$n" >> "$CIBLE/$(dirname "$f")/qmldir"
done

# Greffon des boutons flottants, compilé dans <sortie>/construction (gardé pour aller plus vite la fois suivante).
CONSTRUCTION="$SORTIE/construction"
mkdir -p "$CONSTRUCTION" "$SORTIE/qml/org/entraille/configuration"
cp "$ICI/greffon/theme.h.in" "$CONSTRUCTION/theme.h.neuf"
python3 "$ICI/../entraille-variables/theme.py" rendre "$CONSTRUCTION/theme.h.neuf"
cmp -s "$CONSTRUCTION/theme.h.neuf" "$CONSTRUCTION/theme.h" || cp "$CONSTRUCTION/theme.h.neuf" "$CONSTRUCTION/theme.h"
cmake -S "$ICI/greffon" -B "$CONSTRUCTION" -DCMAKE_BUILD_TYPE=Release >&2
cmake --build "$CONSTRUCTION" -j"$(nproc)" >&2
cp "$CONSTRUCTION/libentraille_configuration.so" "$SORTIE/qml/org/entraille/configuration/"
printf 'module org.entraille.configuration\nplugin entraille_configuration\n' > "$SORTIE/qml/org/entraille/configuration/qmldir"

KV="$ICI/../entraille-kvantum"
mkdir -p "$STYLE"
cp "$KV/Entraille/Entraille.kvconfig" "$STYLE/EntrailleConfiguration.kvconfig"
cp "$KV/Entraille/Entraille.svg" "$STYLE/EntrailleConfiguration.svg"
python3 "$KV/generer.py" "$STYLE/EntrailleConfiguration.svg" >/dev/null
python3 "$ICI/adapter.py" --cases "$STYLE/EntrailleConfiguration.svg"
python3 "$ICI/../entraille-variables/theme.py" rendre "$STYLE"
# Boutons et listes déroulantes : hauteur du texte et marges minimales.
kwriteconfig6 --file "$STYLE/EntrailleConfiguration.kvconfig" --group PanelButtonCommand --key min_height ""
for bord in top bottom; do
    kwriteconfig6 --file "$STYLE/EntrailleConfiguration.kvconfig" --group PanelButtonCommand --key "text.margin.$bord" 0
done
