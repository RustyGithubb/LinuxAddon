#!/usr/bin/env bash
# Construit dans DOSSIER une copie du bureau Plasma du système dont seul lockscreen/LockScreenUi.qml
# est remplacé par celui d'Entraille (aux valeurs du thème). KDE refuse les liens vers /usr
# (« Path traversal ») : copie réelle.
# Usage : construire.sh DOSSIER [ID]   (ID : autre identifiant du paquet, pour l'aperçu)
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SYSTEME="/usr/share/plasma/shells/org.kde.plasma.desktop"
DOSSIER="${1:?dossier}"
ID="${2:-}"

[[ -f "$SYSTEME/contents/lockscreen/LockScreenUi.qml" ]] || { echo "Bureau Plasma introuvable ($SYSTEME)." >&2; exit 1; }

empreinte() { (cd "$1" && find . -type f -printf '%P %s %T@\n' | sort | sha1sum | cut -d' ' -f1); }
[[ "${1:-}" == --empreinte ]] && { empreinte "$SYSTEME"; exit 0; }

NOUVEAU="$DOSSIER.nouveau"
rm -rf "$NOUVEAU"
mkdir -p "$(dirname "$DOSSIER")"
cp -r "$SYSTEME" "$NOUVEAU"
cp "$ICI/lockscreen/LockScreenUi.qml" "$NOUVEAU/contents/lockscreen/LockScreenUi.qml"
cp "$ICI/../entraille-variables/qml/Ressort.qml" "$NOUVEAU/contents/lockscreen/Ressort.qml"
python3 "$ICI/../entraille-variables/theme.py" rendre "$NOUVEAU/contents/lockscreen/LockScreenUi.qml"
if [[ -n "$ID" ]]; then
    python3 - "$NOUVEAU/metadata.json" "$ID" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
d["KPlugin"]["Id"] = sys.argv[2]
json.dump(d, open(sys.argv[1], "w"), indent=4)
PY
fi
# Empreinte du paquet du système : le service de connexion reconstruit s'il a changé.
empreinte "$SYSTEME" > "$NOUVEAU/.entraille-verrouillage"
rm -rf "$DOSSIER"
mv "$NOUVEAU" "$DOSSIER"
