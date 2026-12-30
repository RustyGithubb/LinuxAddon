#!/usr/bin/env bash
# Compile Visceral Settings et l'ajoute au menu des applications (sans sudo).
# Nécessite Rust (cargo) sur la machine : la compilation doit se faire sur l'hôte, pas dans un sandbox Flatpak
# (bibliothèques système différentes).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$HOME/.local/bin/visceral-settings"
ICONE="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/256x256/apps/visceral-settings.png"
LANCEUR="${XDG_DATA_HOME:-$HOME/.local/share}/applications/visceral-settings.desktop"

CARGO="$(command -v cargo || echo "$HOME/.cargo/bin/cargo")"
[[ -x "$CARGO" ]] || { echo "cargo introuvable : installe Rust (https://rustup.rs, sans sudo)." >&2; exit 1; }

"$CARGO" build --release --manifest-path "$ICI/Cargo.toml"

install -Dm755 "$ICI/target/release/visceral-settings" "$BIN"
install -Dm644 "$ICI/assets/logo.png" "$ICONE"
mkdir -p "$(dirname "$LANCEUR")"
cat > "$LANCEUR" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Visceral Settings
Comment=Réglages du thème Entraille
Exec=$BIN
Icon=visceral-settings
Categories=Settings;DesktopSettings;
StartupWMClass=VisceralSettings
DESKTOP
update-desktop-database "$(dirname "$LANCEUR")" >/dev/null 2>&1 || true
# Plasma garde les icônes en mémoire : sans ce signal, le dock montrerait l'ancien logo jusqu'à la prochaine session.
gtk-update-icon-cache -q -t "${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor" >/dev/null 2>&1 || true
dbus-send --session --type=signal /KIconLoader org.kde.KIconLoader.iconChanged int32:0 >/dev/null 2>&1 || true
kbuildsycoca6 >/dev/null 2>&1 || true
echo "Visceral Settings installé ($BIN)."
