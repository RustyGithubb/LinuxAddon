#!/usr/bin/env bash
# Installe le sélecteur de fenêtres Entraille (Alt+Tab) et le choisit dans KWin.
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ID="entraille_alt_tab"
ETAT="${XDG_STATE_HOME:-$HOME/.local/state}/linuxaddon/entraille-alt-tab"
QDBUS="$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)"

# 1. Copie aux valeurs du thème (module entraille-variables).
RENDU="$(mktemp -d)"
trap 'rm -rf "$RENDU"' EXIT
cp -r "$ICI/$ID" "$RENDU/$ID"
python3 "$ICI/../entraille-variables/theme.py" rendre "$RENDU"
if kpackagetool6 --type KWin/WindowSwitcher --show "$ID" >/dev/null 2>&1; then
    kpackagetool6 --type KWin/WindowSwitcher --upgrade "$RENDU/$ID"
else
    kpackagetool6 --type KWin/WindowSwitcher --install "$RENDU/$ID"
fi

# 2. Sélecteur d'origine, sauvegardé une seule fois (vide : clé absente de kwinrc).
if [[ ! -f "$ETAT/origine" ]]; then
    mkdir -p "$ETAT"
    { grep -A20 '^\[TabBox\]$' "${XDG_CONFIG_HOME:-$HOME/.config}/kwinrc" 2>/dev/null || true; } \
        | sed '1d;/^\[/,$d' | sed -n 's/^LayoutName=//p' > "$ETAT/origine"
fi
kwriteconfig6 --file kwinrc --group TabBox --key LayoutName "$ID"
[[ -z "$QDBUS" ]] || "$QDBUS" org.kde.KWin /KWin reconfigure

echo "Alt+Tab Entraille installé."
