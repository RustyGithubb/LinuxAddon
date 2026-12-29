#!/usr/bin/env bash
# Aperçu sans installer ni quitter la session : écran de déconnexion Entraille dans le mode fenêtré de KDE.
# Les actions sont neutralisées : chaque bouton, et la fin du compte à rebours, ferme seulement l'aperçu.
# Usage : apercu.sh [tout|eteindre|redemarrer|deconnexion]
# Option : CAPTURE=fichier.png → se capture (sans le flou de KWin) puis se ferme.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
case "${1:-tout}" in
    tout) TYPE=Default ;; eteindre) TYPE=Halt ;; redemarrer) TYPE=Reboot ;; deconnexion) TYPE=None ;;
    *) echo "Usage : apercu.sh [tout|eteindre|redemarrer|deconnexion]" >&2; exit 1 ;;
esac
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
ID=org.entraille.deconnexion.apercu
PAQUET="$TMP/plasma/look-and-feel/$ID"
bash "$ICI/construire.sh" "$PAQUET"
sed -i "s/\"Id\": \"org.entraille.deconnexion\"/\"Id\": \"$ID\"/" "$PAQUET/metadata.json"

python3 - "$PAQUET/contents/logout/Logout.qml" "$TYPE" "${CAPTURE:-}" <<'PY'
import sys
p, type_, capture = sys.argv[1:]
s = open(p).read()
for avant, apres in (("readonly property bool apercu: false", "readonly property bool apercu: true"),
                     ("readonly property int type: sdtype", f"readonly property int type: ShutdownType.ShutdownType{type_}")):
    if s.count(avant) != 1:
        raise SystemExit(f"Aperçu refusé : « {avant} » introuvable (les actions ne seraient pas neutralisées).")
    s = s.replace(avant, apres)
if capture:
    s = s.replace("// CAPTURE", f'''Timer {{ interval: 2000; running: true
        onTriggered: root.grabToImage(r => {{ r.saveToFile("{capture}"); root.cancelRequested(); }}) }}''')
open(p, "w").write(s)
PY

XDG_DATA_DIRS="$TMP:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" \
    timeout 60 /usr/libexec/ksmserver-logout-greeter --windowed --lookandfeel "$ID"
