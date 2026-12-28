#!/usr/bin/env bash
# Codecs vidéo : remplace les bibliothèques FFmpeg limitées (EPEL) par la version complète de RPM Fusion.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/codecs-video"
PAQUET=ffmpeg-libs
# Seuls paquets que l'installation a le droit de retirer.
LIMITES="libavcodec-free libavfilter-free libavformat-free libavutil-free libpostproc-free libswresample-free libswscale-free"

if [[ -f /.flatpak-info ]]; then
    echo "À lancer sur l'hôte, pas dans un sandbox Flatpak." >&2
    exit 1
fi

if rpm -q "$PAQUET" >/dev/null 2>&1; then
    echo "$PAQUET est déjà installé."
else
    if ! rpm -q rpmfusion-free-release >/dev/null 2>&1; then
        echo "Le dépôt RPM Fusion (free) est requis : https://rpmfusion.org/Configuration" >&2
        exit 1
    fi

    # Essai à blanc : refuse si autre chose que les paquets limités serait retiré.
    plan="$(sudo env LC_ALL=C dnf install --assumeno --allowerasing "$PAQUET" 2>&1 || true)"
    if ! grep -q '^Transaction Summary' <<< "$plan"; then
        echo "$plan" >&2
        exit 1
    fi
    retires="$(awk '/^(Removing|Installing|Upgrading|Downgrading|Reinstalling)/{r=/^Removing/; next} /^Transaction Summary/{exit} r&&/^ [^ ]/{print $1} /^  replacing /{sub(/-[^-]*-[^-]*$/,"",$2); print $2}' <<< "$plan" | sort -u)"
    for r in $retires; do
        if [[ " $LIMITES " != *" $r "* ]]; then
            echo "Arrêt : dnf voudrait aussi retirer « $r ». Rien n'a été modifié." >&2
            echo "$plan" >&2
            exit 1
        fi
    done

    mkdir -p "$ETAT"
    rpm -qa --qf '%{NAME} %{VERSION}-%{RELEASE}\n' | sort > "$ETAT/avant.txt"
    sudo dnf install -y --allowerasing "$PAQUET"
    rpm -qa --qf '%{NAME} %{VERSION}-%{RELEASE}\n' | sort > "$ETAT/apres.txt"
    comm -23 "$ETAT/avant.txt" "$ETAT/apres.txt" > "$ETAT/retires.txt"
    comm -13 "$ETAT/avant.txt" "$ETAT/apres.txt" > "$ETAT/ajoutes.txt"
    {
        echo; echo "## $(date '+%Y-%m-%d %H:%M') : installation"
        echo; echo "Paquets retirés :"; sed 's/^\([^ ]*\) \(.*\)/- `\1` \2/' "$ETAT/retires.txt"
        echo; echo "Paquets ajoutés :"; sed 's/^\([^ ]*\) \(.*\)/- `\1` \2/' "$ETAT/ajoutes.txt"
    } >> "$ICI/MODIFICATIONS.md"
fi

# Vérifie que la bibliothèque chargée par défaut sait vraiment décoder.
python3 -I - <<'PY'
import ctypes, sys
lib = ctypes.CDLL("libavcodec.so.61")
chercher = lib.avcodec_find_decoder_by_name
chercher.restype, chercher.argtypes = ctypes.c_void_p, [ctypes.c_char_p]
manque = [n for n in ("h264", "hevc") if not chercher(n.encode())]
if manque:
    sys.exit("Décodeurs toujours absents : " + ", ".join(manque))
print("Décodeurs H.264 et HEVC disponibles.")
PY
echo "Redémarre Firefox."
