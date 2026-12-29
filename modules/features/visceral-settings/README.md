# visceral-settings

**Visceral Settings** : application de réglage du thème Entraille (Rust, egui 0.37). Structure et DA reprises
de la console NAS et de WorkTable (thème, barre de titre intégrée et « Fusionner avec le système », pastille
liquide, panneau superposé, textes FR/EN `t!`).

## État
- v1 terminée (5 étapes) :
  - pilule à 5 onglets (Général, Pilule, Dock, Spotlight, Écrans) et pilule ⚙️ (réglages de l'app : langue,
    thème, « Fusionner avec le système », matière, polices, animations) ;
  - `matiere.rs` (règle 13 du gardien-da, référence pour les autres apps egui) : fond de toute la fenêtre en
    opaque, transparent, verre (flou de KWin par la propriété X11 `_KDE_NET_WM_BLUR_BEHIND_REGION` ; acrylique
    de DWM sous Windows 11) ou aquarelle (fond d'écran lu, flouté et saturé par l'app), teinte réglable, option
    « Suivre la matière Entraille » (lecture seule de `~/.config/entraille/theme.json`, la teinte reste celle
    de l'app) ; autonome : rien d'extérieur à l'app n'est requis ;
  - `store.rs` : lit `../../gui/entraille-variables/theme.json` (référence) et
    `~/.config/entraille/theme.json` (utilisateur) ; écriture atomique des seules valeurs différentes de la
    référence ;
  - `schema.rs` : tous les réglages de PARAMETRES.md, rangés par onglet et section. Les valeurs encore en
    dur dans les modules sont affichées grisées (« pas encore migré ») ;
  - contrôles : couleur, curseur, oui / non, liste, texte ; « ↺ » rend la valeur de référence ;
  - « Appliquer » (`apply.rs`) : enregistre `theme.json` puis réinstalle les modules touchés, dans un fil
    à part, résultat module par module sous les sections. Redémarre Plasma si l'îlot, le dock ou le
    lanceur est touché (après confirmation). `entraille-decoration`, `entraille-verre`, `entraille-konsole` (sudo si leur greffon a changé) : mot de passe demandé par la
    fenêtre de KDE (`ksshaskpass`), jamais par l'app. Jamais lancé par l'app : `entraille-fenetres`
    (remplacerait la décoration active) : sa commande est affichée, à copier.
- Onglet **Écrans** (`ecrans.rs`, `tabs/ecrans.rs`), inspiré des Paramètres d'affichage de Windows :
  - écrans branchés lus par `kscreen-doctor -j` (paquet libkscreen), dessinés à l'échelle et numérotés (principal
    d'abord) ;
  - glisser un écran : aimanté aux bords et alignements des autres (12 points de l'aperçu), collé bord à bord au
    lâcher (au-dessus, en dessous, à gauche ou à droite, n'importe où le long du bord, jamais par-dessus) ;
    positions ramenées à (0, 0) (KWin refuse les positions négatives) ;
  - écran choisi : utiliser ou non (jamais le dernier actif), écran principal, résolution (« recommandée »),
    fréquence, échelle, orientation ;
  - « Identifier » : grand numéro au centre de chaque écran pendant 3 s ;
  - « Appliquer » : `kscreen-doctor output.<nom>.<réglage>…` (seulement ce qui change, dans un fil), puis
    « Conserver cette disposition ? » : sans réponse en 15 s, ou « Rétablir », l'ancienne disposition revient.
    KWin garde ensuite la disposition pour cette combinaison d'écrans ;
  - pas encore : mode Dupliquer (miroir).
- Suite possible : migrer dans `theme.json` les réglages grisés (largeur de l'îlot, dock, Spotlight…).

## Développement
```
cargo check      # vérification (jamais cargo build --release pendant le dev)
cargo run        # réglages de l'app dans data/prefs.json
CARGO_TARGET_DIR=target/hote ~/.cargo/bin/cargo run   # sur l'hôte, hors du sandbox de Rider
```
X11 forcé (XWayland) ; `VISCERAL_WAYLAND=1` pour Wayland.

Tests : `cargo test` (schéma ↔ theme.json, plan d'application, aller-retour). Essai réel sur le système
(durée du génie modifiée, appliquée, vérifiée dans kwinrc, puis remise) : `cargo test -- --ignored`.

Capture de développement (debug seulement) : `VISCERAL_CAPTURE=<fichier.png>` ; l'app se capture
elle-même au bout de 3 s puis se ferme. Options : `VISCERAL_CAPTURE_TAB=<general|pilule|dock|spotlight>`,
`VISCERAL_CAPTURE_SECTION=<n>`, `VISCERAL_CAPTURE_SET=<clé>=<valeur json>` (réglage modifié, non appliqué), `VISCERAL_CAPTURE_CONFIRM=1` (dernière validation ouverte).

## Installation
```
./install.sh     # compile (release), installe dans ~/.local/bin et ajoute le lanceur au menu
./uninstall.sh   # retire programme, icône et lanceur
```
- Sans `sudo`. Nécessite Rust ≥ 1.95 **sur l'hôte** (`cargo`) : un binaire compilé dans un sandbox Flatpak
  (ex. terminal de Rider) ne démarre pas sur Rocky 10 (glibc plus récente dans le sandbox).
- **Requiert `entraille-variables`** (même dépôt) : `theme.json` de référence lu dans `../../gui/entraille-variables/`.

## Fichiers touchés
- `~/.local/bin/visceral-settings`, `~/.local/share/applications/visceral-settings.desktop`,
  `~/.local/share/icons/hicolor/256x256/apps/visceral-settings.png` (ajoutés)
- `~/.config/visceral-settings/prefs.json` (réglages de l'app, matière comprise)
- `~/.config/entraille/theme.json` (réglages du thème), puis les fichiers des modules réinstallés
- Disposition des écrans de KWin (`~/.config/kwinoutputconfig.json`, par KWin), seulement par « Appliquer »
  de l'onglet Écrans
