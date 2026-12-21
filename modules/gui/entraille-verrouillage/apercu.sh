#!/usr/bin/env bash
# Aperçu sans verrouiller la session : écran de verrouillage Entraille en mode test de KDE, sous un
# autre identifiant (rien n'est installé). Ferme-le en tapant ton mot de passe.
# Option : CAPTURE=fichier.png → se capture lui-même (repos puis champ affiché) ; le mode test de KDE
# ne se ferme pas seul : le lancer avec « timeout 12 ».
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
PAQUET="$TMP/plasma/shells/org.entraille.verrouillage"
bash "$ICI/construire.sh" "$PAQUET" org.entraille.verrouillage

if [[ -n "${CAPTURE:-}" ]]; then
    python3 - "$PAQUET/contents/lockscreen/LockScreenUi.qml" "$CAPTURE" <<'PY'
import sys
p, sortie = sys.argv[1], sys.argv[2]
base = sortie[:-4] if sortie.endswith(".png") else sortie
s = open(p).read()
code = f'''property Item fenetre: root
        Timer {{
            interval: 2500; running: true
            onTriggered: lockScreenRoot.fenetre.grabToImage(r => {{ r.saveToFile("{base}-repos.png"); lockScreenRoot.uiVisible = true; suite.start(); }})
        }}
        Timer {{
            id: suite; interval: 1500
            onTriggered: lockScreenRoot.fenetre.grabToImage(r => {{ r.saveToFile("{base}-champ.png"); Qt.quit(); }})
        }}'''
s = s.replace("// APERCU", code)
open(p, "w").write(s)
PY
fi

XDG_DATA_DIRS="$TMP:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" \
    /usr/libexec/kscreenlocker_greet --testing --shell org.entraille.verrouillage
