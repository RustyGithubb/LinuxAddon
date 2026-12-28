#!/usr/bin/env bash
# Codecs vidéo : remet les bibliothèques FFmpeg d'EPEL à la place de celles de RPM Fusion.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/codecs-video"

if [[ -f /.flatpak-info ]]; then
    echo "À lancer sur l'hôte, pas dans un sandbox Flatpak." >&2
    exit 1
fi
if [[ ! -s "$ETAT/retires.txt" ]]; then
    echo "Aucune sauvegarde : rien à restaurer."
    exit 0
fi

# Sans -y : dnf montre l'échange et demande confirmation.
mapfile -t origine < <(cut -d' ' -f1 "$ETAT/retires.txt")
sudo dnf install --allowerasing "${origine[@]}"
# Dépendances ajoutées par l'installation et encore présentes (jamais gpg-pubkey : ce nom désigne toutes les clés).
mapfile -t reste < <(cut -d' ' -f1 "$ETAT/ajoutes.txt" | grep -vx gpg-pubkey | while read -r n; do rpm -q "$n" >/dev/null 2>&1 && echo "$n"; done || true)
if [[ "${#reste[@]}" -gt 0 ]]; then sudo dnf remove "${reste[@]}"; fi

printf '\n## %s : désinstallation\n\nBibliothèques d'"'"'origine remises, paquets ajoutés retirés.\n' "$(date '+%Y-%m-%d %H:%M')" >> "$ICI/MODIFICATIONS.md"
rm -rf "$ETAT"
echo "Redémarre Firefox."
