# LinuxAddon — contexte projet

## But
Couche d'interface graphique, modifications système et fonctionnalités ajoutées pour les PC de Dorian sous **Rocky Linux 10**.

## Environnement cible
- OS : Rocky Linux 10 (noyau `el10`).
- Bureau : KDE Plasma, session Wayland.
- Note : Claude Code tourne ici dans un sandbox Flatpak → certaines commandes hôte (`plasmashell`, `dnf`, `systemctl`…) peuvent être inaccessibles. Tester sur l'hôte avant de valider.

## Règles du projet
1. **Un module = une fonction.** Chaque fonction graphique ou système est isolée pour pouvoir être installée, désinstallée ou travaillée indépendamment.
2. **Aucune dépendance cachée entre modules.** Si un module en requiert un autre, il le déclare dans son `README.md`.
3. **Tout est versionné** dans le dépôt git de ce dossier (commits uniquement avec l'accord de Dorian).
4. **`AUDIT.md` fait foi** : le lire avant tout travail, le mettre à jour après chaque changement (module ajouté, modifié, testé, abandonné).

## Arborescence
```
modules/
  gui/        # interface graphique (thèmes, panneaux, widgets, effets…)
  system/     # modifications système (paquets, services, réglages)
  features/   # fonctionnalités ajoutées (scripts, outils, intégrations)
```

## Convention d'un module
```
modules/<categorie>/<nom-du-module>/
  README.md      # rôle, dépendances, fichiers touchés sur le système
  install.sh     # installation idempotente
  uninstall.sh   # retour à l'état initial
  ...            # fichiers propres au module
```
- Scripts en bash, `set -euo pipefail`, idempotents.
- Toute modification d'un fichier système est sauvegardée (`.bak`) par `install.sh` et restaurée par `uninstall.sh`.
- Préciser dans le README si le module nécessite `sudo`.
