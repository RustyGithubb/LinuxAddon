#!/usr/bin/env bash
# Prépare le thème Plymouth Entraille, sans droits. Usage : construire.sh <dossier de sortie>
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
rm -rf "${1:?}/entraille"
mkdir -p "$1"
cp -r "$ICI/theme" "$1/entraille"
python3 -I - "$ICI/../entraille-variables" "$1/entraille" <<'PY'
import struct, sys, zlib
sys.path.insert(0, sys.argv[1])
import theme
v, sortie = theme.charger(), sys.argv[2]
rvb = lambda cle: [int(v[cle][i:i + 2], 16) for i in (1, 3, 5)]

def png(nom, l, h, pixel):
    lignes = b"".join(b"\0" + b"".join(bytes(pixel(x + .5, y + .5)) for x in range(l)) for y in range(h))
    bloc = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    with open(f"{sortie}/{nom}", "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + bloc(b"IHDR", struct.pack(">IIBBBBB", l, h, 8, 6, 0, 0, 0))
                + bloc(b"IDAT", zlib.compress(lignes, 9)) + bloc(b"IEND", b""))

# Pilule (290 × 34, dessinée au double) : contour clair, intérieur noir. Couvertures calculées par la distance au bord.
borner = lambda n: max(0.0, min(1.0, n))
def pilule(x, y, l=580, h=68, trait=2, alpha=0.22):
    r = h / 2
    d = r - ((max(r - x, x - (l - r), 0)) ** 2 + (y - r) ** 2) ** .5   # distance au bord, vers l'intérieur
    a = borner(d + .5) * (1 - borner(d - trait + .5)) * alpha
    return [*rvb("texte"), round(255 * a)]
png("pilule.png", 580, 68, pilule)
png("rond.png", 40, 40, lambda x, y: [*rvb("texte"), round(255 * borner(20 - ((x - 20) ** 2 + (y - 20) ** 2) ** .5))])

p = f"{sortie}/entraille.script"
s = open(p).read().replace("@@texte@@", ", ".join(f"{c / 255:.3f}" for c in rvb("texte")))
assert "@@" not in s, "variable non remplacée"
open(p, "w").write(s)
PY
