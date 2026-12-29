# entraille-verrouillage

Écran de verrouillage de KDE (après « Verrouiller » ou une mise en veille) dans le style Entraille,
façon macOS :
- au repos : fond d'écran net, date et grande heure (demi-gras) en haut, centrées, rapprochées,
  translucides et légèrement adoucies (façon macOS) ; en haut à droite, Wi-Fi et batterie comme dans
  la pilule de l'îlot, à la même hauteur visible (16 px, `hauteurStatut`) et centrés sur la même ligne
  (icône de la connexion, pile dessinée sans pourcentage : verte en charge, rouge à 20 % ou moins ;
  masquée sans batterie) ;
- au moindre geste : fond dans le verre du thème ; aux deux tiers de la hauteur : avatar (96 px), nom, champ de
  mot de passe en pilule translucide (290 px, flèche ronde pour valider), message d'échec en rouge du
  thème avec secousse ; contrôles média si activés dans KDE ;
- en bas au centre (64 px du bord), deux disques de 34 px sans texte, translucides et légèrement
  adoucis, dans la DA des boutons de fenêtre (disque plein, liseré
  sombre, symbole fin en teinte foncée du disque, couleur `glyphe` au survol, plus foncé à l'appui) :
  rouge « Éteindre » (anneau qui pulse, deuxième clic dans les 4 s pour confirmer), orange
  « Changer d'utilisateur ».
- au déverrouillage : l'heure, le champ et les boutons s'effacent et le fond redevient net (200 ms),
  puis ce fond d'écran se fond dans le bureau (400 ms) : effet KWin maison `entraille_deverrouillage`
  (`effet/`, JavaScript), qui garde la dernière image de l'écran de verrouillage et l'efface par-dessus
  les fenêtres (celles qui passent au-dessus, comme l'îlot, apparaissent au même rythme). Désactivable
  dans Configuration du système → Effets du bureau.

## Matière commune
Le champ de mot de passe prend la teinte de la matière du thème (section `matiere` de `theme.json`, comme
la pilule, le dock et Spotlight) : pleine en opaque, à `matiere_opacite` sinon, en dégradé avec le verre dégradé. Sauf en matière opaque
(fond flouté à 64 px et assombri), le fond d'écran affiché au moindre geste prend le verre de l'écran de déconnexion :
flou `matiere_flou` × 8 × 2 (64 px au plus), saturation `matiere_saturation`, teinte et voile `voile_spotlight`. Pas de flou de KWin : il montrerait le bureau derrière l'écran verrouillé.
Valeurs lues à l'installation : relancer `install.sh` après un changement de matière (Visceral Settings le fait).

## Fonctionnement
L'écran de verrouillage de KDE est dans le paquet du bureau Plasma
(`/usr/share/plasma/shells/org.kde.plasma.desktop`). Le réglage qui le choisit (`plasmashellrc`,
`ShellPackage`) sert aussi au bureau : on ne peut pas en désigner un autre. `install.sh` copie donc ce
paquet dans `~/.local/share/plasma/shells/` (prioritaire), en ne remplaçant que
`contents/lockscreen/LockScreenUi.qml`. KDE refuse les liens vers `/usr` : copie réelle (480 Ko).
Le reste (mot de passe PAM, verrouillage, OSD, médias, réglages) est celui de KDE.

Après une mise à jour de KDE, le service utilisateur `entraille-verrouillage` (lancé à la connexion,
avant le bureau) refait la copie si le paquet du système a changé.

## Fichiers
- `lockscreen/LockScreenUi.qml` : la mise en page Entraille (couleurs `texte`, `rouge`, `orange`, `vert`, `glyphe` de `theme.json`).
- `construire.sh` : construit la copie du paquet.
- `effet/entraille_deverrouillage/` : effet KWin du fondu vers le bureau (`main.js`).
- `synchro.sh` : vérification à la connexion.
- `apercu.sh` : aperçu en mode test de KDE, sans verrouiller la session ni rien installer (se ferme
  avec le mot de passe). `CAPTURE=fichier.png timeout 12 ./apercu.sh` : se capture lui-même.

## Touché sur le système
- `~/.local/share/plasma/shells/org.kde.plasma.desktop/` (copie ; une copie existante qui n'est pas
  la nôtre est sauvegardée dans `~/.local/state/linuxaddon/entraille-verrouillage/`).
- `~/.config/systemd/user/entraille-verrouillage.service`.
- `~/.local/share/kwin/effects/entraille_deverrouillage/` (kpackagetool6) et `~/.config/kwinrc`
  `[Plugins] entraille_deverrouillageEnabled` (ancienne valeur sauvegardée, rendue par `uninstall.sh`).

## Dépendances
- `entraille-variables` (`theme.py`).
- Pas de sudo.

## Retour arrière
`./uninstall.sh` : écran de KDE d'origine au prochain verrouillage. En cas d'écran cassé, KDE se
rabat sur son écran de secours ; depuis un autre terminal (Ctrl+Alt+F3) :
`loginctl unlock-session` puis `./uninstall.sh`.
