# entraille-connexion

Écran de connexion (Plasma Login Manager) : le **même écran que le verrouillage Entraille**.

## Aspect
Celui de `entraille-verrouillage` : même fichier `LockScreenUi.qml`, repris à l'installation (voir son README). Différences :
- bouton orange « Changer d'utilisateur » : passe à l'utilisateur suivant ; masqué s'il n'y en a qu'un ;
- à la validation, le panneau et l'heure s'effacent et le fond s'assombrit (0,3 s), **puis** le mot de passe est envoyé : KDE coupe
  l'écran environ 0,2 s après l'avoir accepté. Accepté : fondu au noir, d'où part `entraille-chargement`. Refusé : tout revient ;
- pas de contrôles média.

## Fonctionnement
- `plasma-login-greeter` a son interface compilée. Le module lui fournit, par `QML_IMPORT_PATH`, une copie du module QML
  `org.kde.breeze.components` (liens vers les fichiers de KDE) où seule l'horloge change : `qml/Clock.qml` charge
  l'écran Entraille et masque celui de KDE.
- `qml/Connexion.qml` relie `LockScreenUi.qml` à la connexion de KDE (utilisateur, session, mot de passe) ; `adapter.py` y remplace
  les quelques accès propres à une session ouverte, et s'arrête si l'écran de verrouillage a changé à ces endroits.
- `construire.sh` prépare les fichiers sans droits ; `poser.sh` (sudo) les copie. L'écran de connexion tourne sous un autre
  compte, qui ne peut pas lire le dossier personnel : fond d'écran et curseur sont **copiés**.
- **Fond, couleurs, curseur ou écran de verrouillage changés depuis : relancer `install.sh`.**

## Retour à l'écran de KDE
Il reprend la main, aux couleurs Entraille, si :
- KDE a été mis à jour depuis l'installation (`verifier.sh` compare une empreinte) : relancer `install.sh` ;
- l'écran Entraille ne se charge pas.

En cas de problème : console texte (Ctrl+Alt+F3), se connecter, puis `./uninstall.sh`.

## Installation
```
./install.sh     # prépare, puis copie (sudo)
./uninstall.sh   # rend l'écran d'origine (sudo)
```
Visible à la prochaine déconnexion.

## Dépendances
**`entraille-variables`**, **`entraille-verrouillage`**, **`entraille-couleurs`**, **`entraille-plasma`** (requis) : fichiers lus dans le dépôt à
l'installation ; ces modules n'ont pas besoin d'être installés.

## Fichiers touchés
- `/usr/share/entraille-connexion/`, `/usr/libexec/entraille-connexion`
- `/etc/systemd/user/plasma-login.service.d/entraille.conf`
- `/var/lib/plasmalogin/` : `.config/{kdeglobals,plasmarc,kcminputrc}`, `.local/share/plasma/desktoptheme/Entraille`,
  `.local/share/icons/<curseur>`, `entraille/`
- `/etc/plasmalogin.conf` : fond de l'écran de KDE (dans `plasmalogin.conf.d`, les valeurs de la distribution l'emportent) ;
  sauvegarde `/etc/plasmalogin.conf.bak`
- `/var/lib/linuxaddon/entraille-connexion/` : réglages d'origine et liste des fichiers posés
