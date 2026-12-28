# firefox-accueil

Fixe la **page d'accueil de Firefox** : `./install.sh [URL]` (par défaut `about:home`, l'accueil Firefox).
Relancer avec une autre URL pour en changer ; plusieurs pages se séparent par `|` (entre guillemets).

## Pourquoi
- Firefox Sync efface la page choisie (`Clearing existing local preference "browser.startup.homepage"` dans son journal).
- La valeur par défaut de Rocky (`data:text/plain,browser.startup.homepage=file:…`) est alors ouverte telle quelle,
  d'où la page boguée.

## Fonctionnement
Deux lignes marquées `// firefox-accueil` dans le `user.js` du profil par défaut : la page d'accueil, et l'arrêt de
sa synchronisation. Firefox relit `user.js` à chaque lancement : **un changement fait dans ses paramètres est
remplacé au lancement suivant**.

## Dépendances
Aucune. Compatible avec `entraille-firefox` (même `user.js`, lignes distinctes). Pas de `sudo`.

## Fichiers touchés
- `<profil>/user.js` ; à la désinstallation, aussi `<profil>/prefs.js`.
- Sauvegardes : `~/.local/state/linuxaddon/firefox-accueil/`.

## Limites
- Redémarrer Firefox après installation ; **fermer Firefox avant de désinstaller**.
- Seul le profil ouvert par défaut est concerné.
