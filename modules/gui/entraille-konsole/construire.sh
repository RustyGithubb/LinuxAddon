#!/usr/bin/env bash
# Compile le greffon Konsole aux valeurs du thème. Usage : construire.sh <dossier de construction>
# Affiche le chemin du greffon compilé.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SORTIE="$1"
# Konsole n'accepte que les greffons de sa version (« 26.08 » pour 26.08.1).
VERSION="$(rpm -q --qf '%{VERSION}' konsole | cut -d. -f1,2)"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+$ ]] || { echo "Version de Konsole introuvable : $VERSION" >&2; exit 1; }

mkdir -p "$SORTIE"
cp "$ICI/greffon/theme.h.in" "$SORTIE/theme.h.neuf"
python3 "$ICI/../entraille-variables/theme.py" rendre "$SORTIE/theme.h.neuf"
cmp -s "$SORTIE/theme.h.neuf" "$SORTIE/theme.h" || cp "$SORTIE/theme.h.neuf" "$SORTIE/theme.h"
cmake -S "$ICI/greffon" -B "$SORTIE" -DCMAKE_BUILD_TYPE=Release -DVERSION_KONSOLE="$VERSION" >&2
cmake --build "$SORTIE" -j"$(nproc)" >&2
echo "$SORTIE/entraille_konsole.so"
