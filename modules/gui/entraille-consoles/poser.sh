#!/usr/bin/env bash
# Partie root de install.sh / uninstall.sh. Usage : poser.sh installer <palette> | retirer
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PALETTE=/etc/entraille-consoles.vtrgb
UNITE=/etc/systemd/system/entraille-consoles.service

case "${1:-}" in
installer)
    install -m 644 "$2" "$PALETTE"
    install -m 644 "$ICI/entraille-consoles.service" "$UNITE"
    restorecon "$PALETTE" "$UNITE" 2>/dev/null || true
    systemctl daemon-reload
    systemctl enable --quiet entraille-consoles.service
    systemctl restart entraille-consoles.service
    ;;
retirer)
    if [[ -e "$UNITE" ]]; then
        systemctl disable --quiet entraille-consoles.service
        rm -f "$UNITE" "$PALETTE"
        systemctl daemon-reload
        setvtrgb vga -C /dev/tty1 || true   # palette d'origine du noyau
    fi
    ;;
*)
    echo "Usage : poser.sh installer <palette> | retirer" >&2
    exit 2
    ;;
esac
