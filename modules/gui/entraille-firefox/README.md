# entraille-firefox

Redessine les **boutons de la barre de titre de Firefox** (onglets dans la barre de titre) avec les ronds
Entraille du module `entraille-fenetres` : 14 px, réduire orange / agrandir vert / fermer rouge,
symbole sombre au survol de la rangée, gris quand la fenêtre est inactive, plus foncé à l'appui.

## Fonctionnement
Pour chaque profil déclaré dans `profiles.ini` (`~/.config/mozilla/firefox` et `~/.mozilla/firefox`) :
- `user.js` : ajoute `toolkit.legacyUserProfileCustomizations.stylesheets = true` (autorise `userChrome.css`) ;
- `chrome/entraille.css` : la feuille Entraille, importée en tête de `chrome/userChrome.css`
  (créé s'il n'existe pas ; un `userChrome.css` existant est conservé).

Feuille statique lue une fois au démarrage : **aucun coût en performance**.
L'ordre des boutons suit le réglage GTK (`gtk-decoration-layout`, déjà `:minimize,maximize,close`).

## Dépendances
- **`entraille-variables`** (requis) : valeurs du thème (couleurs, rayons, tailles, durées) lues à l'installation
  par `../entraille-variables/theme.py` (`~/.config/entraille/theme.json`, sinon valeurs de référence).
- Prévu avec `entraille-fenetres` (mêmes boutons) et `entraille-gtk`.
- Firefox installé en paquet (profil dans le dossier personnel). Pas de `sudo`.

## Fichiers touchés
- `<profil>/user.js`, `<profil>/chrome/userChrome.css`, `<profil>/chrome/entraille.css`
- À la désinstallation, la préférence est aussi retirée de `<profil>/prefs.js` (si elle n'y était pas avant).
- Sauvegardes : `~/.local/state/linuxaddon/entraille-firefox/` (état d'origine de chaque profil).

## Limites
- Redémarrer Firefox après installation ou désinstallation ; désinstaller de préférence Firefox fermé.
- Les classes internes de Firefox (`.titlebar-button`, `.titlebar-min`…) peuvent changer d'une version à l'autre.
