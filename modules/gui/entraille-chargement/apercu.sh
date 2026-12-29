#!/usr/bin/env bash
# Aperçu sans installer ni fermer la session : écran de chargement en mode test de KDE, qui déroule les étapes
# puis se ferme (15 s au plus).
set -euo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
ID=org.entraille.chargement
bash "$ICI/construire.sh" "$TMP/plasma/look-and-feel/$ID"
# Dossier utilisateur masqué : une version déjà installée ne prend pas le pas sur celle du dépôt.
XDG_DATA_HOME="$TMP" timeout 15 ksplashqml --test --nofork "$ID" || true
